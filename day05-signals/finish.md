# The sale is over. Cleanly. 🎉

Three people, three signals, and one trap you wrote yourself:

- 🧑‍💻 **Team lead, SIGHUP** (`kill -HUP`): `offer-service` re-read its config and switched to maintenance mode with no restart and no lost orders. nginx and sshd reload the same way.
- 🧑‍💼 **Manager, your `trap` + SIGTERM** (`kill`): a program only cleans up if its code says so. Your `trap 'finish_orders; exit 0' TERM` taught it to finish every paid order before leaving. Real services ship with traps like this.
- 👔 **CTO, SIGKILL** (`kill -9`): the 2020 gold offer trapped SIGTERM and stalled, so the kernel stopped it, no questions asked. SIGKILL can't be trapped, which is also why it never gets to save anything.

The rule to remember: **TERM first. KILL only when TERM fails.**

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
You'll be added to the leaderboard. Add `NICK: yourname` to use a nickname, or `HIDE` to stay off the board, e.g. `B2B-D05-1a2b3c4d HIDE`.

Check the leaderboard: https://back-to-basics.ezyinfra.dev/linux-leaderboard

See you on Wed 16 Dec at 6 PM IST for Day 6!
