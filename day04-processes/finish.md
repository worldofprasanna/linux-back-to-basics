# The server can breathe again! 😮‍💨

You found the hog with `top`, saw it come back with a new PID, followed its **PPID** to the parent, and stopped them in the right order.

When you killed the parent, the hog didn't die with it. It became an **orphan**, and Linux handed it to **PID 1** (`systemd`), the ancestor of every process on the server. PID 1 doesn't restart anything on its own, which is why your second `kill` finally worked.

Supervisors like this are everywhere: `systemd`, Docker and Kubernetes all restart crashed programs on purpose. Usually that's exactly what you want. Today it was in the way.

Get your flag:

```bash
getflag
```

Wrong handle in the box? Fix it and run `getflag` again:

```bash
echo "your_instagram_handle" > ~/handle.txt
getflag
```

DM the flag to **@devops_with_prasanna** on Instagram before the next challenge opens.
You'll be added to the leaderboard. Add `NICK: yourname` to use a nickname, or `HIDE` to stay off the board, e.g. `B2B-D04-1a2b3c4d HIDE`.

Check the leaderboard: https://back-to-basics.ezyinfra.dev/linux-leaderboard

Next up, on Mon 14 Dec at 6 PM IST: the year-end sale ends, and you'll shut it down with three different signals. See you on Day 5.
