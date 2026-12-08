#!/bin/bash
# Shared by step1/verify.sh and getflag. Exit 0 = solved. End-state check only:
# neither the supervisor (parent) nor the CPU hog (child) is running.
B2B=/root/.b2b
LIB=/usr/local/lib/startupx
parent=$(sed -n 's/^parent=//p' "$B2B/expected" 2>/dev/null)
child=$(sed -n 's/^child=//p' "$B2B/expected" 2>/dev/null)
if [ -z "$parent" ] || [ -z "$child" ]; then
  echo 'The server is still being prepared. Wait a moment and try again.'
  exit 1
fi

running() { pgrep -f "^/bin/bash $LIB/$1\$" >/dev/null; }

if running "$parent" && running "$child"; then
  echo 'Something is still eating the CPU. Open top and look at the first line.'
elif running "$parent"; then
  echo "The hog is gone for now, but whatever started it is still running."
  echo 'It will start the hog again in a few seconds. Who is its parent?'
elif running "$child"; then
  echo 'Nice, the parent is gone, so nothing will restart the hog any more.'
  echo 'But the hog itself is still running. Kill it too.'
else
  exit 0
fi
exit 1
