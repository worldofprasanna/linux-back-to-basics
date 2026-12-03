# Find the leaked key

The configs live in `/opt/startupx/conf.d/`, spread over 50 folders (`service/environment/`).

Be careful: the intern isn't the first person to do this. A few **old keys** that were revoked last month are still lying around, and they look exactly the same (`sk-live-...`). Only **one** key was leaked **today**, and that's the one we need.

Two tools for today:

| Command | What it does |
|---|---|
| `find <folder> -name "*.conf"` | lists files by **name**, in all subfolders |
| `find <folder> -mtime -1` | lists files **modified in the last day** |
| `grep "text" <file>` | shows lines in a file that contain `text` |
| `grep -r "text" <folder>` | searches **every file** in a folder |

**Goal:** save the leaked key (the whole value, starting with `sk-live-`) to `~/answer.txt`, then click **Check**.

<details>
<summary>Hint 1: how many keys are there?</summary>

`grep -r "API_KEY" /opt/startupx/conf.d`

That's more than one. So which one is new?
</details>

<details>
<summary>Hint 2: what changed today?</summary>

`find` can filter by time. `-mtime -1` means "modified less than 1 day ago". You can use `-name` and `-mtime` together in one `find` command.
</details>

<details>
<summary>Hint 3: look inside that file</summary>

`cat` the file that `find` gave you, or `grep` it for `API_KEY`.
</details>

<details>
<summary>Hint 4: save your answer</summary>

`echo "sk-live-..." > ~/answer.txt` (with the real key)
</details>
