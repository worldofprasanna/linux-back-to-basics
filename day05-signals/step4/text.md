# CTO: stop the 2020 gold offer, now

> 👔 *"Why is the 2020 Gold Offer still running?! It's been applying a 70% coupon to every cart. Every second costs us money. Stop it immediately."*

`gold-offer-2020` was launched in 2020 and nobody switched it off. Its log is `/var/log/startupx/gold-offer-2020.log`.

**Goal:** stop `gold-offer-2020` **immediately**. Then click **Check**.

<details>
<summary>Hint 1: try asking nicely first</summary>

Send it a polite `kill <PID>` and read its log. What does it say it'll do?
</details>

<details>
<summary>Hint 2: when nice doesn't work</summary>

Its old code has its own `trap` for SIGTERM (`cat /opt/startupx/offers/gold-offer-2020`). But one signal can't be trapped or ignored by any program.
</details>
