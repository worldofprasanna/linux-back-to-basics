# Day 9: Keys to the Client's VM

Day 9 at **StartupX**. You learned your shell, so your lead keeps the promise: you get our client **FreshKart**'s production VM, **client-prod**.

- 🧑‍💻 **Your lead:** *"Ravi was the only one with access, and he's gone. FreshKart has one rule: SSH keys, not passwords. Their admin, Meera, sent a one-time password so you can add your key. Do that. Then make `ssh client-prod` work from our ops box, because every runbook we have starts with it."*

Meera's email is on this server: `cat ~/client-access.txt`

- **Step 1:** make your own key, put it on client-prod, and log in with it.
- **Step 2:** set up `~/.ssh/config` so `ssh client-prod` is all you type.

First, tell the server who you are (this is how your flag is made yours):

```bash
echo "your_instagram_handle" > ~/handle.txt
```

Replace `your_instagram_handle` with your real handle. Then click **Start**.

> Your terminal is preparing the server. Give it a few seconds.
