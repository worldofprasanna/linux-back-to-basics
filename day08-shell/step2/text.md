# Dig through history

> 🧑‍💻 *"Ravi logged in to the client's new VM once and never wrote the IP down. Bash remembers every command he typed. Find it."*

Every command you type is saved, and bash writes it to **`~/.bash_history`** when the shell exits. `history` lists the commands. Ravi's history has his timestamps in it, but `history` only shows them when **`HISTTIMEFORMAT`** is set.

| Command | What it does |
|---|---|
| `history` | list the commands, numbered |
| `history 20` | only the last 20 |
| `history \| grep ssh` | only the lines with `ssh` in them (Day 2 pipes!) |
| `HISTTIMEFORMAT="%F %T "` | from now on, `history` shows the date (`%F`) and time (`%T`) of each command |
| `HISTSIZE=-1` | keep every command in this shell's history list (`-1` = no limit) |
| `HISTFILESIZE=-1` | never trim `~/.bash_history` (`-1` = no limit) |
| `!42` | run command number 42 again |
| `Ctrl+R`, then type | search your history as you type (`Ctrl+R` again for older matches) |

> `history` shows the list this shell loaded when it started. If you don't see Ravi's commands, start a fresh shell with `bash`.

**Goal:**

1. Read Ravi's note (`cat ~/handover-ravi.txt`). Find the IP of the client's **new** VM in the history and save it: `echo <ip> > ~/answer.txt`
2. Never lose history again. In every new shell:
   - `history` shows the date and time of each command (`HISTTIMEFORMAT`)
   - history is unlimited (`HISTSIZE` and `HISTFILESIZE` both `-1`)

   Save these in the right startup file.

Then click **Check**.

<details>
<summary>Hint 1: so many servers</summary>

Ravi SSHed into lots of machines. `history | grep ssh` shows them all, but not when. Set `HISTTIMEFORMAT="%F %T "` and run it again. Now find the date in Ravi's note, around 7 PM.
</details>

<details>
<summary>Hint 2: make it permanent</summary>

`HISTTIMEFORMAT=...` typed in the terminal only lasts until this shell exits. Put it in a startup file. Which one does **every** new shell read? (Step 1.) Use `export HISTTIMEFORMAT="%F %T "`, then `source` the file.
</details>

<details>
<summary>Hint 3: my history is still limited</summary>

Ubuntu's `~/.bashrc` already has `HISTSIZE=1000` and `HISTFILESIZE=2000`. Change those two lines to `-1`, or add yours further down: the last value set wins. Check with `echo $HISTSIZE $HISTFILESIZE` in a new `bash`.
</details>
