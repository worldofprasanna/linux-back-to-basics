-- One row per player per solved day. The first valid flag wins (primary key).
-- Flags are not stored: they can be recomputed from handle + day.
CREATE TABLE IF NOT EXISTS submissions (
  handle TEXT NOT NULL,
  day    INTEGER NOT NULL,
  ts     TEXT NOT NULL,            -- ISO 8601 UTC, from the DM timestamp
  PRIMARY KEY (handle, day)
);

CREATE TABLE IF NOT EXISTS players (
  handle   TEXT PRIMARY KEY,
  opt_in   INTEGER NOT NULL DEFAULT 1,  -- 0 after the player sends HIDE
  nickname TEXT
);

-- Admin ban list: handles here are ignored completely.
-- npx wrangler d1 execute linux-leaderboard --remote --command "INSERT INTO removed VALUES ('handle')"
CREATE TABLE IF NOT EXISTS removed (
  handle TEXT PRIMARY KEY
);
