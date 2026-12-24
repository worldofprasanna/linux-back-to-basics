#!/bin/bash
# Day 10 (finale) — production is down: startupx-app can't write its log, because old logs
# filled the disk.
#   1. The learner finds what fills the log disk (df, du, find), deletes the old logs and
#      starts the app again. finance's reports/ on the same disk must survive.     -> step 1
#   2. They finish /etc/logrotate.d/startupx: "rotate 10", and a postrotate block that sends
#      the app a HUP. The app opens app.log once and keeps it open, so without the HUP it
#      keeps writing to the renamed app.log.1 while app.log stays empty.           -> step 2
#   3. They move Ubuntu's own logrotate.timer from midnight to 10 AM (systemctl edit). -> step 3
#
# The logs live on their own 2 GB disk (a sparse image, loop-mounted on /var/log/startupx),
# so a full disk never locks up the VM itself. The big files are fallocate'd: no real I/O.
# Randomised per session: the folder, name and size of the huge log, the old logs' sizes.
# Runs as root at session start. Idempotent.
set -u

B2B=/root/.b2b
LOGS=/var/log/startupx
IMG=$B2B/logs.img
UNIT=startupx-app
APP=/opt/startupx/app
BACKUP=/var/backups/startupx
rm -f /tmp/.b2b-ready

# Killercoda uploads the assets before/while this runs; wait for them.
for _ in $(seq 60); do
  [ -f "$B2B/getflag.sh" ] && [ -f "$B2B/check.sh" ] && break
  sleep 1
done

mkdir -p "$B2B" && chmod 700 "$B2B"
install -m 755 "$B2B/getflag.sh" /usr/local/bin/getflag
chmod 755 "$B2B/check.sh"
echo 10 > "$B2B/day"

# Undo an earlier run of this script (or an earlier attempt).
systemctl disable --now "$UNIT" >/dev/null 2>&1
systemctl reset-failed "$UNIT" 2>/dev/null
mountpoint -q "$LOGS" && { umount "$LOGS" 2>/dev/null || umount -l "$LOGS"; }
rm -rf "$LOGS" "$IMG" "$APP" "$BACKUP" /run/startupx-app.events /etc/logrotate.d/startupx \
  /etc/systemd/system/logrotate.timer /etc/systemd/system/logrotate.timer.d
[ -f /var/lib/logrotate/status ] && sed -i '\#/var/log/startupx/#d' /var/lib/logrotate/status
mkdir -p "$LOGS" "$APP" "$BACKUP"

# logrotate ships with Ubuntu; install it if this image hasn't got it.
if ! command -v logrotate >/dev/null 2>&1; then
  { timeout 120 apt-get update -qq
    DEBIAN_FRONTEND=noninteractive timeout 120 apt-get install -y -qq logrotate; } >/dev/null 2>&1
fi
systemctl daemon-reload
systemctl enable --now logrotate.timer >/dev/null 2>&1

# --- The log disk ---
# -m 0: nothing reserved for root, so "full" really is full. -I 256: files have a birth time.
truncate -s 2G "$IMG"
if ! { mkfs.ext4 -q -F -m 0 -I 256 "$IMG" && mount -o loop "$IMG" "$LOGS"; } 2>/dev/null; then
  echo "day10: WARNING: no loop device, using a small tmpfs for the log disk" >&2
  rm -f "$IMG"
  mount -t tmpfs -o size=200M,mode=755 tmpfs "$LOGS"
fi
rmdir "$LOGS/lost+found" 2>/dev/null
chmod 755 "$LOGS"
size_mb=$(df -BM --output=size "$LOGS" | tail -n1 | tr -dc '0-9')

# log_lines <date> <count> [seconds]: believable app log lines, from midnight to [seconds] (default: all day).
log_lines() {
  awk -v d="$1" -v n="$2" -v end="${3:-86399}" -v seed="$RANDOM" 'BEGIN {
    srand(seed)
    for (i = 0; i < n; i++) {
      t = int(i * end / n)
      printf "%s %02d:%02d:%02d INFO order SX-%05d accepted Rs.%d\n",
        d, t / 3600, (t % 3600) / 60, t % 60, rand() * 99999, (int(rand() * 40) + 10) * 100 - 1
    }
  }'
}
# big_log <file> <MB> <date>: real lines at both ends, preallocated space in between.
big_log() {
  mkdir -p "$(dirname "$1")"
  log_lines "$3" 200 > "$1"
  fallocate -l "$2M" "$1"
  log_lines "$3" 200 >> "$1"
  touch -d "$3 23:59:59" "$1"
}

# finance's files share the disk. They are not logs. There is a backup in case they get deleted.
mkdir -p "$LOGS/reports"
{
  echo 'date,order_id,amount_inr,status'
  awk -v seed="$RANDOM" 'BEGIN {
    srand(seed)
    for (i = 0; i < 4000; i++)
      printf "2026-%02d-%02d,SX-%05d,%d,PAID\n",
        rand() * 12 + 1, rand() * 28 + 1, rand() * 99999, (int(rand() * 40) + 10) * 100 - 1
  }'
} > "$LOGS/reports/payments-2026.csv"
cp "$LOGS/reports/payments-2026.csv" "$BACKUP/payments-2026.csv"

