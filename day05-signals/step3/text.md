# Manager: now shut it down

Your trap is loaded. When `offer-service` gets SIGTERM, it will now finish its orders first and then exit.

**Goal:** send `offer-service` the "please stop" signal, and watch your trap do its job. Then click **Check**.

<details>
<summary>Hint 1: which signal?</summary>

The one your trap listens for. `kill <PID>` with no signal name sends it.
</details>

<details>
<summary>Hint 2: watch it</summary>

`tail -f /var/log/startupx/offer-service.log`. You should see every order completed before it exits.
</details>
