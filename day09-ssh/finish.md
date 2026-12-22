# You hold the keys to client-prod 🗝️

Meera from FreshKart: *"I can see your key in the log, and Ravi's is gone. Welcome aboard."*

- 🔑 **Key pairs:** the **private** key never leaves your machine. The **public** key (`.pub`) goes into `~/.ssh/authorized_keys` on the server, one line per key. To revoke someone's access, delete their line.
- 🛡️ **sshd is picky about permissions.** If anyone else could write to `~/.ssh` or `authorized_keys`, it ignores them. `chmod 700 ~/.ssh` and `chmod 600 ~/.ssh/authorized_keys`, owned by the user. `chmod 777` never fixes SSH, it breaks it.
- 🔍 **"Permission denied (publickey)" never says why.** The server does, in `/var/log/auth.log` (`/var/log/secure` on RHEL).
- 🏷️ **`~/.ssh/config`** turns `ssh -i ~/.ssh/client_prod -p 2xxx deploy@10.x.x.x` into `ssh client-prod`. ssh keeps the **first** value it finds for each setting, so `Host *` goes at the **end**. `ssh -G <host>` shows what ssh will really use.

Bonus: `ssh-copy-id -i ~/.ssh/client_prod.pub -p <port> deploy@<ip>` adds your key for you. But it needs one password login to do it, and on client-prod passwords are off. That's why you did it by hand.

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
You'll be added to the leaderboard. Add `NICK: yourname` to use a nickname, or `HIDE` to stay off the board, e.g. `B2B-D09-1a2b3c4d HIDE`.

Check the leaderboard: https://back-to-basics.ezyinfra.dev/linux-leaderboard

Next up, on Fri 25 Dec at 6 PM IST: the FINALE. Production is down, and the disk is full. See you on Day 10.
