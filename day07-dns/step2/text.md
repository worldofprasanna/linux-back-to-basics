# Fix DNS for good

Payments are back. 🎉 But your lead isn't done:

- 🧑‍💻 **Your lead:** *"A pin in /etc/hosts is how we got into this mess: it never updates itself. Delete the PayKaro line and let DNS find PayKaro, like on every other server. Oh, and `dig` doesn't work on this box at all. We run our own DNS server, **dnsmasq**, right here on this server. Why isn't it being used?"*

When `/etc/hosts` has nothing, Linux asks a **DNS server** (a *resolver*). Which one? The one in **`/etc/resolv.conf`**, on its `nameserver` line. `dig` always asks that server directly and never reads `/etc/hosts`, so `dig` shows you what DNS says.

| Command | What it does |
|---|---|
| `dig <name>` | asks DNS for the name's IP. Look at the `ANSWER SECTION`, and the `SERVER:` line at the bottom |
| `dig +short <name>` | the same, but prints only the IP |
| `dig @<server-ip> <name>` | asks one particular DNS server, ignoring `/etc/resolv.conf` |
| `cat /etc/resolv.conf` | shows which DNS server this server asks |
| `systemctl status <service>` | is a service running? (Day 6) |
| `ls /etc/<service>.d/` | many services keep their settings in a folder like this |

> On RHEL: `dig` comes in the `bind-utils` package (`dnf install bind-utils`). `/etc/hosts` and `/etc/resolv.conf` work the same.

**Goal:** the PayKaro line is gone from `/etc/hosts`, `dig api.paykaro.in` returns PayKaro's new IP, and `curl http://api.paykaro.in/health` still says `"status": "UP"`. Then click **Check**.

<details>
<summary>Hint 1: remove the pin, then see what breaks</summary>

Delete the PayKaro line (and its comment) with `nano /etc/hosts`. Now try:

```bash
curl http://api.paykaro.in/health
dig api.paykaro.in
```

Both fail. `/etc/hosts` is out of the way, so the problem is DNS. Which server did `dig` try to ask?
</details>

<details>
<summary>Hint 2: who is this server asking?</summary>

```bash
cat /etc/resolv.conf
```

Read the comment. Is that "backup" DNS server still alive? (`dig` already told you.)
</details>

<details>
<summary>Hint 3: find StartupX's DNS server</summary>

It's dnsmasq, and it runs on this server:

```bash
systemctl status dnsmasq
ls /etc/dnsmasq.d/
cat /etc/dnsmasq.d/startupx.conf
```

The `listen-address` line is the IP dnsmasq answers on. Test it before you change anything:

```bash
dig @<that-ip> api.paykaro.in
```

Does it give the new IP from PayKaro's email?
</details>

<details>
<summary>Hint 4: point this server at it</summary>

```bash
nano /etc/resolv.conf
```

Change the IP on the `nameserver` line to dnsmasq's address (don't keep the dead one). Save, then run `dig api.paykaro.in` and the `curl` again.
</details>
