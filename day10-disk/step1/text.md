# Put out the fire

The app is a service called **`startupx-app`**. Start by asking it what's wrong, like you did on Day 6: `systemctl status startupx-app`.

Its logs live on their own disk, mounted at **`/var/log/startupx`**. That disk is full, so the app can't write a single line, and it stops.

| Command | What it does |
|---|---|
| `df -h` | how full is each disk? |
| `du -sh <folder>/*` | how big is each thing in this folder? |
| `find <folder> -size +100M` | find files bigger than 100 MB |
| `rm <file>` | delete a file. There is no undo |
| `systemctl start <name>` | start a service |

**Goal:**

1. Find what's eating the disk.
2. Delete **old logs** until the disk is **under 50%** full.
3. Start `startupx-app` again, and check that it stays up.

Then click **Check**.

> ⚠️ Not everything on that disk is a log. The `reports/` folder belongs to **finance**. Look before you delete.

<details>
<summary>Hint 1: where did the space go?</summary>

`df -h` tells you **which disk** is full. `du` tells you **what** is filling it. Start at the top, then go into the biggest folder and ask again:

```bash
du -sh /var/log/startupx/*
```
</details>

<details>
<summary>Hint 2: a faster way</summary>

You used `find` on Day 3 to search by date. It can also search by size:

```bash
find /var/log/startupx -size +100M
```
</details>

<details>
<summary>Hint 3: what is safe to delete?</summary>

Logs from past days: the debug log deep inside `old/`, and the `app.log-<date>` copies. Keep `app.log` (today's log) and `reports/`.
</details>

<details>
<summary>Hint 4: the disk is free, but the app is still down</summary>

A service that failed doesn't notice that you fixed the disk. Start it yourself with `systemctl start startupx-app`, then watch the orders come in with `tail -f /var/log/startupx/app.log` (`Ctrl+C` to stop watching).
</details>
