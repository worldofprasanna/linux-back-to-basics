// Scoring and the public leaderboard.json. Privacy rules (CLAUDE.md "Leaderboard"):
// only opted-in players, top 10 + aggregates, never flags or per-player timestamps,
// never anyone in `removed`.
export const DAYS = 10;
const POINTS_PER_DAY = 10;
const EARLY_POINTS = 15;
// When each day's Reel goes live (IST, UTC+05:30). Days 1-2 went out at 10:00; from Day 3 on, a new day
// goes live at 18:00 IST every Monday, Wednesday and Friday. Flags for a day are refused before its launch,
// and solving within the first 3 hours after launch earns EARLY_POINTS.
const LAUNCHES = [
  "2026-12-05T10:00:00+05:30", // Day 1, Sat
  "2026-12-07T10:00:00+05:30", // Day 2, Mon
  "2026-12-09T18:00:00+05:30", // Day 3, Wed
  "2026-12-11T18:00:00+05:30", // Day 4, Fri
  "2026-12-14T18:00:00+05:30", // Day 5, Mon
  "2026-12-16T18:00:00+05:30", // Day 6, Wed
  "2026-12-18T18:00:00+05:30", // Day 7, Fri
  "2026-12-21T18:00:00+05:30", // Day 8, Mon
  "2026-12-23T18:00:00+05:30", // Day 9, Wed
  "2026-12-25T18:00:00+05:30", // Day 10, Fri
].map(Date.parse);
const HOUR_MS = 60 * 60 * 1000;
const EARLY_WINDOW_MS = 3 * HOUR_MS;
// Days whose early window is longer than usual. Day 8: +3 hours (18:00-24:00 IST) because getflag
// hung in the Killercoda terminal on launch night.
const EARLY_WINDOW_OVERRIDE_MS = { 8: 6 * HOUR_MS };

// Epoch ms when a day's Reel goes live. Flags for a day are not accepted before this.
export function launchMs(day) {
  return LAUNCHES[day - 1];
}

function pointsFor(day, ts) {
  const launch = launchMs(day);
  const t = Date.parse(ts);
  const window = EARLY_WINDOW_OVERRIDE_MS[day] ?? EARLY_WINDOW_MS;
  return t >= launch && t < launch + window ? EARLY_POINTS : POINTS_PER_DAY;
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
