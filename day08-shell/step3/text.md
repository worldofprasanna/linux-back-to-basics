# Shortcuts: functions and an alias

> 🧑‍💻 *"Ravi typed `ss -tulpn` forty times a day, and `mkdir -p some/folder && cd some/folder` every time he made a folder. Worse, he edited config files without a backup. Make shortcuts. You'll use them on the client VM every day."*

- An **alias** is a nickname: bash swaps the name for its text, then adds whatever you typed after it. `alias ll='ls -la'` makes `ll /tmp` run `ls -la /tmp`.
- A **function** is a small named script that runs **inside your shell**. It gets your arguments as `$1`, `$2`... and can use them anywhere, more than once. Because it runs in your shell, its `cd` moves **you**.

| Command | What it does |
|---|---|
| `alias name='command'` | make an alias (no spaces around `=`) |
| `alias` | list all aliases |
| `unalias name` | delete an alias |
| `name() { cmd1 "$1" && cmd2 "$1"; }` | make a function |
| `type name` | is `name` an alias, a function, a builtin or a file? |
| `ss -tulpn` | every listening port (`-l`) and the process that owns it (`-p`); `-t`/`-u` TCP and UDP, `-n` numbers instead of names |
| `cp <file> <copy>` | copy a file |
| `date +%F` | today's date, like `2026-12-21`. Inside a command: `$(date +%F)` |

**Goal:**

1. A **function** `bak`: give it a file, and it makes a copy next to it with `.bak` and today's date on the end. `bak /etc/hosts` makes `/etc/hosts.bak.2026-12-21`. Run it before you edit any config file.
2. A **function** `mkcd`: it creates a folder (and any missing parent folders) and moves you into it, in one go. After `mkcd /tmp/a/b`, `pwd` prints `/tmp/a/b`.
3. An **alias** `ports`: it runs `ss` with the flags that show every listening port and which process owns it.
4. All three must work in **every** new shell, login or not.

Then click **Check**.

<details>
<summary>Hint 1: why can't bak and mkcd be aliases?</summary>

An alias can only put your arguments at the **end**. `bak` needs the file name twice (copy **from** it, copy **to** it + `.bak`), and so does `mkcd` (`mkdir -p` it, then `cd` into it). A function can use `$1` as many times as it likes.
</details>

<details>
<summary>Hint 2: which file?</summary>

Aliases and functions are not passed to new shells, so they belong in the file that every new shell reads (step 1). After editing it, `source` it to use them right away, then test with `type bak`, `type mkcd` and `type ports`.
</details>

<details>
<summary>Hint 3: the shape of a function</summary>

```bash
mkcd() { mkdir -p "$1" && cd "$1"; }
```

`bak` has the same shape, with one `cp` inside. Build the new name from `"$1"`, `.bak.` and `$(date +%F)`. Test it: `bak ~/handover-ravi.txt; ls ~`
</details>
