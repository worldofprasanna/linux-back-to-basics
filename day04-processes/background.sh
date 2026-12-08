#!/bin/bash
# Day 4 — starts a CPU hog under a supervisor loop that restarts it 2 seconds after it
# dies. Killing the hog alone doesn't help: the learner must find its parent (PPID),
# kill the parent first, then kill the orphaned hog.
# Runs as root at session start. Idempotent.
set -u

B2B=/root/.b2b
LIB=/usr/local/lib/startupx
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

# Stop anything left from an earlier run of this script.
pkill -f "^/bin/bash $LIB/" 2>/dev/null
sleep 1
rm -rf "$LIB"
mkdir -p "$LIB"

# Innocent-looking names, different every session.
parents=(metrics-agent log-shipper cache-warmer health-daemon sync-helper queue-watcher)
children=(img-resize report-gen index-worker thumb-gen pdf-render video-enc)
parent=${parents[RANDOM % ${#parents[@]}]}
child=${children[RANDOM % ${#children[@]}]}

# The CPU hog: an endless loop that keeps one CPU core at 100%.
cat > "$LIB/$child" <<'EOF'
#!/bin/bash
# StartupX background worker (it was supposed to resize one image and stop...)
while :; do :; done
EOF

# The supervisor: starts the worker, waits for it to exit, and starts it again.
cat > "$LIB/$parent" <<EOF
#!/bin/bash
# StartupX supervisor: keeps $child running. If it dies, start it again.
while true; do
  $LIB/$child &
  wait \$!
  sleep 2
done
EOF
chmod 755 "$LIB/$parent" "$LIB/$child"

# Start the supervisor fully detached from this script so it outlives it.
# Under systemd, use a transient service with KillMode=process so that killing the
# supervisor leaves the hog running (as an orphan) instead of systemd cleaning it up.
if [ -d /run/systemd/system ] && command -v systemd-run >/dev/null 2>&1; then
  systemctl stop "$parent" 2>/dev/null
  systemctl reset-failed "$parent" 2>/dev/null
  systemd-run --quiet --unit="$parent" -p KillMode=process "$LIB/$parent"
else
  setsid -f "$LIB/$parent" >/dev/null 2>&1 < /dev/null
fi

# Wait until the hog is actually running.
for _ in $(seq 20); do
  pgrep -f "^/bin/bash $LIB/$child\$" >/dev/null && break
  sleep 0.5
done

printf 'parent=%s\nchild=%s\n' "$parent" "$child" > "$B2B/expected"
chmod 600 "$B2B/expected"

touch /tmp/.b2b-ready
