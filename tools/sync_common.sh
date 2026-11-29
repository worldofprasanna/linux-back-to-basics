#!/bin/bash
# Copy common/getflag.sh into every dayNN-*/assets/ (Killercoda only uploads a scenario's own folder).
# Run before each commit.
cd "$(dirname "$0")/.." || exit 1
for d in day[0-9][0-9]-*/; do
  mkdir -p "$d/assets"
  cp common/getflag.sh "$d/assets/getflag.sh"
  echo "synced $d"
done
