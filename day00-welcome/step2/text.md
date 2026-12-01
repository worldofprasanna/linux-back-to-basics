# Read the welcome note

This is what every lab looks like: something is hidden on the server, and you find it with a few commands. Today it's easy.

Your lead left you a note in your home folder. First, list the files there:

```bash
ls
```

`ls` lists the files in the folder you're in. You should see `welcome.txt`. Now read it:

```bash
cat welcome.txt
```

The note has a **secret word** in it. It's different for every learner, so you can't copy a friend's.

**Goal:** save the secret word to `~/answer.txt`, then click **Check**.

<details>
<summary>Hint: how do I save it?</summary>

Same trick as step 1, but into a different file:

`echo "the-secret-word" > ~/answer.txt`

Put the real word from the note in place of `the-secret-word`.
</details>

<details>
<summary>Check says it's wrong?</summary>

Run `cat ~/answer.txt` and compare it with the word in `welcome.txt`. It must match exactly, including the dash and the number.
</details>
