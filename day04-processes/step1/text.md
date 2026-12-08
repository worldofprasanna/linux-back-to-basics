# Stop the CPU hog for good

Every program that's running is a **process**, and every process has a number, its **PID**.

Every process was also started by another process, its **parent**. The parent's PID is called the **PPID**. Most parents just start a program and leave it alone. Some are **supervisors**: if their child dies, they start it again.

| Command | What it does |
|---|---|
| `top` | live list of processes, the hungriest at the top. Press `q` to quit |
| `kill <PID>` | asks a process to stop |
| `ps -o pid,ppid,cmd -p <PID>` | shows one process: its PID, its parent's PID and its full command |
| `ps -ef --forest` | shows every process as a family tree |

**Goal:** stop the process that's eating the CPU, and make sure **nothing can bring it back**. Then click **Check**.

<details>
<summary>Hint 1: who's eating the CPU?</summary>

Run `top`. The process at the top has the highest `%CPU`. Write down its `PID` and `COMMAND`, then press `q`.
</details>

<details>
<summary>Hint 2: I killed it, but it came back!</summary>

Run `top` again a few seconds after `kill`. Same name, **different PID**? Then it didn't survive. A brand new copy was started. Something is restarting it.
</details>

<details>
<summary>Hint 3: find the parent</summary>

```bash
ps -o pid,ppid,cmd -p <PID of the hog>
```

The `PPID` column is the parent. Run the same command with the parent's PID to see what it is. Curious what it does? `cat` the file in its command.
</details>

<details>
<summary>Hint 4: the right order</summary>

If you kill the hog first, the parent just starts a new one. Stop the one that restarts things **first**, then deal with the hog. Check with `top` that the CPU is calm.
</details>
