#!/bin/bash
# Day 3 — hides one live API key among 500 config files. 19 other files hold old keys
# that look identical (sk-live-...) but were revoked a month ago, so grep alone isn't
# enough: the leaked one is in the only file changed today (find -mtime).
# Runs as root at session start. Idempotent.
set -u

B2B=/root/.b2b
CONF=/opt/startupx/conf.d
rm -f /tmp/.b2b-ready

# Killercoda uploads the assets before/while this runs; wait for them.
for _ in $(seq 60); do
  [ -f "$B2B/getflag.sh" ] && [ -f "$B2B/check.sh" ] && break
  sleep 1
done

mkdir -p "$B2B" && chmod 700 "$B2B"
install -m 755 "$B2B/getflag.sh" /usr/local/bin/getflag
chmod 755 "$B2B/check.sh"
echo 3 > "$B2B/day"
rm -f /root/answer.txt

rand() { LC_ALL=C tr -dc 'a-z0-9' < /dev/urandom | head -c "$1"; }

# 10 services x 5 environments x 10 files = 500 .conf files
rm -rf "$CONF"
services=(auth billing cache cron gateway mailer notifier reports search uploads)
envs=(dev prod qa sandbox staging)
names=(app cors database features limits logging metrics queue retry tls)
for s in "${services[@]}"; do
  for e in "${envs[@]}"; do
    mkdir -p "$CONF/$s/$e"
    for n in "${names[@]}"; do
      cat > "$CONF/$s/$e/$n.conf" <<CONF_EOF
# StartupX $s ($e) - $n settings
port=$((1024 + RANDOM % 60000))
log_level=info
timeout=$((5 + RANDOM % 55))s
CONF_EOF
    done
  done
done

# 20 random files get an API_KEY line: the first is today's leak, 19 are revoked old keys.
mapfile -t picks < <(find "$CONF" -name '*.conf' | shuf -n 20)
key="sk-live-$(rand 32)"
printf '# TODO: remove before commit!\nAPI_KEY=%s\n' "$key" >> "${picks[0]}"
: > "$B2B/decoys"
for f in "${picks[@]:1}"; do
  old="sk-live-$(rand 32)"
  printf '# revoked last month, safe to ignore\nAPI_KEY=%s\n' "$old" >> "$f"
  echo "$old" >> "$B2B/decoys"
done

# Everything is 30 days old, except the file with the leaked key (modified just now).
find "$CONF" -type f -exec touch -d '30 days ago' {} +
touch "${picks[0]}"

printf '%s\n' "$key" > "$B2B/expected"
chmod 600 "$B2B/expected" "$B2B/decoys"

touch /tmp/.b2b-ready
