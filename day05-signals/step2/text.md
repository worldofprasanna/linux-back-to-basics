# Manager: teach it to shut down cleanly

> 🧑‍💼 *"Good, no new orders. Now shut the offer service down, but only after it finishes the orders it already has. Customers have paid for those."*

Before you send anything, look at the log:

```
SIGTERM handler: none (a TERM signal would stop me immediately, mid-order)
```

`offer-service` doesn't handle SIGTERM. If you `kill` it now, it dies on the spot and the paid orders are lost. You need to **teach it** what to do first.

A program decides how to react to a signal with **`trap`**:

```bash
trap '<commands to run>' <SIGNAL>
```

Two things make this possible:

- `offer-service` loads extra shell code, called **hooks**, from every file in `/etc/startupx/offer-service.d/`. It does this when it starts, and again every time it **reloads**.
- It gives hooks a function called `finish_orders`, which completes every order in progress. It does **not** stop the service.

**Goal:** write a `trap` that, on SIGTERM, runs `finish_orders` and **then exits**. Put it in a new file in `/etc/startupx/offer-service.d/` and get `offer-service` to load it, without restarting. Then click **Check**. Don't send SIGTERM yet!

<details>
<summary>Hint 1: read the instructions on the server</summary>

`cat /etc/startupx/offer-service.d/README`

Curious how the service loads hooks? `cat /opt/startupx/offers/offer-service`
</details>

<details>
<summary>Hint 2: the trap line</summary>

Fill in the blank. It's two commands separated by `;`:

```bash
trap '________; exit 0' TERM
```
</details>

<details>
<summary>Hint 3: writing the file</summary>

Use an editor: `nano /etc/startupx/offer-service.d/shutdown.sh`, type your line, then `Ctrl+O`, `Enter`, `Ctrl+X`.

Or with `echo`. Use double quotes outside, because the trap needs single quotes inside: `echo "trap '...' TERM" > /etc/startupx/offer-service.d/shutdown.sh`
</details>

<details>
<summary>Hint 4: loading it</summary>

The service loads hooks when it starts or **reloads**. You already know which signal makes it reload. Then look for `SIGTERM handler:` in the log.
</details>
