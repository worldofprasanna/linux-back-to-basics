# Rotate the logs

> 🧑‍💻 *"We're back! But that log grows every second. In a few weeks we'd be right here again. Ravi started a logrotate config for it. Finish it."*

**`logrotate`** comes with Ubuntu. Each time it runs, it does this:

```
app.log.1  →  app.log.2.gz    older logs get compressed
app.log    →  app.log.1       today's log is renamed
              app.log         a new, empty one is created
              the oldest log is deleted
```

It reads its rules from files in **`/etc/logrotate.d/`**. Ravi's is `/etc/logrotate.d/startupx`:

| Line | Meaning |
|---|---|
| `daily` | rotate once a day |
| `rotate <number>` | keep this many old logs, delete the rest |
| `compress` | squeeze old logs into `.gz` files |
| `delaycompress` | but leave the newest old log as plain text |
| `postrotate` ... `endscript` | commands to run right after a rotation |

**Part A: keep 10 old logs**

1. Open the file with `nano /etc/logrotate.d/startupx` and replace **TODO 1** with the right line.
2. Don't wait a day to see it work. `-f` forces a rotation now:
   ```
   logrotate -f /etc/logrotate.d/startupx
   ```
3. Wait a few seconds, then look: `ls -l /var/log/startupx`

🤔 **Orders are still coming in. So why is `app.log` empty?** Which file is growing?

**Part B: tell the app**

The app opened its log **once**, when it started. Renaming a file doesn't disconnect the app from it, so it's still writing to the same file, which is now called `app.log.1`.

On Day 5 you used a signal that tells a program "read your files again", without stopping it: **HUP**. This app closes its log and opens `app.log` again when it gets one.

4. Replace **TODO 2** with a `postrotate` block that sends `startupx-app` a HUP.
5. Force a rotation again, and look at `app.log`. It should be growing now. Click **Check**.

> On RHEL: the same, but its default settings name old logs by date (`app.log-20261225`) instead of `app.log.1`.

<details>
<summary>Hint 1: what does TODO 1 look like?</summary>

It's one line from the table above, with the number of logs to keep. Delete the `#` line, or write yours under it.
</details>

<details>
<summary>Hint 2: how do I send a HUP to a service?</summary>

`kill -HUP <PID>` needs a PID, and the PID changes every time the app restarts. systemd always knows the current one, so let it send the signal:

```bash
systemctl kill -s HUP startupx-app
```

Despite its name, this doesn't kill the app. It only sends the signal you ask for.
</details>

<details>
<summary>Hint 3: what does a postrotate block look like?</summary>

`postrotate` and `endscript` each go on their own line, inside the `{ }`. Your command goes between them:

```
    postrotate
        <your command>
    endscript
```
</details>

<details>
<summary>Hint 4: I fixed the config, but Check still says no</summary>

The config is only used when `logrotate` runs. Run `logrotate -f /etc/logrotate.d/startupx` again after every change, and read any error it prints.
</details>
