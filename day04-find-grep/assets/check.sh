#!/bin/bash
# Shared by step1/verify.sh and getflag. Exit 0 = solved. End-state check only.
expected=$(cat /root/.b2b/expected 2>/dev/null)
if [ ! -s /root/answer.txt ]; then
  echo '/root/answer.txt does not exist yet (or is empty).'
  exit 1
fi
answer=$(head -n1 /root/answer.txt | tr -d '[:space:]')
if [ -n "$expected" ] && [ "$answer" = "$expected" ]; then
  exit 0
fi
echo '/root/answer.txt does not contain the live key.'
exit 1
