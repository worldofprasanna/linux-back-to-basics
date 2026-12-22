# You hold the keys to client-prod 🗝️

Meera from FreshKart: *"I can see your key on client-prod, and Ravi's is gone. Switching password logins off now. Welcome aboard."*

- 🔑 **Key pairs:** you make both files on **your** machine. The **private** key never leaves it. The **public** key (`.pub`) goes into `~/.ssh/authorized_keys` on the server, one line per key. To revoke someone's access, delete their line.
- 🛡️ **Keep `~/.ssh` private:** `chmod 700 ~/.ssh` and `chmod 600 ~/.ssh/authorized_keys`. If other users could write there, sshd ignores your keys.
- 🏷️ **`~/.ssh/config`** turns `ssh -i ~/.ssh/client_prod -p 2xxx deploy@10.x.x.x` into `ssh client-prod`. ssh keeps the **first** value it finds for each setting, so `Host *` goes at the **end**. `ssh -G <host>` shows what ssh will really use.

Shortcut for next time: `ssh-copy-id -i ~/.ssh/client_prod.pub -p <port> deploy@<ip>` does steps 2 and 3 for you. It logs in with the password once and adds your public key to `authorized_keys`.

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
