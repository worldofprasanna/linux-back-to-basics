# Day 9: Keys to the Client's VM

Day 9 at **StartupX**. You learned your shell, so your lead keeps the promise: you get our client **FreshKart**'s production VM, **client-prod**.

- 🧑‍💻 **Your lead:** *"Ravi was the only one with access, and he's gone. FreshKart has one rule: no passwords, SSH keys only. Their admin, Meera, opened a web console for you, once, to add your key. Get in. Then make `ssh client-prod` work from our ops box, because every runbook we have starts with it."*

Meera's email is on this server: `cat ~/client-access.txt`

- **Step 1:** make your own key and use it to log in to client-prod. Passwords won't work.
- **Step 2:** set up `~/.ssh/config` so `ssh client-prod` is all you type.

First, tell the server who you are (this is how your flag is made yours):

```bash
echo "your_instagram_handle" > ~/handle.txt
```

Replace `your_instagram_handle` with your real handle. Then click **Start**.

> Your terminal is preparing the server. Give it a few seconds.
