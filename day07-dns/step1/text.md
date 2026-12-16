# Reconnect the payment gateway

See it fail first:

```bash
curl http://api.paykaro.in/health
```

Computers don't connect to names, they connect to **IP addresses**. Before `curl` can talk to `api.paykaro.in`, Linux has to find the name's IP, and it looks in two places, in this order:

1. **`/etc/hosts`**: a small file on this server that pins names to IPs by hand. If the name is in there, Linux uses that IP and **stops looking**.
2. **DNS**: the internet's phone book. Only asked if `/etc/hosts` has nothing.

| Command | What it does |
|---|---|
| `curl -v <url>` | like `curl`, but shows every step, including the IP it's `Trying` |
| `cat /etc/hosts` | shows the names pinned on this server |
| `cat ~/paykaro-email.txt` | PayKaro's email from this morning |
| `nano <file>` | edits a file. Save with `Ctrl+O`, `Enter`, exit with `Ctrl+X` |

**Goal:** make `curl http://api.paykaro.in/health` reach PayKaro's **new** gateway and say `"status": "UP"`. Then click **Check**.

<details>
<summary>Hint 1: which IP is curl going to?</summary>

```bash
curl -v http://api.paykaro.in/health
```

Find the line that starts with `* Trying`. That's the IP this server thinks PayKaro lives at. Write it down.
</details>

<details>
<summary>Hint 2: check /etc/hosts</summary>

Linux looks in `/etc/hosts` before it asks DNS. Is PayKaro in there?

```bash
cat /etc/hosts
```

Read the comment above the PayKaro line. Is it the same IP curl was trying?
</details>

<details>
<summary>Hint 3: where is PayKaro now?</summary>

PayKaro told us in their email:

```bash
cat ~/paykaro-email.txt
```

Compare the **new** IP there with the one in `/etc/hosts`. (Thinking of asking DNS with `dig`? Try it. It's broken on this server too. That's step 2.)
</details>

<details>
<summary>Hint 4: update /etc/hosts properly</summary>

Open the file and **change the old IP on the PayKaro line** to the new one from the email:

```bash
nano /etc/hosts
```

Don't add a second PayKaro line below the old one: this server would keep both, and try the dead one too. Save, then run the `curl` from the top again.
</details>
