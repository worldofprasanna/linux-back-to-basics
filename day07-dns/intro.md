# Day 7: The Payment Gateway Moved

Day 7 at **StartupX**. Last night **PayKaro**, the payment gateway that handles every checkout, moved to brand new servers. Their email this morning: *"Migration complete. DNS is updated. No action needed on your side."*

Since then, not one customer has been able to pay.

- 🧑‍💻 **Your lead:** *"Our server can't reach PayKaro anymore. PayKaro says it works for everyone else, and they're right: I just opened it on my laptop. So what's different about our server?"*

Today you'll find out how a Linux server turns a name like `api.paykaro.in` into an IP address, and why it can get a different answer from the rest of the world.

First, tell the server who you are (this is how your flag is made yours):

```bash
echo "your_instagram_handle" > ~/handle.txt
```

Replace `your_instagram_handle` with your real handle. Then click **Start**.

> Your terminal is preparing the server. Give it a few seconds.
