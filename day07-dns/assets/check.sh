#!/bin/bash
# Shared by the two steps' verify.sh and getflag. Exit 0 = solved. End-state checks only.
#   check.sh 1   this server resolves the gateway's name to its NEW address only (pinned
#                line corrected, or later removed) and the gateway answers curl by name
#   check.sh 2   the pin is gone from /etc/hosts, /etc/resolv.conf asks StartupX's DNS
#                server (not the dead one), dig returns the new address, and curl works
#   check.sh     step 2 (used by getflag; step 2's end state includes step 1's)
B2B=/root/.b2b
get() { sed -n "s/^$1=//p" "$B2B/expected" 2>/dev/null; }
host=$(get host) old=$(get old) new=$(get new) dns=$(get dns) dead=$(get dead) token=$(get token)
if [ -z "$host" ] || [ -z "$new" ] || [ -z "$dns" ]; then
  echo 'The server is still being prepared. Wait a moment and try again.'
  exit 1
fi

# The addresses programs like curl actually use (/etc/hosts first, then DNS).
# Ubuntu's /etc/host.conf has "multi on", so every matching /etc/hosts line counts.
using=$(getent ahostsv4 "$host" 2>/dev/null | awk '{print $1}' | sort -u)
using_list=$(printf '%s' "$using" | tr '\n' ' ')
has() { printf '%s\n' "$using" | grep -qxF "$1"; }
curl_ok() { curl -s --max-time 2 "http://$host/health" 2>/dev/null | grep -q "$token"; }

step1() {
  if [ -z "$using" ]; then
    echo "This server can't find any address for $host now. Look at /etc/hosts: is the name spelled right?"
  elif has "$old" && has "$new"; then
    echo "This server now has TWO addresses for $host: the new one and the OLD one ($old)."
    echo "Every request that tries the old one first fails. Fix the old line, don't add another."
  elif has "$old"; then
    echo "This server still sends $host to $old, the OLD gateway."
    echo 'Where does that address come from? And which IP does PayKaro say is the new one?'
  elif ! has "$new"; then
    echo "This server now sends $host to ${using_list% }, but PayKaro's new gateway isn't there."
    echo "Compare it with the new IP in PayKaro's email: cat ~/paykaro-email.txt"
  elif ! curl_ok; then
    echo "The address is right now, but the gateway didn't answer. Try: curl http://$host/health"
  else
    return 0
  fi
  return 1
}

step2() {
  local servers first answer
  servers=$(awk '$1 == "nameserver" {print $2}' /etc/resolv.conf 2>/dev/null)
  first=$(printf '%s\n' "$servers" | head -n1)
  if grep -v '^[[:space:]]*#' /etc/hosts 2>/dev/null | grep -qiwF "$host"; then
    echo "/etc/hosts still pins $host. Delete that line, so this server asks DNS like everyone else."
    return 1
  fi
  if [ -z "$servers" ]; then
    echo '/etc/resolv.conf has no nameserver line, so this server has nobody to ask.'
    return 1
  fi
  if printf '%s\n' "$servers" | grep -qxF "$dead"; then
    echo "/etc/resolv.conf still sends DNS questions to $dead. That server was switched off."
    echo 'Which DNS server does StartupX run? Point this server at that one instead.'
    return 1
  fi
  if [ "$first" != "$dns" ]; then
    if printf '%s\n' "$servers" | grep -qxF "$dns"; then
      echo "This server asks $first before StartupX's DNS server. Put $dns first, or alone."
    else
      echo "/etc/resolv.conf now asks $first, but that isn't StartupX's DNS server."
      echo 'Find the address our dnsmasq server listens on, and use that.'
    fi
    return 1
  fi
  answer=$(dig +short +time=2 +tries=1 "$host" A 2>/dev/null | tail -n1)
  if [ "$answer" != "$new" ]; then
    echo "dig $host doesn't return PayKaro's new address yet (got: ${answer:-nothing})."
    echo 'Is the IP in /etc/resolv.conf typed exactly right?'
    return 1
  fi
  if ! has "$new" || ! curl_ok; then
    echo "dig works now, but curl http://$host/health still doesn't reach the gateway. Try it with -v."
    return 1
  fi
  return 0
}

case "${1:-2}" in
  1) step1 ;;
  *) step2 ;;
esac
