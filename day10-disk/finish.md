# Production is up. You did it. 🏁

Orders are flowing, and that disk won't fill up with old logs again. You didn't just fix the outage, you made sure it can't come back. That's the job.

- 💾 **`df -h`** shows which disk is full. **`du -sh`** and **`find -size`** show what's filling it.
- 🔄 **`logrotate`** renames the log, creates a new one, compresses the old ones and deletes the oldest.
- 📞 **An app holds on to the file, not its name.** After a rename it keeps writing to the old file, until a signal like **HUP** tells it to open the new one.
- ⏰ **`logrotate.timer`** decides *when to check*. Your file in `/etc/logrotate.d/` decides *what to do*.

Good to know for later:

- `daily` checks once a day, so a log can still grow huge in between. Add `maxsize 100M` and run the timer hourly to catch that.
- Some apps don't understand HUP. `copytruncate` copies the log and then empties it, so no signal is needed, but a few lines can get lost.
- Before systemd timers there was **cron**, and you'll still see it everywhere. The same schedule in cron is `0 10 * * *`.

Get your flag:

```bash
getflag
```

Wrong handle in the box? Fix it and run `getflag` again:

```bash
echo "your_instagram_handle" > ~/handle.txt
getflag
```

DM the flag to **@devops_with_prasanna** on Instagram.
You'll be added to the leaderboard. Add `NICK: yourname` to use a nickname, or `HIDE` to stay off the board, e.g. `B2B-D10-1a2b3c4d HIDE`.

**That was Day 10 of 10.** Solved them all? You're on the **Finishers' Wall**: https://back-to-basics.ezyinfra.dev/linux-leaderboard

Missed a day? Every lab is still open, and each one is still worth 10 points.

On Day 1 you were the new junior rolling back your first bad deploy. Today production went down, and you brought it back. Well done.
