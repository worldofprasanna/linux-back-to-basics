// Scoring and the public leaderboard.json. Privacy rules (CLAUDE.md "Leaderboard"):
// only opted-in players, top 10 + aggregates, never flags or per-player timestamps,
// never anyone in `removed`.
export const DAYS = 10;
const POINTS_PER_DAY = 10;
const BONUS = 5;
const BONUS_SLOTS = 10;

// rows: [{handle, day, ts}] (one per handle/day, ts = ISO UTC), removed handles already excluded.
export function score(rows) {
  const byDay = new Map();
  for (const r of rows) {
    if (!byDay.has(r.day)) byDay.set(r.day, []);
    byDay.get(r.day).push(r);
  }
  const bonus = new Set();
  for (const list of byDay.values()) {
    list.sort((a, b) => (a.ts < b.ts ? -1 : a.ts > b.ts ? 1 : 0));
    for (const r of list.slice(0, BONUS_SLOTS)) bonus.add(`${r.handle}:${r.day}`);
  }

  const totals = new Map();
  for (const r of rows) {
    const t = totals.get(r.handle) ?? { handle: r.handle, points: 0, days: [], lastTs: "" };
    t.points += POINTS_PER_DAY + (bonus.has(`${r.handle}:${r.day}`) ? BONUS : 0);
    t.days.push(r.day);
    if (r.ts > t.lastTs) t.lastTs = r.ts;
    totals.set(r.handle, t);
  }
  const ranked = [...totals.values()].sort(
    (a, b) => b.points - a.points || (a.lastTs < b.lastTs ? -1 : a.lastTs > b.lastTs ? 1 : 0),
  );
  return { ranked, bonus };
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
