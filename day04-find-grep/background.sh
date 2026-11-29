#!/bin/bash
# Day 4 — hides one live API key among 500 config files, with 19 look-alike decoys.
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
echo 4 > "$B2B/day"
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

# 20 random files get an API_KEY line: the first is the real one, 19 are decoys.
mapfile -t picks < <(find "$CONF" -name '*.conf' | shuf -n 20)
key="sk-live-$(rand 32)"
printf '# TODO: remove before commit!\nAPI_KEY=%s\n' "$key" >> "${picks[0]}"
for f in "${picks[@]:1}"; do
  printf 'API_KEY=sk-fake-%s\n' "$(rand 24)" >> "$f"
done

# Everything is 30 days old, except the file with the real key (modified just now).
find "$CONF" -type f -exec touch -d '30 days ago' {} +
touch "${picks[0]}"

printf '%s\n' "$key" > "$B2B/expected"
chmod 600 "$B2B/expected"

touch /tmp/.b2b-ready
