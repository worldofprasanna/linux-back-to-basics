# 🐧 Back to Basics: Linux — 10-Day Challenge

> **You just joined StartupX as a junior DevOps engineer. Every day, something on the server breaks. Can you fix it?**

A free, hands-on Linux series by [@devops_with_prasanna](https://instagram.com/devops_with_prasanna).
Every day: a short Reel teaches one topic → you get a broken server in your browser → you fix it → you get a flag → you DM the flag → you climb the leaderboard.

No install. No account needed. Just a browser.

---

## 🎮 How to play

1. **Watch the day's Reel** on Instagram.
2. **Comment the keyword** (e.g. `LINUX4`) → you'll get the lab link by DM.
3. **Open the lab** on Killercoda. You get a real Ubuntu server in your browser.
4. **Set your handle** first (instructions are in the lab):
   ```bash
   echo "your_instagram_handle" > ~/handle.txt
   ```
5. **Solve the problem**, then click **Check**.
6. **Get your flag** by running:
   ```bash
   getflag
   ```
7. **DM the flag** to [@devops_with_prasanna](https://instagram.com/devops_with_prasanna) before midnight IST.

Every flag is unique to your handle, so you can't copy a friend's. 😉

---

## 📅 The 10 days

| Day | Topic | The incident |
|---|---|---|
| 1 | Filesystem & navigation | Find where the app's config and logs live |
| 2 | Files & archives (`tar`) | Restore yesterday's backup to the right place |
| 3 | Pipes & redirection | Which IP hit our server the most? |
| 4 | `find` + `grep` | An intern leaked an API key in 1 of 500 files |
| 5 | Users, groups & permissions | A new dev can't write to the shared folder |
| 6 | Processes, CPU & memory | The server is crawling. Who's eating it? |
| 7 | Services & logs | nginx won't start. Read the logs, fix it |
| 8 | Networking & ports | The app runs, but nobody can reach it |
| 9 | SSH | Log in to the second server with a key, then lock it down |
| 10 | Disk, scripts & cron | Production is down: disk full. Fix it forever |

Labs open in order. Each one is built to take 15–20 minutes.

---

## 🏆 Leaderboard

Live leaderboard: **https://learn.worldofprasanna.dev/linux-leaderboard**

**Scoring**
- ✅ 10 points for each day solved
- ⚡ +5 bonus for the first 10 correct flags of each day
- 🔥 Finish all 10 days to join the **Finishers' Wall**

**Privacy**
- The leaderboard is **opt-in**. When you DM your flag, add `YES` to be shown, or `NICK: yourname` to show a nickname instead.
- Only the **top 10** are shown publicly, along with the total number of finishers. No full ranking, no one shown at the bottom.
- I only store your handle, the day and the flag. No email or phone number.
- DM `REMOVE` at any time to be taken off the board.
- All submission data is deleted 30 days after the series ends.

---

## 🧰 Want to practise more?

- [Killercoda Ubuntu playground](https://killercoda.com/playgrounds) — free, empty Linux server
- [OverTheWire: Bandit](https://overthewire.org/wargames/bandit/) — a great next step after Day 10

---

## 🛠 For contributors

Repo layout:

```
.
├── day01-filesystem/        # one Killercoda scenario per day
│   ├── index.json
│   ├── intro.md
│   ├── background.sh        # breaks the environment
│   ├── foreground.sh        # shows "preparing..." until ready
│   ├── step1/text.md
│   ├── step1/verify.sh      # the "Check" button
│   └── finish.md
├── ...
├── day10-disk-cron/
├── common/getflag.sh        # installed into every lab as /usr/local/bin/getflag
├── tools/                   # validate flags, build the leaderboard
├── docs/                    # GitHub Pages leaderboard site
└── CLAUDE.md                # build instructions for coding agents
```

Scenarios are synced to Killercoda automatically on every push to `main`.

---

Made with ☕ by Prasanna · [ezyinfra.dev](https://ezyinfra.dev)
