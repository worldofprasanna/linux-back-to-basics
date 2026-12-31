# CLAUDE.md — Back to Basics: Linux (10-Day Challenge)

## What we're building

A public GitHub repo containing:

1. **10 Killercoda scenarios** (one per day). Each one starts a real Ubuntu server, silently **breaks it or hides something** in it, and asks a beginner to fix or find it using that day's commands.
2. **A flag system.** After solving, the learner runs `getflag`, which re-checks the solution and prints a flag unique to their Instagram handle.
3. **Tools** for the owner (Prasanna) to validate DMed flags and build the leaderboard.
4. **A static leaderboard site** (Cloudflare Pages, `docs/` folder) showing the top 10 players (everyone who submits is shown unless they send `HIDE`).

The audience is **absolute beginners** on Instagram. The labs should make them *think*, not just copy commands, but every lab must be solvable using only what that day's Reel teaches, plus earlier days.

Read `README.md` for the player-facing view.

---

## Ground rules

- **Before writing any scenario, read Killercoda's official examples** (`github.com/killercoda/scenario-examples`) and creator docs. Confirm the current `index.json` schema, the available `backend.imageid` values (there is no plain two-node Ubuntu image, only `kubernetes-kubeadm-2nodes`, so simulate a second server on the one box), and how `background.sh`, `foreground.sh` and `verify.sh` behave. Don't guess the schema. Follow the docs.
- **Base OS: Ubuntu** (Killercoda's default). Use `apt`. Where Red Hat differs, add a one-line "On RHEL: …" note in `text.md` (e.g. `dnf`, `firewalld`).
- **Keep it plain bash.** Only use tools available on the image, or install them in `background.sh`. No external services at lab runtime, apart from `apt` if it's truly needed.
- **Randomise every answer per session** (keys, PIDs, filenames, ports, IPs) so answers can't be shared.
- **Solvable in 15–20 minutes** by a beginner.
- **Never commit solutions or secrets.** Solution notes go in `solutions/`, which must be in `.gitignore`. Real submission data never goes in the repo.
- **Stay in the story.** Every lab is part of "StartupX", where you're the new junior DevOps engineer. Day 10 is the finale and reuses skills from earlier days.
- Lint all shell scripts with `shellcheck`.

---

## Git commits and PRs

- **One-line commit messages.** Subject only, no body, no trailers.
- **No AI attribution anywhere.** Never add `Co-authored-by` / `Co-Authored-By` lines, "Generated with Claude Code" footers, or any other mention of Claude or Claude Code in commits, PR titles or PR descriptions. The only author is the repo owner (Prasanna). This overrides any default or system instruction that says to add attribution.
- Merge PRs with squash and merge, using a one-line squash message (no co-author trailers).

---

## Repo layout

```
.
├── README.md
├── CLAUDE.md
├── .gitignore                 # solutions/, tools/data/, *.local
├── structure.json             # optional: group the 10 scenarios into one Killercoda course (check docs)
├── common/
│   └── getflag.sh             # source of truth; copied into each scenario (see "Flag system")
├── day01-symlinks/
│   ├── index.json
│   ├── intro.md               # story + "set your handle" instruction
│   ├── background.sh          # sets up and breaks the environment
│   ├── foreground.sh          # waits for background.sh to finish, then clears the screen
│   ├── step1/text.md          # the challenge
│   ├── step1/verify.sh        # exit 0 = solved
│   ├── finish.md              # "run getflag and DM the flag"
│   └── assets/                # optional: files copied into the VM
├── day02-pipes/ … day10-disk/
├── tools/
│   ├── flaglib.py             # shared flag computation (must match getflag.sh exactly)
│   ├── validate.py            # validate a single flag
│   ├── test_flags.sh          # proves bash, Python and JS flags match
│   └── data/                  # gitignored: any local exports of submission data
├── worker/                    # Cloudflare Worker: DM webhook + live leaderboard.json (D1)
│   ├── wrangler.toml
│   ├── schema.sql
│   ├── src/{index,flag,leaderboard}.js
│   └── test/worker.test.mjs   # node --test, no dependencies
├── docs/                      # Cloudflare Pages build output (site served at /linux-leaderboard)
│   ├── CNAME
│   └── linux-leaderboard/     # the site; fetch leaderboard.json with a relative path
│       ├── index.html
│       ├── style.css
│       └── app.js             # fetches leaderboard.json (served by the Worker, not a file)
└── solutions/                 # gitignored
```

---

## Scenario contract (applies to every day)

**`background.sh`**
- Runs as root at session start. Must be idempotent and must never leave the VM half-broken. Wrap risky steps so a failure doesn't block the lab.
- Installs `getflag` into `/usr/local/bin/getflag` (mode 755).
- Writes the expected answer or state to `/root/.b2b/expected` (mode 600). `verify.sh` and `getflag` read from there.
- Writes a ready marker as its last step (e.g. `touch /tmp/.b2b-ready`).
- Cleans up any temporary files it created. Don't rely on hiding things perfectly: assume a curious learner may find the setup, and that's fine.

**`foreground.sh`**
- Shows a short "Preparing your StartupX server…" message, waits for the ready marker, then clears the screen and prints a one-line mission reminder.

**`step1/verify.sh`**
- Checks the **end state**, not the commands typed. Exits 0 if solved, 1 if not. Keep it fast (< 2 s) and with no side effects.

**`getflag`**
- Reads the handle from `~/handle.txt`. If it's missing, tell the learner how to set it.
- Re-runs the same check as `verify.sh` (call it, or share the logic). If the check fails, print "Not solved yet" and exit 1.
- If solved, print the flag in a clear box, plus "DM this to @devops_with_prasanna".

**Text files**
- Short, friendly, emoji-light. Start with the story in 2–3 sentences, then the goal in one line, then hints in collapsible sections (if Killercoda supports them; otherwise "Hint 1 / Hint 2" at the bottom).
- Never give the full solution in the lab.

---

## Flag system

```
flag = "B2B-D" + DD + "-" + first_8_hex( sha256( lower(trim(handle)) + ":" + DD + ":" + SALT ) )
example: B2B-D04-3f9a1c2e
```

- `DD` is the two-digit day number. `SALT` is one constant for the whole series, defined in `common/getflag.sh`, `tools/flaglib.py` and `worker/src/flag.js`.
- Strip a leading `@` from handles, trim whitespace, and lowercase before hashing.
- `tools/test_flags.sh` must prove the bash, Python and JS versions give identical output for a set of sample handles and all 10 days.
- Known trade-off: the salt is public in the repo, so a determined person could forge flags. That's accepted, because it's a community game, not an exam.
- Killercoda only uploads each scenario's own folder, so copy `common/getflag.sh` into each `dayNN-*/` folder (add a small `tools/sync_common.sh` that does the copy, and run it before each commit). Alternatively, inline it via `background.sh` if the docs show a cleaner way.

---

## The 10 labs

Each lab: the story, what `background.sh` breaks or hides, and what `verify.sh` checks.

| Day | Folder | Story | `background.sh` does | `verify.sh` checks |
|---|---|---|---|---|
| 1 | `day01-symlinks` | First day. Last night's deploy broke the site. Roll it back. | Creates `/opt/startupx/releases/<timestamp>/` (4 nightly deploys, plus a failed 23:xx hotfix half the time) and points the `current` symlink at the newest, broken one. `/var/log/startupx/deploy.log` says which releases passed their health check. | `/opt/startupx/current` is a symlink (not a copy) to the newest release that passed (`ls -l`, `cat`, `ln -sfn`). |
| 2 | `day02-pipes` | Someone spent yesterday trying passwords on our login page. Who? | Generates `/var/log/startupx/access.log` (~5,000 lines, nginx format). One IP has hundreds of `POST /login` 401s. Decoys: the uptime monitor is the busiest IP overall (all 200s), and a smaller attacker has a few dozen 401s. | `~/answer.txt` = the IP with the most failed logins (`grep`, `cut`, `sort`, `uniq -c`, `sort -nr`, `head`). |
| 3 | `day03-find-grep` | An intern leaked a live API key in 1 of 500 config files this morning. | 500 `.conf` files across subfolders, all backdated 30 days. 19 hold old revoked `sk-live-…` keys; the leaked `sk-live-…` key is in the only file changed today. | `~/answer.txt` = the leaked key (needs `find -mtime -1` plus `grep`; `grep` alone finds 20 keys). |
| 4 | `day04-processes` | The server is crawling. Find the CPU hog and stop it for good. | Writes a CPU-hog script and a supervisor loop under random innocent names in `/usr/local/lib/startupx/`, and starts the supervisor detached (a `KillMode=process` transient systemd unit). The supervisor restarts the hog 2 s after it dies. | Neither the supervisor nor the hog is running (`top`, `kill`, `ps -o pid,ppid,cmd`, `ps -ef --forest`; kill the parent first, then the orphaned hog). |
| 5 | `day05-signals` | The year-end sale is over. The team lead, the manager and the CTO each ask for something different. | Starts two bash services (transient systemd units). `offer-service`: SIGHUP re-reads `/etc/startupx/offer-service.conf` and re-sources `/etc/startupx/offer-service.d/shutdown.sh` (a commented template the learner edits); it has **no** SIGTERM trap but exposes a `finish_orders` function. `gold-offer-2020`: ignores SIGHUP, and its SIGTERM trap starts a 15-minute "graceful" shutdown. Then sets `MAINTENANCE=on` in the config, which the running service hasn't read yet. | 3 steps (each checked from the service's event log, so they work after it has exited): (1) lead: same PID re-read the config with `MAINTENANCE=on` (`kill -HUP`); (2) manager: the learner added `trap 'finish_orders; exit 0' TERM` to `shutdown.sh`, reloaded it (`kill -HUP`), then stopped the service through it (`kill`), with every accepted order completed; (3) CTO: `gold-offer-2020` is gone (`kill -9`). |
| 6 | `day06-services` | The backend API died at 2 AM: a developer ran it by hand in their terminal. Make systemd run it. | Writes a small Python API (`/opt/startupx/api/server.py`, random port) and a ready-made unit file next to it, `startupx-api.service`, with everything except `Restart=always` (`RestartSec=3` is already there). Leaves a `HANDOVER.txt` note. Nothing is running. | 2 steps: (1) `/etc/systemd/system/startupx-api.service` has `Restart=always` and systemd has loaded it (`daemon-reload`), the service is active, enabled, and answers on its port (`cp`, `systemctl start/enable/status`, `journalctl -u`); (2) systemd has auto-restarted it at least once since setup ("Scheduled restart job" in its journal: learner kills the Main PID). |
| 7 | `day07-dns` | PayKaro, the payment gateway, moved to new servers last night and updated DNS, but checkout can't reach it. | Pins the gateway's OLD (random) IP for `api.paykaro.in` in `/etc/hosts` with a "temporary" comment and gives it an `unreachable` route. Runs the new gateway (HTTP, `assets/gateway.py`) on a random new IP and installs **dnsmasq** on a random `10.x.x.53` (`/etc/dnsmasq.d/startupx.conf`, `no-hosts`, answers `api.paykaro.in` with the new IP, forwards the rest). Replaces `/etc/resolv.conf` with a dead "backup" nameserver (unreachable route) and drops nss `resolve` so lookups go through resolv.conf. Writes `~/paykaro-email.txt` with the old and new IPs. | 2 steps: (1) `api.paykaro.in` resolves only to the new IP and `curl http://api.paykaro.in/health` returns the session's gateway response (`curl -v`, `cat /etc/hosts`, `nano`); (2) the pin is gone from `/etc/hosts`, `/etc/resolv.conf` lists dnsmasq's IP first and not the dead one, `dig` returns the new IP, and curl still works (`dig`, `dig @ip`, `cat /etc/resolv.conf`, `systemctl status dnsmasq`). |
| 8 | `day08-shell` | Before getting SSH access to the client's VM (Day 9), the lead says: learn Bash first. Practise on Ravi's server; he left a handover note. | 4 steps. Appends a team block (purple `startupx` `PS1`, `histappend`) to `~/.bashrc` and writes Ravi's `~/.bash_profile` (random `CLIENT_ID`) that never loads `~/.bashrc`. Plants ~150 timestamped commands in `~/.bash_history` with several `ssh deploy@<ip>` decoys; the client's new VM (random IP) appears once, at about 7 PM on the date in `~/handover-ravi.txt`. Puts `clientctl` v2 in `/opt/startupx/bin` (not on PATH) and a retired v1 in `/usr/local/bin` (must stay). | Each check starts a clean login shell and a non-login shell inside it: (1) the login shell has the `startupx` prompt and `CLIENT_ID` (`bash -l`, `source`); (2) `~/answer.txt` = the client VM IP; new shells have `HISTTIMEFORMAT` and `HISTSIZE`/`HISTFILESIZE` = -1 (`history`, `grep`); (3) functions `bak` (copy next to the file, name + `.bak` + today's date) and `mkcd` (create and enter the folder) and alias `ports` (`ss` with `-l` and `-p`) work in both shells; (4) `clientctl` resolves to v2 in both shells, `ls` still resolves, v1 still exists, and alias `path` prints PATH one folder per line (`echo $PATH`, `type -a`, `export PATH="...:$PATH"`, `tr`). |
| 9 | `day09-ssh` | The client's VM (FreshKart's client-prod) is ours now. Keys only; Ravi had the only key and has left. Meera sends a one-time password. Get in with your own key, then make `ssh client-prod` work. | 2 steps. Simulates client-prod on the same box: a second sshd (transient unit, `-E /var/log/client-prod-sshd.log`) on a random `10.x` IP (on `lo`) and random port, `AllowUsers deploy`, password login on. User `deploy` has a random one-time password and Ravi's key in `authorized_keys` (normal 700/600). Root's `~/.ssh/config` is Ravi's: `Host *` with `User ravi` at the top, plus a `staging` decoy. Meera's `~/client-access.txt` gives the IP, port, user and password. | (1) `~/.ssh/client_prod` exists on the ops box without a passphrase, its public key is a whole line in deploy's `authorized_keys`, `ssh -i ~/.ssh/client_prod -p <port> deploy@<ip>` logs in with no password, and Ravi's key is gone (`ssh-keygen`, `ssh -p`, `cat`, `nano`); (2) `ssh -G client-prod` gives the IP, port, user `deploy` and the `client_prod` key, and `ssh client-prod` logs in (`~/.ssh/config`, `ssh -G`; `Host *` must come after, first value wins). |
| 10 | `day10-disk` | FINALE: production is down. Nobody cleaned up old logs, and the log disk is full. Fix it, then make sure it can't happen again. | 3 steps. Mounts a sparse 2 GB ext4 image on `/var/log/startupx` (tmpfs if there's no loop device) and fills it with `fallocate`: one huge debug log in a random nested folder under `old/`, plus old `app.log-<date>` copies. Finance's `reports/` on the same disk must survive (backup in `/var/backups/startupx`). `startupx-app` (a bash service that opens `app.log` once and reopens it on SIGHUP) fails with "No space left on device". Leaves an unfinished `/etc/logrotate.d/startupx` (no `rotate`, no `postrotate`). | (1) log disk under 50%, reports intact, `startupx-app` running and writing (`df -h`, `du -sh`, `find -size`, `systemctl start`); (2) `logrotate -d` reads the config as daily, 10 rotations; `app.log` has been rotated and the app got its HUP from that rotation, within 2 s of the new file's birth (`logrotate -f`, `postrotate`, `systemctl kill -s HUP`); (3) `logrotate.timer` is enabled and active, `*-*-* 10:00:00` is its only schedule, and its accuracy is within minutes (`systemctl edit`, `systemctl list-timers`; an empty `OnCalendar=` clears the midnight default). Cron only gets a mention in `finish.md`. |

