#!/bin/bash
# Shared by the three steps' verify.sh and getflag. Exit 0 = solved. End-state checks only.
#   check.sh 1   team lead: offer-service re-read its config (SIGHUP) with MAINTENANCE=on, same PID
#   check.sh 2   manager:   offer-service loaded the learner's `trap 'finish_orders; exit 0' TERM`
#                           from shutdown.sh, then stopped through it: every accepted order completed
#   check.sh 3   CTO:       gold-offer-2020 is gone
#   check.sh     all three (used by getflag)
# offer-service records what happened in $DATA/events, so step 2 works whether the service is
# still running or already gone.
B2B=/root/.b2b
OFFERS=/opt/startupx/offers
DATA=/var/lib/startupx/offers
HOOK=/etc/startupx/offer-service.d/shutdown.sh
svc_pid=$(sed -n 's/^svc_pid=//p' "$B2B/expected" 2>/dev/null)
if [ -z "$svc_pid" ]; then
  echo 'The server is still being prepared. Wait a moment and try again.'
  exit 1
fi

running() { pgrep -f "^/bin/bash $OFFERS/$1\$" >/dev/null; }
event() { grep -q "^$1 pid=$svc_pid" "$DATA/events" 2>/dev/null; }
fresh='Start a new session to get a fresh server and try again.'
lost_orders() {
  sort -u "$DATA/accepted" 2>/dev/null | grep -cvxFf <(sort -u "$DATA/completed" 2>/dev/null)
}
# The SIGTERM handler offer-service reported the last time it loaded its hooks, and when.
last_hooks() { grep "^hooks pid=$svc_pid " "$DATA/events" 2>/dev/null | tail -n1; }
term_handler() { last_hooks | sed 's/^hooks pid=[0-9]* t=[0-9]* term=//'; }
trap_ok() { case $(term_handler) in *finish_orders*exit*) return 0 ;; esac; return 1; }

step1() {
  grep -qx "reload pid=$svc_pid maintenance=on" "$DATA/events" 2>/dev/null && return 0
  if ! running offer-service; then
    echo 'offer-service stopped before it switched to maintenance mode.'
    echo "The team lead said: reload, don't restart. $fresh"
  elif grep -q "reload pid=$svc_pid maintenance=off" "$DATA/events" 2>/dev/null; then
    echo 'offer-service re-read its config, but the config says MAINTENANCE=off.'
    echo 'Make sure /etc/startupx/offer-service.conf has MAINTENANCE=on, then send the signal again.'
  else
    echo "offer-service is still taking new orders: it hasn't re-read its config yet."
    echo 'Which signal asks a program to reload its config?'
  fi
  return 1
}

# Why the loaded trap isn't right yet (offer-service still running).
explain_trap() {
  local handler loaded written
  handler=$(term_handler)
  if [ -n "$handler" ]; then
    case $handler in
      *finish_orders*)
        echo 'Your trap finishes the orders, but then offer-service would keep running.'
        echo "Add exit after finish_orders in $HOOK, then reload it again." ;;
      *)
        echo "A SIGTERM trap is loaded ($handler), but it doesn't call finish_orders,"
        echo "so the orders in progress would still be lost. Fix $HOOK, then reload it again." ;;
    esac
    return
  fi
  if ! grep -q '^[[:space:]]*trap' "$HOOK" 2>/dev/null; then
    echo "offer-service has no SIGTERM trap yet. Add a trap line at the end of $HOOK"
    return
  fi
  loaded=$(last_hooks | sed -n 's/.* t=\([0-9]*\) .*/\1/p')
  written=$(stat -c %Y "$HOOK")
  if [ "$written" -gt "${loaded:-0}" ]; then
    echo "Your trap is in $HOOK, but offer-service hasn't loaded it yet."
    echo 'It loads that file when it starts or reloads. Which signal makes it reload?'
  else
    echo "offer-service loaded $HOOK, but no SIGTERM trap came out of it."
    echo 'Check the line for typos (quotes!) and look for errors in /var/log/startupx/offer-service.log.'
  fi
}

step2() {
  if running offer-service; then
    if trap_ok; then
      echo 'Your trap is loaded. Now send offer-service the "please stop" signal and watch the log.'
    else
      explain_trap
    fi
    return 1
  fi
  local lost
  lost=$(lost_orders)
  if [ "$lost" -eq 0 ] && trap_ok && event finished; then
    return 0
  fi
  if [ "$lost" -gt 0 ] && trap_ok; then
    echo "offer-service is gone, but $lost customer orders were never finished!"
    echo "Your trap was loaded, but it never ran: kill -9 (SIGKILL) can't be trapped. $fresh"
  elif [ "$lost" -gt 0 ]; then
    echo "offer-service was stopped before your SIGTERM trap was loaded, and $lost customer orders were lost."
    echo "Without a trap, SIGTERM stops a program immediately. $fresh"
  else
    echo "offer-service stopped, but not through a SIGTERM trap that runs finish_orders. $fresh"
  fi
  return 1
}

step3() {
  running gold-offer-2020 || return 0
  if grep -q 'graceful shutdown will take 15 minutes' /var/log/startupx/gold-offer-2020.log 2>/dev/null; then
    echo "gold-offer-2020 is still running: its \"graceful\" shutdown takes 15 minutes, and it's"
    echo 'giving 70% OFF to every cart until then. The CTO said: stop it NOW.'
  else
    echo 'The 2020 gold offer (gold-offer-2020) is still running.'
  fi
  return 1
}

case "${1:-all}" in
  1) step1 ;;
  2) step2 ;;
  3) step3 ;;
  *) step1 && step2 && step3 ;;
esac
