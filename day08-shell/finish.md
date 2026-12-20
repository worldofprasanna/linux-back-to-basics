# You know your shell now 🐚

Your lead is happy: *"Now I can give you the client's VM."*

- 🔑 **Login shell** (SSH, `bash -l`) reads `/etc/profile`, then `~/.bash_profile`. **Normal shell** (`bash`, a new tmux pane) reads `~/.bashrc`.
- 📦 **Exported variables** (`CLIENT_ID`, `PATH`) go in `~/.bash_profile`: new shells inherit them. **Aliases, functions and the prompt** go in `~/.bashrc`: each shell must read them again. And `~/.bash_profile` should load `~/.bashrc`.
- 🕰️ **`history`** remembers everything you type. `HISTTIMEFORMAT` adds the when, `HISTSIZE=-1` and `HISTFILESIZE=-1` keep all of it, and `history | grep` finds it fast.
- ⚡ An **alias** is a nickname (`ports`, `path`). A **function** takes arguments and runs inside your shell (`bak`, `mkcd`), so it can use `$1` twice and can `cd`.
- 🧭 **`PATH`** is searched left to right, first match wins. Add folders with `$PATH`, never replace it.

Your new everyday kit: `bak` before every config edit, `mkcd` for new folders, `ports` when something won't connect, `path` when a command is "not found".

Did you `clientctl`? It shows your `CLIENT_ID`, because the login shell exported it.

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
You'll be added to the leaderboard. Add `NICK: yourname` to use a nickname, or `HIDE` to stay off the board, e.g. `B2B-D08-1a2b3c4d HIDE`.

Check the leaderboard: https://back-to-basics.ezyinfra.dev/linux-leaderboard

Next up, on Wed 23 Dec at 6 PM IST: you SSH into the client's VM, and passwords are banned. See you on Day 9.
