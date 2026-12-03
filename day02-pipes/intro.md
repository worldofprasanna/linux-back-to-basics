# Day 2: Who's Attacking Our Login?

Day 2 at **StartupX**. The site is back up, but now the security team is worried: *"Customers are getting locked out. We think someone spent all of yesterday trying passwords on our login page. The web server logs everything. Find out who it is so we can block them."*

The log has about **5,000 lines**. Reading it line by line would take all day, so today you'll make Linux do the counting.

First, tell the server who you are (this is how your flag is made yours):

```bash
echo "your_instagram_handle" > ~/handle.txt
```

Replace `your_instagram_handle` with your real handle. Then click **Start**.

> Your terminal is preparing the server. Give it a few seconds.
