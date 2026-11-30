# Find the live key

The configs live in `/opt/startupx/conf.d/`, spread over many folders.

Be careful: not every `API_KEY` is the real one. Some are fakes, and only **one** is a live key that was **changed recently**.

**Goal:** save the live key (the whole value, starting with `sk-live-`) to `~/answer.txt`, then click **Check**.

<details>
<summary>Hint 1: narrow the files down</summary>

You don't need to open 500 files. `find` can filter by how recently a file was changed. Look at `-mtime` and `-name`.
</details>

<details>
<summary>Hint 2: search inside files</summary>

`grep` searches inside files. `grep -r` searches a whole folder. You can also pass it the list of files that `find` gave you.
</details>

<details>
<summary>Hint 3: save your answer</summary>

`echo "the-key" > ~/answer.txt`
</details>
