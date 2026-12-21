// node --test test/*.test.mjs (Node 22.5+; uses node:sqlite as a stand-in for D1)
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { DatabaseSync } from "node:sqlite";
import worker from "../src/index.js";
import { flag } from "../src/flag.js";

const SECRET = "test-secret";

// Minimal D1 API over node:sqlite: prepare().bind().first()/run()/all(), batch().
function fakeD1() {
  const sql = new DatabaseSync(":memory:");
  sql.exec(readFileSync(new URL("../schema.sql", import.meta.url), "utf8"));
  const stmt = (q, args = []) => ({
    bind: (...a) => stmt(q, a),
    first: async () => sql.prepare(q).get(...args) ?? null,
    all: async () => ({ results: sql.prepare(q).all(...args) }),
    run: async () => ({ results: [], meta: { changes: Number(sql.prepare(q).run(...args).changes) } }),
    exec: () => (/^\s*select/i.test(q) ? stmt(q, args).all() : stmt(q, args).run()),
  });
  return { prepare: (q) => stmt(q), batch: (list) => Promise.all(list.map((s) => s.exec())), sql };
}

function post(env, body, secret = SECRET) {
  return worker.fetch(
    new Request("https://back-to-basics.ezyinfra.dev/linux-leaderboard/webhook", {
      method: "POST",
      headers: { "Content-Type": "application/json", "X-Webhook-Secret": secret },
      body: typeof body === "string" ? body : JSON.stringify(body),
    }),
    env,
  );
}

const dm = async (env, username, message, timestamp = "2026-12-28T21:14:00+05:30") =>
  (await post(env, { username, message, timestamp })).json();

const board = async (env) =>
  (await worker.fetch(new Request("https://back-to-basics.ezyinfra.dev/linux-leaderboard/leaderboard.json"), env)).json();

const newEnv = () => ({ DB: fakeD1(), WEBHOOK_SECRET: SECRET });

test("rejects a missing or wrong secret", async () => {
  const env = newEnv();
  assert.equal((await post(env, { username: "a", message: "x" }, "nope")).status, 401);
  assert.equal((await post({ ...env, WEBHOOK_SECRET: "" }, { username: "a", message: "x" })).status, 500);
});

test("rejects bad JSON and missing username", async () => {
  const env = newEnv();
  assert.equal((await post(env, "{not json")).status, 400);
  assert.equal((await post(env, { username: "  ", message: "hi" })).status, 400);
});

