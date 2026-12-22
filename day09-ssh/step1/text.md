# Get in with your own key

> 🧑‍💻 *"One key per client, named after it: `~/.ssh/client_prod`. Put it on client-prod, and take Ravi's key off while you're there."*

An SSH key is a **pair** of files:

- 🔒 **Private key** (`client_prod`): stays on your machine. Never copy it, never paste it anywhere.
- 🔓 **Public key** (`client_prod.pub`): one long line you can share. A server lets you in when your public key is a line in that user's **`~/.ssh/authorized_keys`** file, and your machine proves it holds the matching private key.

No password is ever sent. That's why FreshKart switched passwords off.

| Command | What it does |
|---|---|
| `ssh-keygen -t ed25519 -f ~/.ssh/<name>` | makes a key pair: `<name>` (private) and `<name>.pub` (public) |
| `cat ~/.ssh/client_prod.pub` | shows your public key: one line, starting `ssh-ed25519` |
| `client-console` | Meera's web console: a shell **on client-prod**, as `deploy`. `exit` brings you back |
| `nano ~/.ssh/authorized_keys` | (inside the console) the keys allowed to log in as `deploy`, one per line |
| `ssh -i <key> -p <port> <user>@<ip>` | log in with this key (`-i`), on this port (`-p`) |
| `ls -la ~/.ssh` | the files in `.ssh` **and their permissions** |

**Goal:**

1. Make a key pair at `~/.ssh/client_prod`. When it asks for a passphrase, press **Enter** twice (no passphrase, just for this lab).
2. Add your **public** key to `deploy`'s `authorized_keys` on client-prod, and delete Ravi's line.
3. Log in with your key, using the IP and port from `~/client-access.txt`:
   ```
   ssh -i ~/.ssh/client_prod -p <port> deploy@<ip>
   ```
   The first time, ssh asks if you trust the server: type `yes`. You're in when the prompt turns yellow: `deploy@client-prod`. Type `exit` to come back.

Then click **Check**.

<details>
<summary>Hint 1: getting your key into the console</summary>

You need the public key's text on the other side. In this terminal:

```bash
cat ~/.ssh/client_prod.pub
```

Select the whole line with your mouse and copy it. Then:

```bash
client-console
nano ~/.ssh/authorized_keys
```

Paste your key on a new line at the end, and delete Ravi's line (it ends with `ravi@ravi-thinkpad`). Save with `Ctrl+O`, `Enter`, exit with `Ctrl+X`. A public key must stay **one line**: if it got split into two, join it back.
</details>

<details>
<summary>Hint 2: "Permission denied (publickey)", but my key is in there!</summary>

Your ssh never tells you why a server refused you. The server writes the reason in **its own** log. Read it from the console:

```bash
client-console
tail -n 5 /var/log/auth.log
```

Look for a line starting `Authentication refused`. Which file or folder does it complain about?

> On RHEL: this log is `/var/log/secure`.
</details>

<details>
<summary>Hint 3: what "bad ownership or modes" means</summary>

"Modes" are permissions. Look at them, inside the console:

```bash
ls -ld ~/.ssh
ls -l ~/.ssh/authorized_keys
```

The letters are 3 groups: **owner**, **group**, **everyone else**. `r` = read, `w` = write, `x` = enter (for a folder). Remember Ravi's comment at the top of `authorized_keys`? He "opened up .ssh for everyone": `drwxrwxrwx` and `-rw-rw-rw-` mean **anyone** on client-prod can write there.

sshd refuses to trust that. If anyone could edit `authorized_keys`, anyone could add their own key and log in as `deploy`. So it ignores the file, even with your key in it.
</details>

<details>
<summary>Hint 4: fix the permissions</summary>

`chmod` sets permissions as 3 digits, one per group: add `4` for read, `2` for write, `1` for enter (folders). `7` = rwx, `6` = rw-, `0` = nothing. Inside the console, as `deploy`:

```bash
chmod 700 ~/.ssh                    # drwx------  only deploy can open the folder
chmod 600 ~/.ssh/authorized_keys    # -rw-------  only deploy can read and write the file
ls -la ~/.ssh
```

The owner (3rd column in `ls -l`) must be `deploy`. If it says `root`, run this on the ops box (outside the console): `chown -R deploy:deploy /home/deploy/.ssh`.

Now `exit` the console and run your `ssh -i ...` command again. Still refused? Read the newest lines of `/var/log/auth.log` again: it names the next thing to fix.
</details>
