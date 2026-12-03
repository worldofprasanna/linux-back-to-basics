# Roll back to the last good release

Apps that aren't part of Linux itself usually live in `/opt`. Ours is in `/opt/startupx/`:

- `releases/` has one folder per deploy, named by date and time.
- `current` is a **symlink**, a shortcut that points to one of those folders. Whatever `current` points to is what customers see.

So a rollback doesn't copy anything. You just point `current` at a different folder.

Logs live in `/var/log`. Our deploy log, `/var/log/startupx/deploy.log`, says which releases passed their **health check**.

**Goal:** make `/opt/startupx/current` point to the **newest release that passed its health check**. Don't copy or delete any releases. Then click **Check**.

<details>
<summary>Hint 1: where does current point right now?</summary>

`ls -l /opt/startupx` shows the link with an arrow: `current -> ...`

Want to see what customers see? `cat /opt/startupx/current/index.html`
</details>

<details>
<summary>Hint 2: which release is good?</summary>

`cat` the deploy log and read it from the bottom up. Careful: there may be **more than one** failed deploy.
</details>

<details>
<summary>Hint 3: how do I move the link?</summary>

```bash
ln -sfn /opt/startupx/releases/________ /opt/startupx/current
```

Fill in the blank with the right folder name.
- `-s` makes a symlink
- `-f` replaces the old link
- `-n` treats the old link as a link, not as the folder it points to (without it, `ln` puts the new link *inside* the old release)
</details>

<details>
<summary>Hint 4: did it work?</summary>

Run `ls -l /opt/startupx` again and check where the arrow points. Then `cat /opt/startupx/current/index.html`.
</details>
