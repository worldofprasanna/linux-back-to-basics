#!/bin/bash
# Shared by step1/verify.sh and getflag. Exit 0 = solved. End-state check only:
# ~/answer.txt holds the key leaked today (not one of the revoked old keys).
B2B=/root/.b2b
expected=$(cat "$B2B/expected" 2>/dev/null)
if [ ! -s /root/answer.txt ]; then
  echo '/root/answer.txt does not exist yet (or is empty).'
  exit 1
fi
# Accept the bare key or a pasted "API_KEY=sk-live-..." line.
answer=$(head -n1 /root/answer.txt | tr -d '[:space:]' | sed 's/^API_KEY=//')
if [ -n "$expected" ] && [ "$answer" = "$expected" ]; then
  exit 0
fi
if grep -qxF "$answer" "$B2B/decoys" 2>/dev/null; then
  echo 'That key was revoked last month. Its file is 30 days old.'
  echo 'The leak happened today: find the file that was changed recently.'
else
  echo '/root/answer.txt does not contain the leaked key.'
fi
exit 1
