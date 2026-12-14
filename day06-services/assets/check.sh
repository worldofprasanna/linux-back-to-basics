#!/bin/bash
# Shared by the two steps' verify.sh and getflag. Exit 0 = solved. End-state checks only.
#   check.sh 1   startupx-api is installed in /etc/systemd/system with Restart=always (and
#                systemd has loaded that), is running, is enabled, and answers on its port
#   check.sh 2   step 1, plus systemd has restarted it on its own at least once
#   check.sh     both (used by getflag)
B2B=/root/.b2b
UNIT=startupx-api
SRC=/opt/startupx/api/$UNIT.service
DST=/etc/systemd/system/$UNIT.service
port=$(sed -n 's/^port=//p' "$B2B/expected" 2>/dev/null)
setup=$(sed -n 's/^setup=//p' "$B2B/expected" 2>/dev/null)
if [ -z "$port" ] || [ -z "$setup" ]; then
  echo 'The server is still being prepared. Wait a moment and try again.'
  exit 1
fi

prop() { systemctl show -p "$1" --value "$UNIT" 2>/dev/null; }
# The API answers on its port. Retries briefly: right after a start, Python needs a moment.
answers() {
  local _
  for _ in 1 2 3 4; do
    curl -s -m 1 "http://127.0.0.1:$port/" 2>/dev/null | grep -q '"startupx-api"' && return 0
    sleep 0.3
  done
  return 1
}
has_restart() { grep -Eq '^[[:space:]]*Restart[[:space:]]*=[[:space:]]*always[[:space:]]*$' "$1" 2>/dev/null; }

step1() {
  if [ ! -f "$DST" ]; then
    local where
    where=$(prop FragmentPath)
    if [ -n "$where" ] && [ "$where" != "$SRC" ]; then
      echo "systemd found the unit file in $where."
      echo 'That folder is for files that come with packages. Your own services go in /etc/systemd/system/.'
    else
      echo "systemd doesn't know about $UNIT yet: its unit file is still in /opt/startupx/api/."
      echo 'Copy it to the folder where systemd looks for your own services.'
    fi
    return 1
  fi

  if ! has_restart "$DST"; then
    if grep -Eiq '^[[:space:]]*restart[[:space:]]*=' "$DST"; then
      echo "There's a restart line in $DST, but it must be exactly Restart=always."
      echo 'Unit files are case-sensitive: capital R, everything else lowercase.'
    elif has_restart "$SRC"; then
      echo "You added the line to the file in /opt/startupx/api/, but systemd reads the copy in $DST."
      echo 'Copy the file again (or edit the copy).'
    else
      echo "$DST has no Restart=always line yet. Add it to the [Service] section."
    fi
    return 1
  fi

  if [ "$(prop Restart)" != always ]; then
    if [ "$(prop NeedDaemonReload)" = yes ]; then
      echo 'You changed the unit file after systemd read it, so systemd is still using the old version.'
      echo 'Run: systemctl daemon-reload   then restart the service.'
    else
      echo 'Restart=always is in the file, but systemd is ignoring it.'
      echo 'Is it in the [Service] section? It only works there.'
    fi
    return 1
  fi

  case $(prop ActiveState) in
    active) ;;
    activating)
      echo "$UNIT is starting (or waiting to restart). Give it a few seconds and check again."
      return 1 ;;
    failed)
      echo "$UNIT tried to start and failed. Read why: journalctl -u $UNIT"
      return 1 ;;
    *)
      echo "$UNIT is installed, but it isn't running. Start it with systemctl."
      return 1 ;;
  esac

  if [ "$(prop UnitFileState)" != enabled ]; then
    echo "$UNIT is running now, but it won't start by itself after a reboot."
    echo 'Which systemctl command makes a service start at boot?'
    return 1
  fi

  if ! answers; then
    echo "$UNIT is running, but the API isn't answering."
    echo "Did the ExecStart line change? Compare $DST with $SRC, and read: journalctl -u $UNIT"
    return 1
  fi
}

step2() {
  step1 || return 1
  if ! journalctl -u "$UNIT" --since "@$setup" -q --no-pager 2>/dev/null | grep -q 'Scheduled restart job'; then
    echo "systemd hasn't had to bring $UNIT back yet."
    echo 'Find its Main PID with systemctl status, kill it, and watch what happens.'
    return 1
  fi
}

case ${1:-all} in
  1) step1 ;;
  *) step2 ;;
esac
