// Leaderboard Worker for back-to-basics.ezyinfra.dev/linux-leaderboard
//
//   POST /linux-leaderboard/webhook          DM webhook (header X-Webhook-Secret)
//        in:  {"username": "...", "message": "...", "timestamp": "..."}
//        out: {"reply": "...", "username": "...", "timestamp": "..."}
//        An empty reply means "not a game message, don't answer".
//   GET  /linux-leaderboard/leaderboard.json public, privacy-filtered leaderboard
import { flag, normalize } from "./flag.js";
import { DAYS, buildLeaderboard, launchMs, score } from "./leaderboard.js";

const BOARD_URL = "https://back-to-basics.ezyinfra.dev/linux-leaderboard";
const FLAG_RE = /\bB2B-D(\d{2})-([0-9a-f]{8})\b/i;
const NICK_RE = /\bNICK\s*:\s*(.*)$/im;
const NICK_OK = /^[A-Za-z0-9 _.-]{1,20}$/;

export default {
  async fetch(request, env, ctx) {
    const { pathname } = new URL(request.url);
    if (pathname === "/linux-leaderboard/webhook") {
      if (request.method !== "POST") return json({ error: "method not allowed" }, 405);
      return webhook(request, env);
    }
    if (pathname === "/linux-leaderboard/leaderboard.json") return leaderboardJson(request, env, ctx);
    return fetch(request); // anything else: pass through to Cloudflare Pages
  },
};

// The page polls every 10 s. The edge cache (per Cloudflare location) means D1 is
// queried at most once per BOARD_TTL however many people are watching.
const BOARD_TTL = 10;

async function leaderboardJson(request, env, ctx) {
  const cache = globalThis.caches?.default; // absent in unit tests
  const key = new Request(new URL(request.url).origin + "/linux-leaderboard/leaderboard.json");
  const hit = cache && (await cache.match(key));
  if (hit) return hit;
  const { rows, players } = await load(env.DB);
  const res = json(buildLeaderboard(rows, players), 200, { "Cache-Control": `public, max-age=${BOARD_TTL}` });
  if (cache && ctx) ctx.waitUntil(cache.put(key, res.clone()));
  return res;
}

async function webhook(request, env) {
  if (!env.WEBHOOK_SECRET) return json({ error: "server not configured" }, 500);
  if (!(await safeEqual(request.headers.get("X-Webhook-Secret") ?? "", env.WEBHOOK_SECRET))) {
    return json({ error: "unauthorized" }, 401);
  }
  let body;
  try {
    body = await request.json();
  } catch {
    return json({ error: "invalid JSON" }, 400);
  }
  const username = typeof body?.username === "string" ? body.username : "";
  const message = typeof body?.message === "string" ? body.message : "";
  const handle = normalize(username);
  if (!handle) return json({ error: "username is required" }, 400);

  const reply = await handleMessage(env.DB, handle, message, toIso(body.timestamp));
  return json({ reply, username, timestamp: new Date().toISOString() });
}

