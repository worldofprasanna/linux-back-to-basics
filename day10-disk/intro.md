# Day 10: Production Is Down

The finale. Your phone won't stop buzzing: customers can't order anything from **StartupX**. The app is down, and it refuses to start.

- 🧑‍💻 **Your lead:** *"The app writes every order to a log. Nobody ever cleaned up the old ones, and this morning the disk hit 100%. Get us back online. Then make sure this can never happen again. You've got this: the last nine challenges were training for today."*

- **Step 1:** find what filled the disk, free it, and start the app.
- **Step 2:** set up **log rotation**, so old logs get compressed and deleted on their own.
- **Step 3:** make it run every day at 10 AM.

First, tell the server who you are (this is how your flag is made yours):

```bash
echo "your_instagram_handle" > ~/handle.txt
```

Replace `your_instagram_handle` with your real handle. Then click **Start**.

> Your terminal is preparing the server. Give it a few seconds.
