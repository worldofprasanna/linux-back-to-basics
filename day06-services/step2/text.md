# Kill it. Watch it come back.

> 🧑‍💻 *"Nice. But I want proof. If the API dies again tonight, does it really come back?"*

Remember Day 4? A supervisor kept restarting the CPU hog after every `kill`. Today **systemd** is the supervisor, and that's exactly what you want. `Restart=always` tells it: whenever this process dies, start it again (after `RestartSec=3`, 3 seconds).

**Goal:** kill the API's main process, then confirm that systemd brought it back with a **new PID**. Click **Check**.

<details>
<summary>Hint 1: which PID?</summary>

`systemctl status startupx-api` shows it on the `Main PID:` line. You already know how to stop a process by its PID.
</details>

<details>
<summary>Hint 2: did it come back?</summary>

Run `systemctl status startupx-api` again a few seconds later. If it says `activating (auto-restart)`, wait 3 seconds. Then compare the `Main PID`.

`journalctl -u startupx-api` tells the whole story: the process was killed, then `Scheduled restart job`, then a new start.
</details>

<details>
<summary>Hint 3: how do I stop it on purpose, then?</summary>

`systemctl stop startupx-api`. That tells systemd you mean it, so it won't restart it. (Don't do it now, or start it again before you click Check.)
</details>
