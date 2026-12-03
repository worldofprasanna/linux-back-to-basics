#!/bin/bash
# Shared by step1/verify.sh and getflag. Exit 0 = solved. End-state check only:
# ~/answer.txt holds the IP with the most failed logins (401 on POST /login).
B2B=/root/.b2b
expected=$(cat "$B2B/expected" 2>/dev/null)
monitor=$(sed -n 's/^monitor=//p' "$B2B/decoys" 2>/dev/null)
small=$(sed -n 's/^small=//p' "$B2B/decoys" 2>/dev/null)

if [ ! -s /root/answer.txt ]; then
  echo '/root/answer.txt does not exist yet (or is empty).'
  exit 1
fi
# Take the last word, so a pasted "  412 203.0.113.7" line from uniq -c also works.
answer=$(head -n1 /root/answer.txt | awk '{print $NF}')
if [ -n "$expected" ] && [ "$answer" = "$expected" ]; then
  exit 0
fi
if [ -n "$monitor" ] && [ "$answer" = "$monitor" ]; then
  echo 'That IP sent the most requests overall, but look at WHAT it requested.'
  echo "It's our own uptime monitor checking /health. We're looking for failed logins."
elif [ -n "$small" ] && [ "$answer" = "$small" ]; then
  echo 'That IP did fail to log in many times, but another IP failed far more often.'
  echo 'Count the failed logins per IP and take the top one.'
else
  echo "/root/answer.txt doesn't contain the attacker's IP address."
fi
exit 1
