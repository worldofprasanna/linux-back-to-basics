# Hand the API to systemd

**systemd** is the first program Linux starts (PID 1). It starts every **service** on the server, watches it, and can restart it. You talk to it with **`systemctl`**.

systemd learns about a service from a **unit file**: a small text file that says what to run and how. The backend team has already written one for the API, but they didn't finish it. It's in **`/opt/startupx/api/`**, next to their note, `HANDOVER.txt`.

systemd looks for your own unit files in **`/etc/systemd/system/`**. (`/lib/systemd/system/` is for services that come with packages, like nginx.)

| Command | What it does |
|---|---|
| `cat <file>` | read a file |
| `nano <file>` | edit a file (`Ctrl+O`, `Enter` saves, `Ctrl+X` quits) |
| `cp <file> <folder>` | copy a file into a folder |
| `systemctl daemon-reload` | make systemd re-read unit files after you change one |
| `systemctl start <name>` | start a service now |
| `systemctl enable <name>` | start it at every boot |
| `systemctl status <name>` | is it running? Shows its PID and its last log lines |
| `journalctl -u <name>` | everything the service has logged (`-f` to follow it live) |

**Goal:**

1. Add the missing line **`Restart=always`** to the unit file, in its `[Service]` section.
2. Copy the unit file to the folder where systemd looks for your services.
3. **Start** the service `startupx-api`, and **enable** it so it starts at boot.

Then look at it with `systemctl status startupx-api` and `journalctl -u startupx-api`, and click **Check**.

> On RHEL: exactly the same. systemd and `systemctl` work the same way on RHEL, Fedora and Ubuntu.

<details>
<summary>Hint 1: where does the line go?</summary>

Open the file with `nano`. Put `Restart=always` on its own line inside the `[Service]` section, where the TODO comment is. Capital `R`, no spaces.
</details>

<details>
<summary>Hint 2: copying it</summary>

```bash
cp /opt/startupx/api/startupx-api.service /etc/systemd/system/
```
</details>

<details>
<summary>Hint 3: start and enable</summary>

`systemctl start startupx-api` starts it now. `systemctl enable startupx-api` makes it start at boot. They're two different things: you need both. (`systemctl enable --now` does both at once.)
</details>

<details>
<summary>Hint 4: I changed the file after copying it</summary>

systemd keeps its own copy of what it read. Tell it to read the files again, then restart the service:

```bash
systemctl daemon-reload
systemctl restart startupx-api
```
</details>

<details>
<summary>Hint 5: is the API really answering?</summary>

`journalctl -u startupx-api` shows which port it's listening on. Then `curl localhost:<port>`.
</details>
