#!/bin/bash
# Shared by step1/verify.sh and getflag. Exit 0 = solved. End-state check only:
# /opt/startupx/current must be a symlink to the newest release that passed its health check.
B2B=/root/.b2b
APP=/opt/startupx
link=$APP/current
expected=$(cat "$B2B/expected" 2>/dev/null)

if [ ! -L "$link" ] && [ ! -e "$link" ]; then
  echo "$link is gone. Create it again as a symlink with ln -s."
  exit 1
fi
if [ ! -L "$link" ]; then
  echo "$link is a normal folder or file now, not a symlink."
  echo 'Deploy tools switch releases by moving a symlink. Remove it and create a symlink with ln -s.'
  exit 1
fi
target=$(readlink -f "$link")
if [ ! -d "$target" ]; then
  echo "$link points to $(readlink "$link"), which doesn't exist."
  exit 1
fi
if [ -n "$expected" ] && [ "$target" = "$(readlink -f "$APP/releases/$expected")" ]; then
  exit 0
fi

name=$(basename "$target")
if [ "$(dirname "$target")" != "$(readlink -f "$APP/releases")" ]; then
  echo "$link points to $target, which isn't one of the releases in $APP/releases/."
elif grep -qx "$name" "$B2B/broken" 2>/dev/null; then
  echo "$link still points to $name, and that release failed its health check."
  if [ -n "$(find "$APP/releases" -mindepth 2 -maxdepth 2 -type l 2>/dev/null)" ]; then
    echo "Tip: ln made a new link INSIDE a release folder instead of replacing current."
    echo 'That happens when the old link points to a folder. The -n option fixes it.'
  fi
else
  echo "$name passed its health check, but it isn't the NEWEST release that did."
  echo 'Roll back only as far as you need to.'
fi
exit 1
