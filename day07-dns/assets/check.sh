#!/bin/bash
# Shared by step1/verify.sh and getflag. Exit 0 = solved. End-state check only: this server
# resolves the gateway's name to its NEW address (whether the learner corrected the pinned
# line in /etc/hosts or removed it), and the gateway answers curl by name.
B2B=/root/.b2b
get() { sed -n "s/^$1=//p" "$B2B/expected" 2>/dev/null; }
host=$(get host) old=$(get old) new=$(get new) token=$(get token)
if [ -z "$host" ] || [ -z "$new" ]; then
  echo 'The server is still being prepared. Wait a moment and try again.'
  exit 1
fi

# The addresses programs like curl actually use (/etc/hosts first, then DNS).
# Ubuntu's /etc/host.conf has "multi on", so every matching /etc/hosts line counts.
using=$(getent ahostsv4 "$host" 2>/dev/null | awk '{print $1}' | sort -u)
using_list=$(printf '%s' "$using" | tr '\n' ' ')
has() { printf '%s\n' "$using" | grep -qxF "$1"; }

if [ -z "$using" ]; then
  echo "This server can't find any address for $host now. Look at /etc/hosts: is the name spelled right?"
elif has "$old" && has "$new"; then
  echo "This server now has TWO addresses for $host: the new one and the OLD one ($old)."
  echo "Every request that tries the old one first fails. Fix the old line, don't add another."
elif has "$old"; then
  echo "This server still sends $host to $old, the OLD gateway."
  echo 'Where does that address come from? And what does DNS say?'
elif ! has "$new"; then
  echo "This server now sends $host to ${using_list% }, but PayKaro's new gateway isn't there."
  echo "Compare it with what DNS says: dig $host"
elif ! curl -s --max-time 2 "http://$host/health" | grep -q "$token"; then
  echo "The address is right now, but the gateway didn't answer. Try: curl http://$host/health"
else
  exit 0
fi
exit 1
