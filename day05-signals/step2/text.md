# Manager: shut it down after the orders

> 🧑‍💼 *"Good, no new orders. Now shut the offer service down, but only after it finishes the orders it already has. Customers have paid for those."*

Look at the log first:

```
SIGTERM handler: none (a TERM signal would stop me immediately, mid-order)
```

`offer-service` doesn't handle SIGTERM yet. If you `kill` it now, it dies on the spot and the paid orders are lost. You'll teach it what to do first, with **`trap`**:

```bash
trap '<commands to run>' <SIGNAL>
```

There's one file to edit: **`/etc/startupx/offer-service.d/shutdown.sh`**. `offer-service` loads it when it starts, and again every time it **reloads**. Inside, you can call `finish_orders`, which completes every order in progress but does **not** stop the service.

**Goal:** do these three things in order, then click **Check**:

1. Add a line to `shutdown.sh`: on **SIGTERM**, run `finish_orders` and then **exit**.
2. Make `offer-service` reload, so it loads your trap. The log will show `SIGTERM handler: trap -- ...`.
3. Send it SIGTERM, and watch it finish every order before it stops.

> Stopped it before the trap was loaded? Start a new session. You'll get a fresh server in a few seconds.

<details>
<summary>Hint 1: the trap line</summary>

Fill in the blank. It's two commands separated by `;`:

```bash
trap '________; exit 0' TERM
```
</details>

<details>
<summary>Hint 2: adding it to the file</summary>

With an editor: `nano /etc/startupx/offer-service.d/shutdown.sh`, add your line at the bottom, then `Ctrl+O`, `Enter`, `Ctrl+X`.

Or with `echo`. `>>` adds to the end of the file. Use double quotes outside, because the trap needs single quotes inside:

`echo "trap '...' TERM" >> /etc/startupx/offer-service.d/shutdown.sh`
</details>

<details>
<summary>Hint 3: loading it</summary>

You already know which signal makes `offer-service` reload. Then check the log for the `SIGTERM handler:` line before you send anything else.
</details>

<details>
<summary>Hint 4: the last signal</summary>

`kill <PID>` with no signal name sends SIGTERM, the signal your trap listens for. Watch `tail -f /var/log/startupx/offer-service.log`.
</details>
