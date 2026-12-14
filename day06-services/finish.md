# The API can't stay down any more 🛡️

The API doesn't live in anyone's terminal now. **systemd** owns it:

- 📄 **The unit file** in `/etc/systemd/system/` tells systemd what to run and how.
- 🔁 **`Restart=always`** makes systemd the API's supervisor: it dies, systemd starts it again.
- ▶️ **`systemctl start`** runs it now. **`systemctl enable`** runs it at every boot. Two different things.
- 🔍 **`systemctl status`** and **`journalctl -u`** tell you if it's running, and why it isn't.

The rule to remember: **`kill` goes behind systemd's back, `systemctl stop` tells it.** A `kill` looks like a crash, so systemd brings the service back.

You'll still see the old `service nginx restart` command in blog posts. On modern Linux it just passes your request on to `systemctl`.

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
You'll be added to the leaderboard. Add `NICK: yourname` to use a nickname, or `HIDE` to stay off the board, e.g. `B2B-D06-1a2b3c4d HIDE`.

Check the leaderboard: https://back-to-basics.ezyinfra.dev/linux-leaderboard

Next up, on Fri 18 Dec at 6 PM IST: the server can't reach the outside world. See you on Day 7.
