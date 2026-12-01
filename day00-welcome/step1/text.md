# Tell the server who you are

Every flag is made from your **Instagram handle**, so the server needs to know it. You only do this once per lab.

Click the terminal on the right and type this, with **your own handle** instead of `your_instagram_handle` (with or without the `@`):

```bash
echo "your_instagram_handle" > ~/handle.txt
```

What just happened?
- `echo` prints some text.
- `>` sends that text into a file instead of the screen.
- `~/handle.txt` is a file called `handle.txt` in your home folder (`~` means "my home folder").

Check it worked:

```bash
cat ~/handle.txt
```

`cat` shows what's inside a file. You should see your handle.

**Goal:** `~/handle.txt` contains your real Instagram handle. Click **Check** to continue.

<details>
<summary>Typed it wrong?</summary>

Just run the `echo` command again. `>` replaces whatever was in the file.
</details>
