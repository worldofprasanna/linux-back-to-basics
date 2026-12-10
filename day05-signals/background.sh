#!/bin/bash
# Day 5 — two long-running bash services, driven by signals:
#   offer-service    this year's sale. SIGHUP re-reads its config and re-loads the hook files
#                    in /etc/startupx/offer-service.d/. It has NO SIGTERM handler, so a plain
#                    kill stops it mid-order: the learner adds `trap 'finish_orders; exit 0' TERM`
#                    to /etc/startupx/offer-service.d/shutdown.sh, loads it with SIGHUP, then sends TERM.
#                    The config already says MAINTENANCE=on, but the service hasn't re-read it.
#   gold-offer-2020  the 2020 gold offer, still running. Ignores SIGHUP; SIGTERM starts a
#                    15-minute "graceful" shutdown, so only SIGKILL stops it immediately.
# Runs as root at session start. Idempotent.
set -u

B2B=/root/.b2b
OFFERS=/opt/startupx/offers
DATA=/var/lib/startupx/offers
LOG=/var/log/startupx
HOOKS=/etc/startupx/offer-service.d
CONF=/etc/startupx/offer-service.conf
rm -f /tmp/.b2b-ready

# Killercoda uploads the assets before/while this runs; wait for them.
for _ in $(seq 60); do
  [ -f "$B2B/getflag.sh" ] && [ -f "$B2B/check.sh" ] && break
  sleep 1
done

mkdir -p "$B2B" && chmod 700 "$B2B"
install -m 755 "$B2B/getflag.sh" /usr/local/bin/getflag
chmod 755 "$B2B/check.sh"
echo 5 > "$B2B/day"
rm -f /root/answer.txt

# Stop anything left from an earlier run of this script.
for unit in offer-service gold-offer-2020; do
  systemctl stop "$unit" 2>/dev/null
  systemctl reset-failed "$unit" 2>/dev/null
done
pkill -9 -f "^/bin/bash $OFFERS/" 2>/dev/null
sleep 1
rm -rf "$OFFERS" "$DATA" "$HOOKS" "$LOG/offer-service.log" "$LOG/gold-offer-2020.log"
mkdir -p "$OFFERS" "$DATA" "$LOG" "$HOOKS"

coupon="GOLD2020-$(LC_ALL=C tr -dc 'A-Z0-9' < /dev/urandom | head -c4)"

# This year's offer service.
cat > "$OFFERS/offer-service" <<'EOF'
#!/bin/bash
# StartupX offer service (year-end sale 2026).
#   SIGHUP  -> re-read /etc/startupx/offer-service.conf and re-load the hooks in
#              /etc/startupx/offer-service.d/ (no restart, orders in progress are kept)
#   SIGTERM -> not handled here! Without a hook, the default action applies:
#              the service dies immediately, in the middle of its orders.
CONF=/etc/startupx/offer-service.conf
HOOKS=/etc/startupx/offer-service.d
LOG=/var/log/startupx/offer-service.log
DATA=/var/lib/startupx/offers

log() { printf '%s offer-service[%s]: %s\n' "$(date +%T)" "$$" "$*" >> "$LOG"; }
price() { echo $(( (RANDOM % 40 + 10) * 100 - 1 )); }

queue=()
accept() {
  local id p
  id="SX-$(LC_ALL=C tr -dc 'A-Z0-9' < /dev/urandom | head -c5)"
  p=$(price)
  queue+=("$id")
  echo "$id" >> "$DATA/accepted"
  log "order $id accepted: Rs.$p -> Rs.$((p * 8 / 10)) (20% OFF). processing..."
}
complete() {
  echo "$1" >> "$DATA/completed"
  log "order $1 completed. receipt sent."
}

# For hooks: complete every order in progress. It does NOT stop the service.
finish_orders() {
  log "finishing ${#queue[@]} orders in progress..."
  local id
  for id in "${queue[@]}"; do
    sleep 0.4
    complete "$id"
  done
  queue=()
  log "all orders finished."
  echo "finished pid=$$" >> "$DATA/events"
}

