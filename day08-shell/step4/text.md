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
<summary>Hint 3: which file?</summary>

PATH is an exported variable, and every shell you start from a login shell inherits it. So it belongs in `~/.bash_profile` (step 1). Then `source ~/.bash_profile`, or start a fresh `bash -l`, and run `clientctl`.

The `path` alias is a shortcut like `ports`, so it goes where `ports` went. Mind the quotes: wrap the alias in single quotes `'...'`, so `$PATH` is read each time you run `path` and not frozen when you define it. Inside, use double quotes: `":"` and `"\n"`.
</details>
