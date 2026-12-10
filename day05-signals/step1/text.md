# Team lead: reload, don't restart

> 🧑‍💻 *"I set `MAINTENANCE=on` in `/etc/startupx/offer-service.conf`. The offer service only reads that file when it starts, so it's still taking new orders. Make it re-read the config. Don't restart it: it's holding customers' orders."*

`kill` sends a **signal**, a short message to a running process. These are the three you need today:

| Signal | Number | Send it with | Usually means |
|---|---|---|---|
| SIGHUP | 1 | `kill -HUP <PID>` | "re-read your config" (reload) |
| SIGTERM | 15 | `kill <PID>` | "please stop" |
| SIGKILL | 9 | `kill -9 <PID>` | "stop NOW" (can't be caught or ignored) |

Two services are running: `offer-service` (this year) and `gold-offer-2020` (the old one). Each writes a log in `/var/log/startupx/`.

**Goal:** make `offer-service` switch to maintenance mode **without restarting it** (it must keep the same PID). Then click **Check**.

> Stopped it by mistake? Start a new session. You'll get a fresh server in a few seconds.

<details>
<summary>Hint 1: find the right PID</summary>

`pgrep -a offer` lists both services with their PIDs. You want `offer-service`, not `gold-offer-2020`.
</details>

<details>
<summary>Hint 2: watch it happen</summary>

`tail -f /var/log/startupx/offer-service.log` shows orders arriving live. Press `Ctrl+C` to stop watching. Open a second terminal tab (the `+` at the top) to keep the log open while you work.
</details>

<details>
<summary>Hint 3: which signal?</summary>

Look at the table: one signal means "re-read your config".
</details>
