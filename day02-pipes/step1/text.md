# Find the attacker's IP

The web server's log is `/var/log/startupx/access.log`. Each line is one request, like this:

```
203.0.113.7 - - [02/Dec/2026:14:05:09 +0000] "POST /login HTTP/1.1" 401 172 "-" "curl/8.5.0"
```

- `203.0.113.7` is **who** sent it (the IP address)
- `POST /login` means someone **submitted the login form**
- `401` is the **status code**: 401 means "wrong password", 200 means "OK"

The trick for today is the **pipe** `|`. It sends the output of one command into the next one, so small commands team up:

| Command | What it does |
|---|---|
| `head -5 file` | shows the first 5 lines |
| `grep "text" file` | keeps only lines that contain `text` |
| `wc -l` | counts lines |
| `cut -d' ' -f1` | keeps only the 1st word of each line |
| `sort` | sorts lines, so identical ones end up next to each other |
| `uniq -c` | squashes identical neighbours into one, with a count |
| `sort -nr` | sorts by number, biggest first |

**Goal:** find the IP address with the **most failed logins** (`POST /login` with status `401`). Save just the IP to `~/answer.txt`, then click **Check**.

<details>
<summary>Hint 1: look before you count</summary>

`head -5 /var/log/startupx/access.log`

How many lines are there in total? `wc -l /var/log/startupx/access.log`
</details>

<details>
<summary>Hint 2: keep only the failed logins</summary>

`grep` keeps matching lines, and you can chain two of them: one for the request, one for the status code.

```bash
grep "________" /var/log/startupx/access.log | grep "________"
```

Tip: put spaces around the status code (`" 401 "`) so it doesn't match a 401 hiding inside another number. Add `| wc -l` at the end to see how many lines are left.
</details>

<details>
<summary>Hint 3: count them per IP</summary>

Add these to the end of your command from Hint 2, one at a time, and watch what each one changes:

`| cut -d' ' -f1 | sort | uniq -c | sort -nr | head -5`
</details>

<details>
<summary>Hint 4: the busiest IP isn't always the attacker</summary>

If you count **every** request per IP, the winner is someone else. Look at what that IP actually asks for.
</details>
