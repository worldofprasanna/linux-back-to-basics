#!/bin/bash
# Shared by the three steps' verify.sh and getflag. Exit 0 = solved. End-state checks only.
#   check.sh 1   the log disk has space again, finance's reports are intact, and
#                startupx-app is running and writing its log
#   check.sh 2   logrotate reads /etc/logrotate.d/startupx as "daily, keep 10", it has a
#                postrotate command, app.log has been rotated, and the app got a HUP from
#                that rotation (so it writes to the new app.log)
#   check.sh 3   logrotate.timer is enabled and active, and 10 AM is its only schedule
#   check.sh     all three (used by getflag)
B2B=/root/.b2b
LOGS=/var/log/startupx
UNIT=startupx-app
CONF=/etc/logrotate.d/startupx
REPORT=$LOGS/reports/payments-2026.csv
BACKUP=/var/backups/startupx/payments-2026.csv
EVENTS=/run/startupx-app.events
if [ ! -s "$B2B/expected" ] || [ ! -f /tmp/.b2b-ready ]; then
  echo 'The server is still being prepared. Wait a moment and try again.'
  exit 1
fi

prop() { systemctl show -p "$2" --value "$1" 2>/dev/null; }
# The file the running app is writing to (it keeps its log open as fd 3).
app_fd() { echo "/proc/$(prop "$UNIT" MainPID)/fd/3"; }

step1() {
  local used fd age
  if ! cmp -s "$REPORT" "$BACKUP"; then
    echo "finance's reports/payments-2026.csv is gone (or changed)! That was not a log."
    echo 'Luckily there is a backup. Put it back with:'
    echo "mkdir -p $LOGS/reports && cp $BACKUP $LOGS/reports/"
    return 1
  fi
  used=$(df --output=pcent "$LOGS" 2>/dev/null | tr -dc '0-9')
  if [ "${used:-100}" -gt 50 ]; then
    echo "The log disk is still ${used:-100}% full. Get it under 50%."
    echo "Something big is hiding in $LOGS. Which folder is the biggest? And inside that one?"
    return 1
  fi
  if [ "$(prop "$UNIT" ActiveState)" != active ]; then
    echo "The disk has space again, but $UNIT is still down. It won't come back by itself."
    echo "Start it with systemctl. If it stops again, read: journalctl -u $UNIT"
    return 1
  fi
  fd=$(app_fd)
  if [ "$(stat -L -c %h "$fd" 2>/dev/null)" = 0 ]; then
    echo "$UNIT is running, but the log file it has open was deleted, so its lines go nowhere."
    echo "Restart it, so it opens a new app.log: systemctl restart $UNIT"
    return 1
  fi
  age=$(($(date +%s) - $(stat -L -c %Y "$fd" 2>/dev/null || echo 0)))
  if [ "$age" -gt 10 ]; then
    echo "$UNIT is running, but it isn't writing to its log. Read: journalctl -u $UNIT"
    return 1
  fi
}

step2() {
  local parsed rotations born hup
  if [ ! -f "$CONF" ]; then
    echo "$CONF is gone. That's the file to finish in this step."
    return 1
  fi
  # -d: logrotate explains what it would do, and changes nothing.
  parsed=$(logrotate -d "$CONF" 2>&1)
  if grep -q '^error:' <<<"$parsed"; then
    echo "logrotate can't read $CONF:"
    grep '^error:' <<<"$parsed" | head -n3
    return 1
  fi
  if ! grep -q "^rotating pattern: $LOGS/app.log .*after 1 days" <<<"$parsed"; then
    echo "$CONF should rotate $LOGS/app.log daily. Did the first line or the daily line change?"
    return 1
  fi
  rotations=$(sed -nE 's/^rotating pattern: .*\(([0-9]+) rotations\).*/\1/p' <<<"$parsed")
  if [ "$rotations" != 10 ]; then
    echo "logrotate would keep ${rotations:-0} old logs. We want 10. Which line sets that?"
    return 1
  fi
  if ! grep -Eq '^[[:space:]]*compress[[:space:]]*$' "$CONF"; then
    echo "The compress line is gone from $CONF. Put it back, or old logs stay full size."
    return 1
  fi
  if ! sed -n '/^[[:space:]]*postrotate/,/^[[:space:]]*endscript/p' "$CONF" \
      | grep -vE '^[[:space:]]*(postrotate|endscript|#|$)' | grep -q .; then
    echo "logrotate keeps 10 logs now, but nothing tells the app about the new file."
    echo "Add a postrotate ... endscript block that sends $UNIT a HUP."
    return 1
  fi
  if [ ! -f "$LOGS/app.log.1" ]; then
    echo 'The config looks good, but nothing has been rotated yet.'
    echo "Don't wait until tomorrow. Run it once yourself: logrotate -f $CONF"
    return 1
  fi
  if [ "$(readlink "$(app_fd)")" != "$LOGS/app.log" ]; then
    echo "The app isn't writing to app.log. It's still writing to $(readlink "$(app_fd)")"
    echo "Is the command in your postrotate block right? Then rotate again: logrotate -f $CONF"
    return 1
  fi
  # The HUP must come from the rotation itself, not from a manual kill -HUP later:
  # within 2 seconds of the new app.log's birth.
  born=$(stat -c %W "$LOGS/app.log" 2>/dev/null)
  if [ "${born:-0}" -gt 0 ]; then
    hup=$(awk -v b="$born" '$1 == "hup" && $2 >= b - 1 && $2 <= b + 2 {f = 1} END {print f + 0}' "$EVENTS" 2>/dev/null)
    if [ "${hup:-0}" != 1 ]; then
      echo "The app writes to app.log, but your last rotation didn't send it the HUP."
      echo "Check the command in your postrotate block, then rotate again: logrotate -f $CONF"
      return 1
    fi
  fi
}

step3() {
  local cal accuracy
  if [ "$(prop logrotate.timer NeedDaemonReload)" = yes ]; then
    echo 'You changed the timer, but systemd is still using the old version. Run: systemctl daemon-reload'
    return 1
  fi
  cal=$(prop logrotate.timer TimersCalendar | sed -nE 's/.*OnCalendar=([^;]*[^; ]) *;.*/\1/p')
  if ! grep -Eq '^\*-\*-\* 10:00:00( [A-Za-z_/+-]+)?$' <<<"$cal"; then
    echo "logrotate.timer doesn't run daily at 10 AM yet. Its schedule now: ${cal:-none}"
    echo 'Change it with: systemctl edit logrotate.timer'
    return 1
  fi
  if [ "$(grep -c . <<<"$cal")" != 1 ]; then
    echo 'logrotate.timer now has more than one schedule:'
    printf '%s\n' "$cal"
    echo 'A new OnCalendar line is ADDED to the old one. Put an empty "OnCalendar=" line above yours to clear it.'
    return 1
  fi
  accuracy=$(prop logrotate.timer AccuracyUSec)
  if grep -Eq '[hd]|[0-9]{2,}min' <<<"$accuracy"; then
    echo "10 AM is set, but the timer is allowed to start late, by up to $accuracy."
    echo 'Add AccuracySec=1m under your OnCalendar line.'
    return 1
  fi
  if [ "$(prop logrotate.timer UnitFileState)" != enabled ] || [ "$(prop logrotate.timer ActiveState)" != active ]; then
    echo "The schedule is right, but the timer isn't switched on: systemctl enable --now logrotate.timer"
    return 1
  fi
}

case "${1:-all}" in
  1) step1 ;;
  2) step2 ;;
  3) step3 ;;
  *) step1 && step2 && step3 ;;
esac
