# Leaderboard Worker

DM webhook and live `leaderboard.json` for https://back-to-basics.ezyinfra.dev/linux-leaderboard.
Contract: see "Leaderboard" in `../CLAUDE.md`.

## Deploy (once)

```bash
cd worker
npx wrangler login
npx wrangler d1 create linux-leaderboard          # already created; id is in wrangler.toml
npx wrangler d1 execute linux-leaderboard --remote --file schema.sql
npx wrangler secret put WEBHOOK_SECRET            # same value your DM app sends in X-Webhook-Secret
npx wrangler deploy
```

The `back-to-basics` DNS record must be **proxied** (orange cloud) for the routes to work.

## Test

```bash
npm test          # Node 22.5+, no install needed
```

## Admin

```bash
# ban a handle
npx wrangler d1 execute linux-leaderboard --remote --command "INSERT INTO removed VALUES ('handle')"
# export all data
npx wrangler d1 export linux-leaderboard --remote --output ../tools/data/backup.sql   # tools/data is gitignored
```