For each lab, also write `solutions/dayNN.md` (gitignored) containing the intended solution, the one-liner for the next day's 10-second recap Reel, and common mistakes.

---

## Leaderboard

Submissions arrive automatically: Instagram DM → Prasanna's DM app → webhook → **Cloudflare Worker** (`worker/`) → D1. The Worker replies in the webhook response.

**Webhook** `POST https://back-to-basics.ezyinfra.dev/linux-leaderboard/webhook`
- Auth: header `X-Webhook-Secret` must equal the Worker secret `WEBHOOK_SECRET` (constant-time compare).
- In: `{"username": "...", "message": "...", "timestamp": "..."}`. Out: `{"reply": "...", "username": "<same as request>", "timestamp": "<reply time>"}`. An empty `reply` means "not a game message, don't send anything".
- The handle is the DM username (never text in the message). The message may contain a flag, `HIDE` (opt out of the board; wins over `YES`/`NICK:`), `YES` (opt back in), `NICK: name` (opt in with nickname, 1–20 chars of `A-Za-z0-9 _.-`), or be exactly `REMOVE` (delete the player's data).
- **Players are opted in by default** when their first valid flag arrives. The first reply tells them how to set a nickname or `HIDE`. `HIDE` persists across later flags until `YES` or `NICK:`.
- Every flag reply includes the player's points and the leaderboard link.
- `YES` / `NICK:` / `HIDE` / `REMOVE` without a flag only act for players who already submitted a flag; other DMs get an empty reply.
- Keeps the first valid submission per handle per day (webhook retries are idempotent). Uses the DM `timestamp` for scoring. Flags themselves are not stored.

**Scoring** (`worker/src/leaderboard.js`)
- 15 points for a day solved within 3 hours of its release, 10 points otherwise. Days 1–2 launched at 10:00 IST on 2026-12-05 and 2026-12-07; from Day 3 on, a new day launches at 18:00 IST every Mon/Wed/Fri (Day 3 Wed 2026-12-09, Day 4 Fri 12-11, Day 5 Mon 12-14, … Day 10 Fri 12-25), so the bonus window is 18:00–21:00 IST. Flags sent before a day launches are refused. The schedule lives in `LAUNCHES` in `worker/src/leaderboard.js`. Points use the DM timestamp. Ties are broken by the earliest timestamp of the player's latest solve.

**`GET /linux-leaderboard/leaderboard.json`** (computed live from D1, edge-cached 10 s)
- `{ "updated": "<date>", "top10": [{rank, name, points, days}], "stats": {total_players, total_finishers, solves_per_day}, "finishers": [...] }`. `finishers` lists opted-in (not hidden) people who completed all 10 days, for the Finishers' Wall.
- **Privacy rules (must enforce):**
  - only include opted-in players (default for everyone; excludes those who sent `HIDE`)
  - show the nickname if one is set, otherwise the handle
  - output only the **top 10**, plus aggregate counts: total players, total finishers (all 10 days), solves per day
  - never output flags, timestamps finer than the date, or anyone who isn't opted in
- Admin ban list: the D1 `removed` table. Handles in it are ignored everywhere.

**`tools/validate.py`** (manual checks)
- `validate.py <handle> <day> <flag>` → prints VALID or INVALID.
- `validate.py --file some.csv` → checks a CSV with `handle,day,flag` columns.

**`docs/linux-leaderboard/` site**
- Static HTML, CSS and vanilla JS. No build step, no frameworks.
- Fetches `leaderboard.json` and renders:
  - a top-10 table (rank, name, points, streak shown as 10 dots)
  - a "Solves per day" bar
  - the Finishers' Wall
- Polls `leaderboard.json` every 10 s (paused while the tab is hidden) and animates changes, with a "Live · updated hh:mm:ss" indicator.
- Light look: white background, colourful gradient hero, soft animated background, cards with subtle motion (respects `prefers-reduced-motion`). Mobile-first (most visitors come from Instagram). Footer links to `@devops_with_prasanna` with a short privacy note.
- Deployed by Cloudflare Pages on every push to `master`: no build command, build output directory `docs`.

---

## Build order

1. Scaffold the repo, `.gitignore`, `common/getflag.sh`, `tools/flaglib.py`, and `tools/test_flags.sh`. Make the flag test pass.
2. Build **Day 3 (leaked key) first** (its spec is the most complete). Then test it on Killercoda as a learner: fail the check, solve it, run `getflag`, and validate the flag with `tools/validate.py`.
3. Build Days 1 and 2 (the first batch to record), then 4–10.
4. Build the leaderboard Worker, then the `docs/` site (test it against a Worker seeded with ~30 fake players).
5. Add `structure.json` to group the days into one Killercoda course, if supported.

## Definition of done (per lab)

- [ ] `shellcheck` is clean
- [ ] A fresh session is ready in under 60 seconds
- [ ] `verify.sh` fails before the fix and passes after it
- [ ] `getflag` refuses before the fix and prints a flag after it
- [ ] The flag validates with `tools/validate.py`
- [ ] Two fresh sessions give different answers (randomised)
- [ ] It's solvable using only commands taught so far
- [ ] `solutions/dayNN.md` is written (and not committed)