// Returns the reply text ("" = stay silent).
export async function handleMessage(db, handle, message, ts) {
  if (await db.prepare("SELECT 1 FROM removed WHERE handle = ?").bind(handle).first()) return "";

  const text = message.trim();
  const known = await db.prepare("SELECT opt_in, nickname FROM players WHERE handle = ?").bind(handle).first();

  if (/^remove$/i.test(text)) {
    if (!known) return "";
    await db.batch([
      db.prepare("DELETE FROM submissions WHERE handle = ?").bind(handle),
      db.prepare("DELETE FROM players WHERE handle = ?").bind(handle),
    ]);
    return "Done. Your data has been deleted and you're off the leaderboard. DM a flag any time to rejoin.";
  }

  // New players are on the leaderboard by default. "HIDE" opts out, "YES" or
  // "NICK: name" (anywhere in the message) opts back in. HIDE wins if both are sent.
  const notes = [];
  let optIn = known ? known.opt_in : 1;
  let nickname = known ? known.nickname : null;
  const nick = NICK_RE.exec(text);
  if (nick) {
    const n = nick[1].trim();
    if (NICK_OK.test(n)) {
      optIn = 1;
      nickname = n;
    } else {
      notes.push("Nicknames can be up to 20 letters, numbers, spaces, _ . or -. Send NICK: yourname to try again.");
    }
  } else if (/\byes\b/i.test(text)) {
    optIn = 1;
  }
  if (/\bhide\b/i.test(text)) optIn = 0;

  const m = FLAG_RE.exec(text);
  if (!m) {
    if (!known || (optIn === known.opt_in && nickname === known.nickname && !notes.length)) return "";
    await savePlayer(db, handle, optIn, nickname);
    return [notes.join(" ") || "Saved.", await standing(db, handle)].join(" ");
  }

  const day = Number(m[1]);
  if (day > DAYS || m[0].toLowerCase() !== (await flag(handle, day)).toLowerCase()) {
    return (
      `❌ That flag isn't valid for @${handle}. It was probably made with a different handle. ` +
      `Run these two commands in the lab, then send the new flag:\n\n` +
      `echo "${handle}" > ~/handle.txt\ngetflag`
    );
  }

  // Day 0 is a practice run: confirm the flag works, but store nothing and award no points.
  if (day === 0) {
    return (
      `🎉 Your Day 0 practice flag works, @${handle}! Day 0 doesn't earn points or put you on the leaderboard. ` +
      `Scoring starts with Day 1: solve it and DM that flag the same way. Leaderboard: ${BOARD_URL}`
    );
  }

  // A day only opens when its Reel goes live: an early flag is not stored.
  const launch = launchMs(day);
  if (Date.parse(ts) < launch) {
    const opens = new Date(launch).toLocaleString("en-GB", {
      timeZone: "Asia/Kolkata", day: "numeric", month: "short", hour: "2-digit", minute: "2-digit",
    });
    return `⏳ Day ${day} isn't open yet, @${handle}. It opens on ${opens} IST. Send this flag again after that.`;
  }

  const res = await db
    .prepare("INSERT OR IGNORE INTO submissions (handle, day, ts) VALUES (?, ?, ?)")
    .bind(handle, day, ts)
    .run();
  await savePlayer(db, handle, optIn, nickname);
  const head = res.meta.changes ? `✅ Day ${day} solved, nice work!` : `👍 Day ${day} was already counted.`;
  const parts = [head, ...notes, await standing(db, handle)];
  if (!known && optIn) parts.push("Reply NICK: yourname to use a nickname, or HIDE to stay off the leaderboard.");
  return parts.join(" ");
}

async function savePlayer(db, handle, optIn, nickname) {
  await db
    .prepare(
      "INSERT INTO players (handle, opt_in, nickname) VALUES (?, ?, ?) " +
        "ON CONFLICT(handle) DO UPDATE SET opt_in = excluded.opt_in, nickname = excluded.nickname",
    )
    .bind(handle, optIn, nickname)
    .run();
}

async function standing(db, handle) {
  const { rows, players } = await load(db);
  const { ranked } = score(rows);
  const me = ranked.find((p) => p.handle === handle);
  if (!me) return "";
  const solved = `You have ${me.points} points (${me.days.length}/${DAYS} days).`;
  if (!players.get(handle)?.opt_in) {
    return `${solved} You're hidden from the leaderboard, reply YES to show. Leaderboard: ${BOARD_URL}`;
  }
  const rank = ranked.filter((p) => players.get(p.handle)?.opt_in).indexOf(me) + 1;
  return rank <= 10
    ? `${solved} You're #${rank} on the leaderboard 🏆 ${BOARD_URL}`
    : `${solved} See the leaderboard: ${BOARD_URL}`;
}

async function load(db) {
  const [subs, ppl] = await db.batch([
    db.prepare("SELECT handle, day, ts FROM submissions WHERE handle NOT IN (SELECT handle FROM removed)"),
    db.prepare("SELECT handle, opt_in, nickname FROM players"),
  ]);
  return { rows: subs.results, players: new Map(ppl.results.map((p) => [p.handle, p])) };
}

function toIso(value) {
  const d = new Date(typeof value === "string" || typeof value === "number" ? value : NaN);
  return Number.isNaN(d.getTime()) ? new Date().toISOString() : d.toISOString();
}

async function safeEqual(a, b) {
  const enc = new TextEncoder();
  const [x, y] = await Promise.all(
    [a, b].map(async (s) => new Uint8Array(await crypto.subtle.digest("SHA-256", enc.encode(s)))),
  );
  let diff = 0;
  for (let i = 0; i < x.length; i++) diff |= x[i] ^ y[i];
  return diff === 0;
}

function json(data, status = 200, headers = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json; charset=utf-8", ...headers },
  });
}