test("valid flag is recorded and replied to in the expected shape", async () => {
  const env = newEnv();
  const f = await flag("priya_dev", 4);
  const res = await dm(env, "Priya_Dev", f);
  assert.equal(res.username, "Priya_Dev");
  assert.ok(!Number.isNaN(Date.parse(res.timestamp)));
  assert.match(res.reply, /Day 4 solved/);
  assert.match(res.reply, /#1 on the leaderboard/);
  assert.match(res.reply, /https:\/\/back-to-basics\.ezyinfra\.dev\/linux-leaderboard/);
  assert.match(res.reply, /HIDE/);
  const row = env.DB.sql.prepare("SELECT * FROM submissions").get();
  assert.deepEqual({ ...row }, { handle: "priya_dev", day: 4, ts: "2026-12-28T15:44:00.000Z" });
});

test("duplicate (webhook retry) is counted once", async () => {
  const env = newEnv();
  const f = await flag("arun", 2);
  await dm(env, "arun", f);
  const again = await dm(env, "arun", f);
  assert.match(again.reply, /already counted/);
  assert.doesNotMatch(again.reply, /HIDE/); // opt-out hint only on the first flag
  assert.equal(env.DB.sql.prepare("SELECT COUNT(*) AS n FROM submissions").get().n, 1);
});

test("someone else's flag is rejected", async () => {
  const env = newEnv();
  const res = await dm(env, "mallory", await flag("priya_dev", 4));
  assert.match(res.reply, /isn't valid for @mallory/);
  assert.match(res.reply, /echo "mallory" > ~\/handle\.txt\ngetflag/);
  assert.equal(env.DB.sql.prepare("SELECT COUNT(*) AS n FROM submissions").get().n, 0);
});

test("Day 0 practice flag is confirmed but never recorded", async () => {
  const env = newEnv();
  const res = await dm(env, "@Newbie", `${await flag("newbie", 0)} NICK: Newb`);
  assert.match(res.reply, /Day 0 practice flag works, @newbie/);
  assert.match(res.reply, /doesn't earn points/);
  assert.match((await dm(env, "newbie", await flag("someone_else", 0))).reply, /isn't valid for @newbie/);
  assert.equal(env.DB.sql.prepare("SELECT COUNT(*) AS n FROM submissions").get().n, 0);
  assert.equal(env.DB.sql.prepare("SELECT COUNT(*) AS n FROM players").get().n, 0);
  assert.equal((await board(env)).stats.total_players, 0);
});

test("ordinary DMs from strangers get an empty reply", async () => {
  const env = newEnv();
  assert.equal((await dm(env, "fan", "yes love your reels")).reply, "");
  assert.equal((await dm(env, "fan", "remove")).reply, "");
  assert.equal((await dm(env, "fan", "hide")).reply, "");
  assert.equal(env.DB.sql.prepare("SELECT COUNT(*) AS n FROM players").get().n, 0);
});

test("players are shown by default; HIDE removes them, nickname, no flags or timestamps", async () => {
  const env = newEnv();
  await dm(env, "shy", `${await flag("shy", 1)} HIDE`);
  await dm(env, "loud", `${await flag("loud", 1)} NICK: Loud One`);
  await dm(env, "plain", `${await flag("plain", 1)}`);
  await dm(env, "later", `${await flag("later", 1)}`);
  assert.match((await dm(env, "later", "hide")).reply, /hidden from the leaderboard.*linux-leaderboard/);
  const b = await board(env);
  assert.deepEqual(b.top10.map((p) => p.name), ["Loud One", "plain"]);
  assert.equal(b.stats.total_players, 4);
  assert.equal(b.stats.solves_per_day[0].solves, 4);
  const text = JSON.stringify(b);
  assert.ok(!text.includes("shy") && !text.includes("B2B-") && !text.includes("T15:"));
});

test("scoring: 15 points within 3 hours of launch, 10 after; ties by earliest latest solve", async () => {
  const env = newEnv();
  // Day 1 launched 2026-12-05 10:00 IST; from Day 3 on, days launch at 18:00 IST on Mon/Wed/Fri.
  const subs = [
    ["early", 1, "2026-12-05T10:00:00+05:30"], // window opens: 15
    ["edge", 1, "2026-12-05T12:59:59+05:30"], // last second of the window: 15
    ["late", 1, "2026-12-05T13:00:00+05:30"], // window closed: 10
    ["nextday", 1, "2026-12-06T11:00:00+05:30"], // inside 10-13 but not Day 1's launch date: 10
    ["d3early", 3, "2026-12-09T20:59:59+05:30"], // Day 3 window is 18:00-21:00 IST: 15
    ["d3late", 3, "2026-12-09T21:00:00+05:30"], // Day 3 window closed: 10
    ["d5early", 5, "2026-12-14T18:30:00+05:30"], // Day 5 opens Mon 14 Dec 18:00 (no weekend release): 15
    ["utcearly", 1, "2026-12-05T05:00:00Z"], // UTC timestamp = 10:30 IST: 15
    ["utc10am", 1, "2026-12-05T10:00:00Z"], // 10 AM UTC = 15:30 IST, window closed: 10
  ];
  for (const [h, d, ts] of subs) await dm(env, h, await flag(h, d), ts);
  const b = await board(env);
  const pts = Object.fromEntries(b.top10.map((p) => [p.name, p.points]));
  assert.deepEqual(pts, {
    early: 15, edge: 15, d3early: 15, d5early: 15, utcearly: 15, late: 10, nextday: 10, d3late: 10, utc10am: 10,
  });
  assert.deepEqual(b.top10.slice(0, 3).map((p) => p.name), ["early", "utcearly", "edge"]);
});

test("scoring: Day 8 alone has a 6-hour early window (18:00-24:00 IST)", async () => {
  const env = newEnv();
  const subs = [
    ["d8in", 8, "2026-12-21T23:59:59+05:30"], // inside the extended window: 15
    ["d8out", 8, "2026-12-22T00:00:00+05:30"], // window closed at midnight: 10
    ["d7late", 7, "2026-12-18T21:30:00+05:30"], // Day 7 keeps the 3-hour window: 10
    ["d9late", 9, "2026-12-23T21:30:00+05:30"], // Day 9 keeps the 3-hour window: 10
  ];
  for (const [h, d, ts] of subs) await dm(env, h, await flag(h, d), ts);
  const b = await board(env);
  const pts = Object.fromEntries(b.top10.map((p) => [p.name, p.points]));
  assert.deepEqual(pts, { d8in: 15, d8out: 10, d7late: 10, d9late: 10 });
});

test("a flag sent before its day launches is refused and not stored", async () => {
  const env = newEnv();
  const early = await dm(env, "eager", await flag("eager", 1), "2026-12-05T09:59:59+05:30");
  assert.match(early.reply, /Day 1 isn't open yet.*5 Dec.*10:00 IST/);
  const d2 = await dm(env, "eager", await flag("eager", 2), "2026-12-06T11:00:00+05:30");
  assert.match(d2.reply, /Day 2 isn't open yet.*7 Dec.*10:00 IST/);
  const d3 = await dm(env, "eager", await flag("eager", 3), "2026-12-09T17:59:59+05:30");
  assert.match(d3.reply, /Day 3 isn't open yet.*9 Dec.*18:00 IST/);
  const d5 = await dm(env, "eager", await flag("eager", 5), "2026-12-12T18:30:00+05:30");
  assert.match(d5.reply, /Day 5 isn't open yet.*14 Dec.*18:00 IST/);
  assert.equal(env.DB.sql.prepare("SELECT COUNT(*) AS n FROM submissions").get().n, 0);
  assert.equal(env.DB.sql.prepare("SELECT COUNT(*) AS n FROM players").get().n, 0);
  assert.match((await dm(env, "eager", await flag("eager", 1), "2026-12-05T10:00:00+05:30")).reply, /Day 1 solved/);
});

test("finishers wall lists opted-in players with all 10 days", async () => {
  const env = newEnv();
  for (let d = 1; d <= 10; d++) await dm(env, "champ", `${await flag("champ", d)} YES`);
  const b = await board(env);
  assert.deepEqual(b.finishers, ["champ"]);
  assert.deepEqual(b.top10[0].days, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
});

test("REMOVE deletes a player's data; removed table bans a handle", async () => {
  const env = newEnv();
  await dm(env, "gone", await flag("gone", 3));
  assert.match((await dm(env, "gone", "REMOVE")).reply, /deleted/);
  assert.equal(env.DB.sql.prepare("SELECT COUNT(*) AS n FROM submissions").get().n, 0);
  env.DB.sql.exec("INSERT INTO removed VALUES ('banned')");
  assert.equal((await dm(env, "banned", `${await flag("banned", 3)} YES`)).reply, "");
  assert.equal((await board(env)).stats.total_players, 0);
});

test("bad nickname is refused but the flag still counts", async () => {
  const env = newEnv();
  const res = await dm(env, "nick", `${await flag("nick", 5)} NICK: <script>alert(1)</script>`);
  assert.match(res.reply, /Day 5 solved/);
  assert.match(res.reply, /Nicknames can be/);
  assert.deepEqual((await board(env)).top10.map((p) => p.name), ["nick"]);
});

test("HIDE sticks across later flags until YES", async () => {
  const env = newEnv();
  await dm(env, "ghost", `${await flag("ghost", 1)} hide`);
  const res = await dm(env, "ghost", await flag("ghost", 2));
  assert.match(res.reply, /Day 2 solved.*hidden from the leaderboard, reply YES/);
  assert.equal((await board(env)).top10.length, 0);
  assert.match((await dm(env, "ghost", "yes")).reply, /#1 on the leaderboard/);
  assert.deepEqual((await board(env)).top10.map((p) => p.name), ["ghost"]);
});
