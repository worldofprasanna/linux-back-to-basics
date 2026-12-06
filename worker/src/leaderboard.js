// Scoring and the public leaderboard.json. Privacy rules (CLAUDE.md "Leaderboard"):
// only opted-in players, top 10 + aggregates, never flags or per-player timestamps,
// never anyone in `removed`.
export const DAYS = 10;
const POINTS_PER_DAY = 10;
const EARLY_POINTS = 15;
// Day 1's Reel goes live at 10:00 IST (UTC+05:30) on 5 Dec 2026, then a new day every other day at the same time
// (Day 2: 7 Dec, Day 3: 9 Dec, ... Day 10: 23 Dec).
// Solving within the first 3 hours (10:00-13:00 IST on that day's launch date) earns EARLY_POINTS.
const DAY1_LAUNCH_MS = Date.parse("2026-12-05T10:00:00+05:30");
const LAUNCH_GAP_MS = 2 * 24 * 60 * 60 * 1000;
const EARLY_WINDOW_MS = 3 * 60 * 60 * 1000;

// Epoch ms when a day's Reel goes live. Flags for a day are not accepted before this.
export function launchMs(day) {
  return DAY1_LAUNCH_MS + (day - 1) * LAUNCH_GAP_MS;
}

function pointsFor(day, ts) {
  const launch = launchMs(day);
  const t = Date.parse(ts);
  return t >= launch && t < launch + EARLY_WINDOW_MS ? EARLY_POINTS : POINTS_PER_DAY;
}

// rows: [{handle, day, ts}] (one per handle/day, ts = ISO UTC), removed handles already excluded.
export function score(rows) {
  const totals = new Map();
  for (const r of rows) {
    const t = totals.get(r.handle) ?? { handle: r.handle, points: 0, days: [], lastTs: "" };
    t.points += pointsFor(r.day, r.ts);
    t.days.push(r.day);
    if (r.ts > t.lastTs) t.lastTs = r.ts;
    totals.set(r.handle, t);
  }
  const ranked = [...totals.values()].sort(
    (a, b) => b.points - a.points || (a.lastTs < b.lastTs ? -1 : a.lastTs > b.lastTs ? 1 : 0),
  );
  return { ranked };
}

// players: Map handle -> {opt_in, nickname}
export function buildLeaderboard(rows, players, now = new Date()) {
  const { ranked } = score(rows);
  const display = (h) => players.get(h)?.nickname || h;
  const public_ = ranked.filter((p) => players.get(p.handle)?.opt_in);

  const solvesPerDay = Array.from({ length: DAYS }, (_, i) => ({ day: i + 1, solves: 0 }));
  for (const r of rows) if (r.day >= 1 && r.day <= DAYS) solvesPerDay[r.day - 1].solves++;

  const finishers = public_.filter((p) => p.days.length === DAYS);
  return {
    updated: now.toISOString().slice(0, 10),
    top10: public_.slice(0, 10).map((p, i) => ({
      rank: i + 1,
      name: display(p.handle),
      points: p.points,
      days: [...p.days].sort((a, b) => a - b),
    })),
    stats: {
      total_players: ranked.length,
      total_finishers: ranked.filter((p) => p.days.length === DAYS).length,
      solves_per_day: solvesPerDay,
    },
    finishers: finishers.map((p) => display(p.handle)),
  };
}
