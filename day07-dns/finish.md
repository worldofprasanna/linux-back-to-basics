# Customers can pay again! 💳

`curl -v` showed you which IP this server was really using. `cat /etc/hosts` showed you where it came from: a "temporary" pin from months ago. You fixed the pin, and that got payments back.

Then you did the long-term fix. You deleted the pin, found that `/etc/resolv.conf` sent every DNS question to a server that was switched off, and pointed it at StartupX's own DNS server (dnsmasq). Now `dig` works, and the next time PayKaro moves, this server will follow on its own.

The lessons to keep:

- **`/etc/hosts` wins over DNS.** When one server can't reach a name that works everywhere else, compare `dig <name>` with `curl -v`. If they disagree, look in `/etc/hosts`.
- **`/etc/resolv.conf` decides who answers DNS.** When `dig` says `no servers could be reached`, read its `nameserver` line, and test a server with `dig @<ip> <name>` before you switch to it.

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
You'll be added to the leaderboard. Add `NICK: yourname` to use a nickname, or `HIDE` to stay off the board, e.g. `B2B-D07-1a2b3c4d HIDE`.

Check the leaderboard: https://back-to-basics.ezyinfra.dev/linux-leaderboard

Next up, on Mon 21 Dec at 6 PM IST: Day 8, the files your shell reads every time it starts.
