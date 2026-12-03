#!/bin/bash
# Day 2 — writes ~5,000 lines of web access log for yesterday. One IP is brute-forcing
# POST /login (hundreds of 401s). Decoys: our uptime monitor sends the most requests
# overall (all 200s), and a smaller attacker has a few dozen 401s.
# Runs as root at session start. Idempotent.
set -u

B2B=/root/.b2b
LOG=/var/log/startupx
rm -f /tmp/.b2b-ready

# Killercoda uploads the assets before/while this runs; wait for them.
for _ in $(seq 60); do
  [ -f "$B2B/getflag.sh" ] && [ -f "$B2B/check.sh" ] && break
  sleep 1
done

mkdir -p "$B2B" && chmod 700 "$B2B"
install -m 755 "$B2B/getflag.sh" /usr/local/bin/getflag
chmod 755 "$B2B/check.sh"
echo 2 > "$B2B/day"
rm -f /root/answer.txt

mkdir -p "$LOG"
rm -f "$LOG/access.log"
tmp=$(mktemp)

# newip sets IP to a random public-looking address not used before.
declare -A used=()
newip() {
  while :; do
    IP="$((11 + RANDOM % 212)).$((RANDOM % 256)).$((RANDOM % 256)).$((1 + RANDOM % 254))"
    [ "${IP%%.*}" != 127 ] && [ -z "${used[$IP]:-}" ] && break
  done
  used[$IP]=1
}

newip; attacker=$IP
newip; monitor=$IP
newip; small=$IP
visitors=()
for _ in $(seq 150); do newip; visitors+=("$IP"); done

browsers=("Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/131.0" "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_6) Safari/605.1" "Mozilla/5.0 (iPhone; CPU iPhone OS 18_1) Mobile/15E148" "Mozilla/5.0 (Linux; Android 14) Chrome/131.0 Mobile")
pages=(/ / / /pricing /features /blog /about /api/products /api/products /static/app.js /static/style.css /favicon.ico)

{
# Normal visitors: mostly page views, some logins (a few mistyped passwords).
for _ in $(seq 3400); do
  ip=${visitors[RANDOM % ${#visitors[@]}]}
  ua=${browsers[RANDOM % ${#browsers[@]}]}
  r=$((RANDOM % 100))
  if [ "$r" -lt 8 ]; then
    printf '%s|GET /login|200|%d|%s\n' "$ip" $((3000 + RANDOM % 500)) "$ua"
  elif [ "$r" -lt 14 ]; then
    if [ $((RANDOM % 10)) = 0 ]; then
      printf '%s|POST /login|401|%d|%s\n' "$ip" $((150 + RANDOM % 50)) "$ua"
    else
      printf '%s|POST /login|302|0|%s\n' "$ip" "$ua"
    fi
  elif [ "$r" -lt 16 ]; then
    printf '%s|GET /wp-admin|404|%d|%s\n' "$ip" $((150 + RANDOM % 50)) "$ua"
  else
    printf '%s|GET %s|200|%d|%s\n' "$ip" "${pages[RANDOM % ${#pages[@]}]}" $((500 + RANDOM % 20000)) "$ua"
  fi
done

# Decoy 1: our uptime monitor. The busiest IP of the day, but every request is a healthy 200.
for _ in $(seq $((900 + RANDOM % 200))); do
  printf '%s|GET /health|200|2|StartupX-Uptime-Monitor/1.0\n' "$monitor"
done

# Decoy 2: a small attacker with a few dozen failed logins.
for _ in $(seq $((40 + RANDOM % 30))); do
  printf '%s|POST /login|401|%d|curl/8.5.0\n' "$small" $((150 + RANDOM % 50))
done

# The real attacker: hundreds of failed logins.
for _ in $(seq $((380 + RANDOM % 120))); do
  printf '%s|POST /login|401|%d|python-requests/2.31.0\n' "$attacker" $((150 + RANDOM % 50))
done
} > "$tmp"

# Shuffle, then stamp the lines in time order across yesterday (nginx "combined" format).
total=$(wc -l < "$tmp")
shuf "$tmp" | awk -F'|' -v day="$(LC_ALL=C date -d yesterday +%d/%b/%Y)" -v n="$total" '{
  t = int((NR - 1) * 86400 / n)
  printf "%s - - [%s:%02d:%02d:%02d +0000] \"%s HTTP/1.1\" %s %s \"-\" \"%s\"\n",
    $1, day, int(t / 3600), int((t % 3600) / 60), t % 60, $2, $3, $4, $5
}' > "$LOG/access.log"
rm -f "$tmp"

printf '%s\n' "$attacker" > "$B2B/expected"
printf 'monitor=%s\nsmall=%s\n' "$monitor" "$small" > "$B2B/decoys"
chmod 600 "$B2B/expected" "$B2B/decoys"

touch /tmp/.b2b-ready
