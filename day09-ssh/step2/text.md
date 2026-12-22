# One word: ssh client-prod

You're in. 🎉 Your lead isn't impressed by the command, though:

> 🧑‍💻 *"Nobody here types `-i`, `-p` and an IP at 2 AM. Every runbook says `ssh client-prod`. Make that work on the ops box."*

**`~/.ssh/config`** gives servers nicknames. Each `Host` line starts a block, and the indented lines under it are the settings for that nickname:

```
Host <nickname>
    HostName <ip>
    User <username>
    Port <port>
    IdentityFile ~/.ssh/<private-key>
```

After that, `ssh <nickname>` fills in everything for you. So do `scp` and `rsync`.

| Command | What it does |
|---|---|
| `cat ~/.ssh/config` | ssh's settings on this machine. Ravi already wrote some |
| `nano ~/.ssh/config` | edit them |
| `ssh -G client-prod` | prints the settings ssh **would** use for `client-prod`, without connecting |
| `ssh -G client-prod \| grep -E '^(hostname\|user\|port\|identityfile) '` | only the four that matter today |
| `ssh -v client-prod` | connect, and narrate every step |

**Goal:** `ssh client-prod`, with nothing else on the line, logs you in to client-prod as `deploy` with your `client_prod` key. Type `exit`, then click **Check**.

<details>
<summary>Hint 1: start from Ravi's file</summary>

```bash
cat ~/.ssh/config
```

Ravi has a `Host staging` block already. Add a `Host client-prod` block with the IP, port and user from `~/client-access.txt`, and your key: `IdentityFile ~/.ssh/client_prod`.
</details>

<details>
<summary>Hint 2: "ravi@...: Permission denied"?</summary>

Look at the start of that error. Who is ssh logging in as? Ask ssh which settings it really uses:

```bash
ssh -G client-prod | grep -E '^(hostname|user|port|identityfile) '
```

You wrote `User deploy`. So where does that other user come from? Read the whole `~/.ssh/config`, top to bottom.
</details>

<details>
<summary>Hint 3: first match wins</summary>

ssh reads `~/.ssh/config` from top to bottom, and for each setting it keeps the **first** value it finds. `Host *` matches **every** server, and Ravi put it at the top with `User ravi`. So by the time ssh reaches your block, `User` is already taken.

It's the same rule as `PATH` on Day 8: first match wins. Move your `client-prod` block above `Host *`, or better, move `Host *` to the very end of the file, where the general defaults belong.
</details>
