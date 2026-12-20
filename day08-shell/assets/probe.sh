# Sourced by check.sh inside a fresh shell. Prints what that shell has, one KEY=value per line.
# Not executable on purpose: it must be sourced so it sees the shell's aliases and functions.
printf 'PS1=%s\n' "$PS1"
printf 'CID=%s\n' "${CLIENT_ID-}"
printf 'HTF=%s\n' "${HISTTIMEFORMAT-}"
printf 'PORTS_TYPE=%s\n' "$(type -t ports)"
printf 'PORTS=%s\n' "$(alias ports 2>/dev/null)"
printf 'MKCD_TYPE=%s\n' "$(type -t mkcd)"
if [ -n "$(type -t mkcd)" ]; then
  printf 'MKCD_PWD=%s\n' "$(cd / && mkcd /tmp/.b2b-mkcd/one/two >/dev/null 2>&1 </dev/null; pwd)"
  [ -d /tmp/.b2b-mkcd/one/two ] && echo 'MKCD_DIR=yes'
  rm -rf /tmp/.b2b-mkcd
fi
printf 'HS=%s\n' "${HISTSIZE-unset}"
printf 'HFS=%s\n' "${HISTFILESIZE-unset}"
printf 'TODAY=%s\n' "$(date +%F)"
printf 'BAK_TYPE=%s\n' "$(type -t bak)"
if [ -n "$(type -t bak)" ]; then
  # bak a file by its full path from another folder: the copy must land next to the file.
  rm -rf /tmp/.b2b-bak && mkdir -p /tmp/.b2b-bak/elsewhere && echo b2b-original > /tmp/.b2b-bak/app.conf
  (cd /tmp/.b2b-bak/elsewhere && bak /tmp/.b2b-bak/app.conf >/dev/null 2>&1 </dev/null)
  printf 'BAK_NEW=%s\n' "$(cd /tmp/.b2b-bak && for f in *; do [ "$f" != app.conf ] && [ -f "$f" ] && cmp -s app.conf "$f" && printf '%s/' "$f"; done)"
  printf 'BAK_STRAY=%s\n' "$(ls -A /tmp/.b2b-bak/elsewhere)"
  [ "$(cat /tmp/.b2b-bak/app.conf)" = b2b-original ] && echo 'BAK_ORIG=yes'
  rm -rf /tmp/.b2b-bak
fi
printf 'PATHA_TYPE=%s\n' "$(type -t path)"
[ -n "$(type -t path)" ] && printf 'PATH_OUT=%s\n' "$(path | tr '\n' '|')"
printf 'CTL=%s\n' "$(type -P clientctl)"
printf 'LS=%s\n' "$(type -P ls)"
printf 'PATH=%s\n' "$PATH"
echo 'END=yes'
