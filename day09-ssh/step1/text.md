# Get in with your own key

> 🧑‍💻 *"One key per client, named after it: `~/.ssh/client_prod`. Meera's password works once. Use it to put your key on client-prod, and take Ravi's key off while you're there."*

An SSH key is a **pair** of files:

- 🔒 **Private key** (`client_prod`): stays on **your** machine. Never copy it, never paste it anywhere.
- 🔓 **Public key** (`client_prod.pub`): one long line you can share. A server lets you in when your public key is a line in that user's **`~/.ssh/authorized_keys`** file.

Today there are **two machines**. Always check your prompt to know where you are:

| Machine | Prompt | What you do there |
|---|---|---|
| 💻 **Ops box**: this terminal, StartupX's server | your normal prompt | make the key pair, run `ssh` |
| ☁️ **client-prod**: FreshKart's VM | yellow `deploy@client-prod` | paste your **public** key into `authorized_keys` |

`ssh` takes you from the ops box to client-prod. `exit` brings you back.

**Goal:** follow these in order, using the IP, port and password from `cat ~/client-access.txt`.

1. 💻 **On the ops box**, make your key pair. When it asks for a passphrase, press **Enter** twice (no passphrase, just for this lab):
   ```
   ssh-keygen -t ed25519 -f ~/.ssh/client_prod
   ```
   Check you got both files: `ls ~/.ssh`. Then show your **public** key and copy the whole line: `cat ~/.ssh/client_prod.pub`
2. 💻 → ☁️ Log in to client-prod **with the password** (the first time, type `yes` to trust the server):
   ```
   ssh -p <port> deploy@<ip>
   ```
3. ☁️ **On client-prod** (yellow prompt), open `nano ~/.ssh/authorized_keys`. Paste your public key on a new line at the end, and delete Ravi's line (it ends with `ravi@ravi-thinkpad`). Save, then `exit`.
4. 💻 **Back on the ops box**, log in again, this time **with your key**:
   ```
   ssh -i ~/.ssh/client_prod -p <port> deploy@<ip>
   ```
   If it lets you in **without asking for a password**, your key works. `exit`, then click **Check**.

| Command | What it does |
|---|---|
| `ssh-keygen -t ed25519 -f <file>` | makes a key pair: `<file>` (private) and `<file>.pub` (public) |
| `ssh -p <port> <user>@<ip>` | log in to a server on this port |
| `ssh -i <key> ...` | log in with this private key |
| `nano <file>` | edit a file. Save with `Ctrl+O`, `Enter`, exit with `Ctrl+X` |

<details>
<summary>Hint 1: which key goes where?</summary>

Both files are made on the **ops box**, in its `~/.ssh` folder, and the private one never leaves it. Only the text of `client_prod.pub` travels: you copy it on the ops box and paste it on client-prod. It's one line starting with `ssh-ed25519`. If you see `BEGIN OPENSSH PRIVATE KEY`, you've got the wrong file.
</details>

<details>
<summary>Hint 2: copying and pasting the key</summary>

On the ops box, run `cat ~/.ssh/client_prod.pub`, select the whole line with your mouse, and copy it. Then on client-prod, in `nano`, go to the end of the file and paste. The key must stay **one line**: if it got split into two, join it back.
</details>

<details>
<summary>Hint 3: it still asks for a password</summary>

Then client-prod didn't match your key. Log in with the password again and check:

```bash
cat ~/.ssh/authorized_keys
```

Is your whole `ssh-ed25519 ...` line there? Compare it with `cat ~/.ssh/client_prod.pub` on the ops box. And did you remember `-i ~/.ssh/client_prod` in your ssh command?
</details>
