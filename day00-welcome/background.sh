#!/bin/bash
# Day 0 — practice run. Leaves a welcome note with a random secret word in /root.
# Runs as root at session start. Idempotent.
set -u

B2B=/root/.b2b
rm -f /tmp/.b2b-ready

# Killercoda uploads the assets before/while this runs; wait for them.
for _ in $(seq 60); do
  [ -f "$B2B/getflag.sh" ] && [ -f "$B2B/check.sh" ] && break
  sleep 1
done

mkdir -p "$B2B" && chmod 700 "$B2B"
install -m 755 "$B2B/getflag.sh" /usr/local/bin/getflag
chmod 755 "$B2B/check.sh"
echo 0 > "$B2B/day"
rm -f /root/answer.txt

words=(penguin kernel terminal shell daemon socket packet cluster server deploy)
word="${words[RANDOM % ${#words[@]}]}-$((1000 + RANDOM % 9000))"

cat > /root/welcome.txt <<NOTE
Hi, and welcome to StartupX! 🎉

I'm your team lead. Glad to have you on board.
Starting tomorrow, our servers will need your help every day.

To prove you can read files on a server, here's a secret word:

    $word

Save it to ~/answer.txt and click Check.

See you on Day 1!
NOTE

printf '%s\n' "$word" > "$B2B/expected"
chmod 600 "$B2B/expected"

touch /tmp/.b2b-ready
