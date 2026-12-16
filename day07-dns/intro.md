# Day 7: The Payment Gateway Moved

Day 7 at **StartupX**. Last night **PayKaro**, the payment gateway that handles every checkout, moved to brand new servers. Their email this morning: *"Migration complete. DNS is updated. No action needed on your side."*

Since then, not one customer has been able to pay.

- 🧑‍💻 **Your lead:** *"Our server can't reach PayKaro anymore. PayKaro says it works for everyone else, and they're right: I just opened it on my laptop. So what's different about our server? Get payments back first. Then make sure this server asks the right DNS server, so the next migration doesn't hurt us again."*

Today you'll find out how a Linux server turns a name like `api.paykaro.in` into an IP address: where it looks, in what order, and who it asks.

- **Step 1:** get payments working again.
- **Step 2:** fix this server's DNS, so `dig` works and the server finds PayKaro on its own.

First, tell the server who you are (this is how your flag is made yours):

```bash
echo "your_instagram_handle" > ~/handle.txt
```

Replace `your_instagram_handle` with your real handle. Then click **Start**.

> Your terminal is preparing the server. Give it a few seconds.
