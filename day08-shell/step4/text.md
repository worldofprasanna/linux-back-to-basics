# Teach PATH where your tools are

> 🧑‍💻 *"Ravi typed `/opt/startupx/bin/clientctl status` in full every single time. Make `clientctl` just work. And don't touch the old v1 in /usr/local/bin: the billing team still uses it."*

When you type a command name, bash looks through the folders in **`$PATH`**, **from left to right**, and runs the **first** match it finds. If no folder has it: `command not found`.

| Command | What it does |
|---|---|
| `echo $PATH` | the folders bash searches, separated by `:` |
| `echo $PATH \| tr ':' '\n'` | the same, one folder per line (`tr` swaps every `:` for a new line) |
| `type -a clientctl` | every `clientctl` bash can find, in search order |
| `which clientctl` | the one that will run |
| `ls /opt/startupx/bin` | what's in a folder |
| `export PATH="/new/folder:$PATH"` | put a folder **in front of** the others (`$PATH` keeps the old ones) |

> ⚠️ `export PATH=/new/folder` **replaces** the whole list. After that even `ls` is "command not found". If that happens, open a new shell with `bash -l` and fix the file.

**Goal:**

1. In every new shell, typing `clientctl` runs **v2** from `/opt/startupx/bin`. Every other command still works, and v1 stays where it is.
   Save the PATH change in **`~/.bash_profile`**, **above** the line that loads `~/.bashrc` (the one you added in step 1).
2. An **alias** `path` that prints your PATH with each folder on its own line, not one long string. Save it with your other shortcuts.

Then click **Check**.

> On RHEL: the same. RHEL's default `~/.bashrc` also adds `~/bin` and `~/.local/bin` to PATH. To change PATH for every user, use `/etc/profile` or a file in `/etc/profile.d/`.

<details>
<summary>Hint 1: why do I get v1?</summary>

Run `clientctl`, then `type -a clientctl`. bash finds v1 in `/usr/local/bin`, and `/opt/startupx/bin` isn't in PATH at all.
</details>

<details>
<summary>Hint 2: front or back?</summary>

`PATH="$PATH:/opt/startupx/bin"` adds it at the end, so v1 still wins. Put the new folder at the front.
</details>

<details>
<summary>Hint 3: where exactly in ~/.bash_profile?</summary>

PATH is an exported variable: you set it once at login, and every shell you start from there inherits it. That's why it goes in `~/.bash_profile` (step 1), not in `~/.bashrc`.

Put it **above** the line that loads `~/.bashrc`. bash runs the file from top to bottom, so this way PATH is already complete when `~/.bashrc` runs, and anything in there (your aliases and functions too) can find `clientctl`. Open the file with `nano ~/.bash_profile` and make it look like this:

```bash
export CLIENT_ID=cx-......        # Ravi's lines, leave them
export EDITOR=nano
export PATH="/opt/startupx/bin:$PATH"     # 1. PATH first
[ -f ~/.bashrc ] && source ~/.bashrc       # 2. then load ~/.bashrc
```

Save, then start a fresh login shell with `bash -l` and run `clientctl` and `type -a clientctl`.
</details>

<details>
<summary>Hint 4: the path alias</summary>

The `path` alias is a shortcut like `ports`, so it goes where `ports` went. Mind the quotes: wrap the alias in single quotes `'...'`, so `$PATH` is read each time you run `path` and not frozen when you define it. Inside, use double quotes: `":"` and `"\n"`.
</details>