load_config() {
  MAINTENANCE=$(sed -n 's/^MAINTENANCE=//p' "$CONF" 2>/dev/null)
  MAINTENANCE=${MAINTENANCE:-off}
}
load_hooks() {
  local f handler
  for f in "$HOOKS"/*; do
    [ -f "$f" ] || continue
    log "loading hook file $f"
    # shellcheck disable=SC1090
    . "$f" 2>> "$LOG" || log "error in hook file $f (see the lines above)"
  done
  handler=$(trap -p TERM)
  if [ -n "$handler" ]; then
    log "SIGTERM handler: $handler"
  else
    log "SIGTERM handler: none (a TERM signal would stop me immediately, mid-order)"
  fi
  echo "hooks pid=$$ t=$(date +%s) term=$handler" >> "$DATA/events"
}

reload=0
trap 'reload=1' HUP

load_config
log "started. MAINTENANCE=$MAINTENANCE"
load_hooks
for _ in 1 2 3 4; do accept; done
tick=0
while true; do
  sleep 3 & wait $!
  kill $! 2>/dev/null
  tick=$((tick + 1))

  if [ "$reload" = 1 ]; then
    reload=0
    old=$MAINTENANCE
    load_config
    log "SIGHUP received: re-read $CONF (MAINTENANCE: $old -> $MAINTENANCE). Still running, nothing restarted."
    echo "reload pid=$$ maintenance=$MAINTENANCE" >> "$DATA/events"
    [ "$MAINTENANCE" = on ] && log "maintenance mode ON: no new orders. ${#queue[@]} orders still in progress."
    load_hooks
  fi

  if [ "$MAINTENANCE" = on ]; then
    [ $((tick % 5)) = 0 ] && log "maintenance mode: ${#queue[@]} orders in progress, not accepting new ones."
  else
    accept
    # Orders finish slowly, so a few are always in progress.
    if [ "${#queue[@]}" -gt 3 ] && [ $((RANDOM % 2)) = 0 ]; then
      complete "${queue[0]}"
      queue=("${queue[@]:1}")
    fi
  fi
done
EOF

# The one file the learner edits. offer-service sources it at start and on every SIGHUP.
cat > "$HOOKS/shutdown.sh" <<'EOF'
# offer-service shutdown hook
#
# offer-service loads this file when it starts, and again every time it
# reloads (when it receives SIGHUP).
#
# Right now it has no SIGTERM trap, so `kill` would stop it in the middle of
# its orders. Add your trap on the line below. You can call this function:
#
#   finish_orders     complete every order in progress (it does NOT stop the service)
#

EOF

# The 2020 gold offer. Should have been switched off years ago.
cat > "$OFFERS/gold-offer-2020" <<EOF
#!/bin/bash
# StartupX Gold Offer (launched 2020). Old code, nobody maintains it.
#   SIGHUP  -> ignored
#   SIGTERM -> "graceful" shutdown that takes 15 minutes (and keeps applying the coupon)
LOG=/var/log/startupx/gold-offer-2020.log
COUPON=$coupon
EOF
cat >> "$OFFERS/gold-offer-2020" <<'EOF'

log() { printf '%s gold-offer-2020[%s]: %s\n' "$(date +%T)" "$$" "$*" >> "$LOG"; }

draining=0
trap 'log "SIGHUP received: nothing to reload in the 2020 code. Ignoring."' HUP
trap 'draining=$(date +%s); log "SIGTERM received: graceful shutdown will take 15 minutes (syncing gold member history since 2020). Coupon stays active until then."' TERM
trap '' INT

log "started. gold coupon $COUPON active (70% OFF)"
while true; do
  sleep 2 & wait $!
  kill $! 2>/dev/null
  p=$(( (RANDOM % 40 + 10) * 100 - 1 ))
  log "cart #$((RANDOM % 9000 + 1000)): applied $COUPON, Rs.$p -> Rs.$((p * 3 / 10)) (70% OFF)"
  if [ "$draining" != 0 ]; then
    left=$(( 900 - $(date +%s) + draining ))
    [ "$left" -le 0 ] && { log "graceful shutdown finished."; exit 0; }
    log "graceful shutdown in progress: $((left / 60))m $((left % 60))s left"
  fi
done
EOF
chmod 755 "$OFFERS/offer-service" "$OFFERS/gold-offer-2020"

# Config: the service starts with MAINTENANCE=off ...
printf '# StartupX offer service settings\nSALE=year-end-2026\nDISCOUNT=20\nMAINTENANCE=off\n' > "$CONF"

# Start both services fully detached from this script so they outlive it.
start() {
  if [ -d /run/systemd/system ] && command -v systemd-run >/dev/null 2>&1; then
    systemd-run --quiet --unit="$1" "$OFFERS/$1"
  else
    setsid -f "$OFFERS/$1" >/dev/null 2>&1 < /dev/null
  fi
}
start gold-offer-2020
start offer-service

pid_of() { pgrep -f "^/bin/bash $OFFERS/$1\$" | head -n1; }
for _ in $(seq 20); do
  [ -n "$(pid_of offer-service)" ] && [ -n "$(pid_of gold-offer-2020)" ] && break
  sleep 0.5
done
sleep 1

# ... and then the team lead changes the file. The running service hasn't noticed yet.
sed -i 's/^MAINTENANCE=off/MAINTENANCE=on/' "$CONF"

printf 'svc_pid=%s\nold_pid=%s\n' "$(pid_of offer-service)" "$(pid_of gold-offer-2020)" > "$B2B/expected"
chmod 600 "$B2B/expected"

touch /tmp/.b2b-ready
