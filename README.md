# 🐧 Back to Basics: Linux — 10-Day Challenge

> **You just joined StartupX as a junior DevOps engineer. Every Monday, Wednesday and Friday, something on the server breaks. Can you fix it?**

A free, hands-on Linux series by [@devops_with_prasanna](https://instagram.com/devops_with_prasanna).
Every challenge: a short Reel teaches one topic → you get a broken server in your browser → you fix it → you get a flag → you DM the flag → you climb the leaderboard.

No install. No account needed. Just a browser.

---

## 🎮 How to play

1. **Watch the day's Reel** on Instagram released at 6 PM IST every Monday, Wednesday and Friday (Day 3: Wed 9 Dec, Day 4: Fri 11 Dec, Day 5: Mon 14 Dec, …).
2. **First Comment will be the link to playground** - Grab that link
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
7. **DM the flag** to [@devops_with_prasanna](https://instagram.com/devops_with_prasanna) before the next challenge opens.

Every flag is unique to your handle, so you can't copy a friend's. 😉

**New here? Start with Day 0.** It's a 5-minute practice lab that walks you through all of the steps above. Its flag doesn't earn points or put you on the leaderboard, but DM it anyway: the automatic reply confirms your flags will work on Day 1.

---

## 📅 The 10 days

| Day | Topic | The incident |
|---|---|---|
| 0 | Practice run (no points) | Set your handle, read the welcome note, try `getflag` |
| 1 | Symlinks & where apps live | Last night's deploy broke the website. Roll it back |
| 2 | Pipes (`grep`, `sort`, `uniq`) | Someone is attacking our login page. Who? |
| 3 | `find` + `grep` | An intern leaked a live API key in 1 of 500 files |
| 4 | Processes (`top`, `ps`, `kill`) | The server is crawling, and the CPU hog keeps coming back |
| 5 | Signals & `trap` (`kill -HUP`, `kill`, `kill -9`) | The sale is over: your lead, your manager and the CTO each need a different signal |
| 6 | systemd services (`systemctl`, `journalctl`) | The API died at 2 AM. Make systemd run it and bring it back |
| 7 | DNS & networking (`curl`, `dig`, `/etc/hosts`, `/etc/resolv.conf`) | The payment gateway moved, but our server can't find it |
| 8 | The shell (`.bash_profile`, `.bashrc`, `history`, `alias`, `PATH`) | Learn your shell before you get the client's VM |
| 9 | SSH keys (`ssh-keygen`, `authorized_keys`, `~/.ssh/config`) | Get into the client's VM with your own key, then make `ssh client-prod` just work |
| 10 | Disk usage & log rotation (`df`, `du`, `logrotate`, systemd timers) | FINALE: production is down, the disk is full. Fix it, and make sure it never happens again |

Labs open in order. Each one is built to take 15–20 minutes.

---

## 🏆 Leaderboard

Live leaderboard: **https://back-to-basics.ezyinfra.dev/linux-leaderboard**

**Scoring**
- ⚡ 15 points if you solve a day within 3 hours of its release (6 PM – 9 PM IST, the same day)
- ✅ 10 points for solving it any time after that
- 🔥 Finish all 10 days to join the **Finishers' Wall**

**Privacy**
- When you DM your first flag, you're **added to the leaderboard** under your handle. You get an automatic reply confirming your flag, with a link to the board.
- Don't want to be shown? Send `HIDE` (with your flag or on its own) to stay off the board. Your solves still count, and `YES` puts you back on. Send `NICK: yourname` to show a nickname instead of your handle.
- Only the **top 10** are shown publicly, along with the total number of finishers. No full ranking, no one shown at the bottom.
- I only store your handle, which days you solved and when, and whether you chose to hide. No email or phone number.
- DM `REMOVE` at any time to delete your data and be taken off the board.
- All submission data is deleted 30 days after the series ends.

---

## 🛠 For contributors

Repo layout:

```
.
├── day00-welcome/           # practice run: teaches the loop, no points
├── day01-symlinks/          # one Killercoda scenario per day
│   ├── index.json
│   ├── intro.md
│   ├── background.sh        # breaks the environment
│   ├── foreground.sh        # shows "preparing..." until ready
│   ├── step1/text.md
│   ├── step1/verify.sh      # the "Check" button
│   └── finish.md
├── ...
├── day10-disk/
├── common/getflag.sh        # installed into every lab as /usr/local/bin/getflag
├── tools/                   # flag library and checks
├── worker/                  # Cloudflare Worker: DM webhook + live leaderboard
├── docs/                    # leaderboard site (Cloudflare Pages)
└── CLAUDE.md                # build instructions for coding agents
```

Scenarios are synced to Killercoda automatically on every push to `main`.

---

Made with ☕ by Prasanna · [ezyinfra.dev](https://ezyinfra.dev)
