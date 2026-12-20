# Login shell vs normal shell

> 🧑‍💻 *"When you SSH into the client's VM you get a **login shell**. When you then type `bash` or open a new tmux pane, you get a **normal (non-login) shell**. They read different files when they start. Know which is which."*

| File | Read by | Put here |
|---|---|---|
| `/etc/profile` | login shells, **every user** | settings for everyone on the server (needs root) |
| `~/.bash_profile` | login shells, **only you** | `export`ed variables, like `CLIENT_ID`. Shells you start later inherit them |
| `~/.bashrc` | every new interactive non-login shell, **only you** | aliases, functions, the prompt (`PS1`). These are **not** inherited, so each shell needs to read them again |

One catch: when `~/.bash_profile` exists, a login shell reads **only** that file from your home folder. It skips `~/.profile` (which on Ubuntu loads `~/.bashrc`) and never reads `~/.bashrc` on its own.

| Command | What it does |
|---|---|
| `bash` | start a new normal shell inside this one (`exit` to come back) |
| `bash -l` | start a new **login** shell, the same kind SSH gives you |
| `echo $0` | `-bash` (with a dash) means this is a login shell |
| `cat <file>` / `nano <file>` | read / edit a file |
| `source <file>` | run a file in **this** shell (e.g. after editing it). `. <file>` is the same |

**Goal:** the StartupX team prompt (the purple `startupx:`), set in `~/.bashrc`, must also appear in **login shells**. Ravi's `CLIENT_ID` must still be set there too. Then click **Check**.

> The checks start brand-new shells, so only what you **save in a file** counts.

> On RHEL: root's `~/.bash_profile` already loads `~/.bashrc` out of the box, so this bug only shows up when someone replaces it.

<details>
<summary>Hint 1: see the bug</summary>

Run `bash`. Do you get the purple prompt? `exit`. Now run `bash -l`. Which files did each one read? `exit` again.
</details>

<details>
<summary>Hint 2: which file?</summary>

A login shell reads `~/.bash_profile`. Open it with `nano ~/.bash_profile`. Does it mention `~/.bashrc` anywhere?
</details>

<details>
<summary>Hint 3: the line</summary>

Add this line to the end of `~/.bash_profile`. It means "if `~/.bashrc` exists, run it here":

```bash
[ -f ~/.bashrc ] && source ~/.bashrc
```

Never do the opposite (load `.bash_profile` from `.bashrc`): they would load each other forever.
</details>
