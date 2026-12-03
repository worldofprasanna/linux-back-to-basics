#!/bin/bash
# Day 1 — StartupX keeps every deploy in /opt/startupx/releases/ and a symlink,
# /opt/startupx/current, points at the live one. Last night's deploy (and sometimes
# a 2 AM hotfix too) failed its health check but went live anyway. The learner must
# point `current` back at the newest release that passed, using the deploy log.
# Runs as root at session start. Idempotent.
set -u

B2B=/root/.b2b
APP=/opt/startupx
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
echo 1 > "$B2B/day"
rm -f /root/answer.txt

rm -rf "$APP" "$LOG"
mkdir -p "$APP/releases" "$LOG"

# Four nightly deploys (4 to 1 days ago) at a random evening time. Half the time a
# hotfix also went out at 23:xx last night, so "just pick the previous one" is wrong.
stamps=()
for ago in 4 3 2 1; do
  stamps+=("$(date -d "$ago days ago" +%Y-%m-%d) $((17 + RANDOM % 4)):$(printf '%02d' $((RANDOM % 60)))")
done
if [ $((RANDOM % 2)) = 0 ]; then
  stamps+=("$(date -d '1 day ago' +%Y-%m-%d) 23:$(printf '%02d' $((10 + RANDOM % 50)))")
fi
n=${#stamps[@]}
good_last=2 # index of the last good release (2 days ago); everything after it is broken
minor=$((3 + RANDOM % 6))
errors=("HTTP 500: database password missing" "HTTP 502: app crashed on start" "HTTP 500: config file not found")

: > "$B2B/broken"
for i in $(seq 0 $((n - 1))); do
  name=$(printf '%s' "${stamps[$i]}" | tr -d ':' | tr ' ' '_')
  dir="$APP/releases/$name"
  mkdir -p "$dir"
  version="v1.$minor.$i"
  [ "$i" -eq 4 ] && version="v1.$minor.3-hotfix"
  printf '%s\n' "$version" > "$dir/VERSION"
  if [ "$i" -le "$good_last" ]; then
    printf '<h1>Welcome to StartupX</h1>\n<p>Everything is running. (%s)</p>\n' "$version" > "$dir/index.html"
    result="healthcheck=PASSED"
    good=$name
  else
    printf '<h1>500 Internal Server Error</h1>\n<p>StartupX is down. (%s)</p>\n' "$version" > "$dir/index.html"
    result="healthcheck=FAILED (${errors[RANDOM % ${#errors[@]}]})"
    echo "$name" >> "$B2B/broken"
  fi
  kind=deploy
  [ "$i" -eq 4 ] && kind=hotfix
  printf '%s:%02d %s release=%s version=%s %s\n' \
    "${stamps[$i]}" $((RANDOM % 60)) "$kind" "$name" "$version" "$result" >> "$LOG/deploy.log"
  # A little noise between deploys so the log isn't just four lines.
  printf '%s 02:00:%02d backup  nightly database backup finished OK\n' \
    "$(date -d "$((4 - i)) days ago" +%Y-%m-%d)" $((RANDOM % 60)) >> "$LOG/deploy.log"
done
sort -o "$LOG/deploy.log" "$LOG/deploy.log"
touch -d "${stamps[n - 1]}" "$LOG/deploy.log"

# The newest (broken) release is live.
ln -sfn "$APP/releases/$name" "$APP/current"

printf '%s\n' "$good" > "$B2B/expected"
chmod 600 "$B2B/expected" "$B2B/broken"

touch /tmp/.b2b-ready
