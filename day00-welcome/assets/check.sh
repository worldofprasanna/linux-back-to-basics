#!/bin/bash
# Shared by both steps' verify.sh and getflag. Exit 0 = solved. End-state check only.
#   check.sh handle  -> only checks that ~/handle.txt holds a real handle (step 1)
#   check.sh         -> also checks the secret word in ~/answer.txt (step 2, getflag)
handle=$(head -n1 /root/handle.txt 2>/dev/null | tr -d '[:space:]' | sed 's/^@//' | tr '[:upper:]' '[:lower:]')
if [ -z "$handle" ]; then
  echo '/root/handle.txt does not exist yet (or is empty).'
  exit 1
fi
if [ "$handle" = your_instagram_handle ]; then
  echo 'Replace your_instagram_handle with your real Instagram handle.'
  exit 1
fi
[ "${1:-}" = handle ] && exit 0

expected=$(cat /root/.b2b/expected 2>/dev/null)
if [ ! -s /root/answer.txt ]; then
  echo '/root/answer.txt does not exist yet (or is empty).'
  exit 1
fi
answer=$(head -n1 /root/answer.txt | tr -d '[:space:]')
if [ -n "$expected" ] && [ "$answer" = "$expected" ]; then
  exit 0
fi
echo '/root/answer.txt does not contain the secret word from welcome.txt.'
exit 1
