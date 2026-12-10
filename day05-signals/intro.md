# Day 5: The Sale Is Over

Day 5 at **StartupX**. The year-end sale ends tonight, and three people are about to walk up to your desk, one after another. Each of them wants something different from the **offer service**.

- 🧑‍💻 **Your team lead:** *"I've switched the offer service to maintenance mode in its config. Make it pick that up, but don't restart it. It's holding customers' orders."*
- 🧑‍💼 **The manager:** *"Then shut it down, but only after it finishes the orders it already has. Not one paid order lost."*
- 👔 **The CTO:** *"Wait, why is the 2020 Gold Offer still running?! It's giving away 70% off. Stop it immediately."*

All three jobs use `kill`. But `kill` doesn't only kill: it sends a **signal**, and a program can decide how to react to it with `trap`. Today you'll use three different signals, and write a `trap` of your own.

First, tell the server who you are (this is how your flag is made yours):

```bash
echo "your_instagram_handle" > ~/handle.txt
```

Replace `your_instagram_handle` with your real handle. Then click **Start**.

> Your terminal is preparing the server. Give it a few seconds.
