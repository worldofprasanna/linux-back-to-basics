# Day 6: The API Died at 2 AM

Day 6 at **StartupX**. At 2:14 AM the backend API went down, and the mobile app showed *"Something went wrong"* to every customer until morning.

It turns out a developer had been running the API **by hand** in their terminal. When their SSH session dropped, the API died with it, and nothing was watching it, so nothing brought it back.

Your lead: *"No more APIs living in someone's terminal. Make **systemd** run it: it starts at boot, and it comes back on its own if it ever dies."*

First, tell the server who you are (this is how your flag is made yours):

```bash
echo "your_instagram_handle" > ~/handle.txt
```

Replace `your_instagram_handle` with your real handle. Then click **Start**.

> Your terminal is preparing the server. Give it a few seconds.