# The live log, cut off mid-line at the moment the disk filled up. Its size is a multiple of
# the 4 KB block size, so the app can't squeeze even one more line into the last block.
log_lines "$(date +%F)" 30000 "$(($(date +%s) - $(date -d 'today 0:00' +%s)))" > "$LOGS/app.log"
bytes=$(stat -c %s "$LOGS/app.log")
truncate -s "$((bytes / 4096 * 4096))" "$LOGS/app.log"

# The huge one: a debug log someone switched on weeks ago, deep in a random folder.
pick() { local a=("$@"); echo "${a[RANDOM % ${#a[@]}]}"; }
svc=$(pick checkout payments search inventory notifications)
team=$(pick backend platform mobile growth)
debug_day=$(date -d "$((20 + RANDOM % 20)) days ago" +%F)
huge="$LOGS/old/$team/$svc/debug-$debug_day.log"
big_log "$huge" $((size_mb * (72 + RANDOM % 8) / 100)) "$debug_day"

# Old daily copies of the app log, made by hand and never deleted.
for ago in 6 5 4 3 2; do
  day=$(date -d "$ago days ago" +%F)
  big_log "$LOGS/app.log-$day" $((size_mb * (2 + RANDOM % 2) / 100)) "$day"
done
# Yesterday's copy takes whatever is left, down to the last block.
yesterday=$(date -d yesterday +%F)
last="$LOGS/app.log-$yesterday"
log_lines "$yesterday" 200 > "$last"
for chunk in 64M 8M 1M 64K 4K; do
  while fallocate -o "$(stat -c %s "$last")" -l "$chunk" "$last" 2>/dev/null; do :; done
done
dd if=/dev/zero bs=4K status=none >> "$last" 2>/dev/null
touch -d "$yesterday 23:59:59" "$last"
sync -f "$LOGS"

# --- The app ---
cat > "$APP/startupx-app" <<'EOF'
#!/bin/bash
# StartupX app: takes orders and writes every one of them to its log.
# It opens app.log ONCE, when it starts, and keeps it open.
#   SIGHUP -> close the log and open /var/log/startupx/app.log again. No restart, no lost orders.
LOG=/var/log/startupx/app.log
EVENTS=/run/startupx-app.events

open_log() {
  exec 3>> "$LOG" || { echo "FATAL: can't open $LOG"; exit 1; }
}
log() {
  local err
  if ! err=$(printf '%s %s\n' "$(date '+%F %T')" "$*" 2>&1 >&3); then
    echo "FATAL: can't write to $LOG: ${err##*: }. Stopping: an order we can't log is an order we lose."
    exit 1
  fi
}

hup=0
trap 'hup=1' HUP
open_log
log "INFO app started (pid $$)"
echo "startupx-app is up. Orders are logged to $LOG"
while true; do
  sleep 1 & wait $!
  if [ "$hup" = 1 ]; then
    hup=0
    open_log
    echo "hup $(date +%s)" >> "$EVENTS"
    log "INFO SIGHUP received: opened app.log again"
    echo "SIGHUP received: opened $LOG again"
  fi
  log "INFO order SX-$(printf '%05d' "$RANDOM") accepted Rs.$(((RANDOM % 40 + 10) * 100 - 1))"
done
EOF
chmod 755 "$APP/startupx-app"

cat > "/etc/systemd/system/$UNIT.service" <<EOF
[Unit]
Description=StartupX app (takes customer orders)

[Service]
ExecStart=$APP/startupx-app
SyslogIdentifier=$UNIT

[Install]
WantedBy=multi-user.target
EOF

# --- The unfinished logrotate config ---
cat > /etc/logrotate.d/startupx <<'EOF'
# Log rotation for the StartupX app. Started by Ravi, never finished.
/var/log/startupx/app.log {
    daily
    compress
    delaycompress
    create
    missingok

    # TODO 1: keep 10 old logs

    # TODO 2: after each rotation, send startupx-app a HUP signal

}
EOF
chmod 644 /etc/logrotate.d/startupx

printf 'huge=%s\n' "$huge" > "$B2B/expected"
chmod 600 "$B2B/expected"

# The app tries to start on the full disk, and dies: "No space left on device".
systemctl daemon-reload
systemctl enable "$UNIT" >/dev/null 2>&1
systemctl start "$UNIT" 2>/dev/null
for _ in $(seq 20); do
  [ "$(systemctl is-active "$UNIT")" = failed ] && break
  sleep 0.5
done
[ "$(systemctl is-active "$UNIT")" = failed ] \
  || echo "day10: WARNING: $UNIT did not fail on the full disk" >&2

touch /tmp/.b2b-ready
