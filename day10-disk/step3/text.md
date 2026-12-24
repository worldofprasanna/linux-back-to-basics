# Every day at 10 AM

> 🧑‍💻 *"Perfect. Last thing: I don't want you typing that command every day. Make it run at 10 AM, when the whole team is awake to notice if something breaks."*

`logrotate` doesn't stay running and watch your files. Something has to **start it**. On Ubuntu that's a **systemd timer**, a unit that starts a service on a schedule. It already exists: **`logrotate.timer`**. See when it runs next:

```bash
systemctl list-timers logrotate.timer
```

Midnight. When it goes off, it runs `logrotate` on every file in `/etc/logrotate.d/`, including yours. So you only need to change **the time**.

The timer came with Ubuntu, so don't edit its own file: an update would overwrite your change. `systemctl edit` lets you put your changes on top of it:

```bash
systemctl edit logrotate.timer
```

Type your lines **between the two comments at the top**, right where the cursor is. Anything lower down is ignored. Then save (`Ctrl+O`, `Enter`) and exit (`Ctrl+X`).

| Line | Meaning |
|---|---|
| `[Timer]` | the section these settings belong to. It goes first |
| `OnCalendar=` | empty: **forget the old schedule** |
| `OnCalendar=*-*-* 10:00:00` | every year, month and day, at 10:00:00 |
| `AccuracySec=1m` | start within 1 minute of that time. This timer's default is up to 1 hour late |

**Goal:** make `logrotate.timer` run **only** at 10 AM, every day, within a minute. Confirm the new time with `systemctl list-timers logrotate.timer`, then click **Check**.

You already tested the rotation by hand in step 2, so you don't have to wait for 10 AM.

> 🌍 10 AM means 10 AM on the **server's** clock. Run `date` to see it. Many servers run on UTC.

> On RHEL: the same. RHEL 9 also runs logrotate from `logrotate.timer`.

<details>
<summary>Hint 1: which lines do I need?</summary>

All four from the table, in that order, each on its own line.
</details>

<details>
<summary>Hint 2: why the empty OnCalendar line?</summary>

A timer can have many schedules, so a new `OnCalendar` line is **added** to the old one. Without the empty line, it runs at midnight **and** at 10 AM. Midnight would do the daily rotation, and 10 AM would have nothing left to do.
</details>

<details>
<summary>Hint 3: nothing changed after I saved</summary>

Your lines were probably below the second comment (`### Edits below this comment will be discarded`). Run `systemctl edit logrotate.timer` again and put them above it. `systemctl cat logrotate.timer` shows what systemd is using, with your changes at the bottom.
</details>
