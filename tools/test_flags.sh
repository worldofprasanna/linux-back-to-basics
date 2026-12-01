#!/bin/bash
# Proves common/getflag.sh, tools/flaglib.py and worker/src/flag.js produce identical flags.
cd "$(dirname "$0")/.." || exit 1
# shellcheck source=common/getflag.sh
source common/getflag.sh

handles=("priya_dev" "@Priya_Dev" "  @arun.k  " "DevOps_Fan" "a" "x_y.z_123" "@@double")
fail=0 n=0
for h in "${handles[@]}"; do
  for d in 0 1 2 3 4 5 6 7 8 9 10; do
    b=$(b2b_flag "$h" "$d")
    p=$(python3 -c 'import sys; sys.path.insert(0,"tools"); import flaglib; print(flaglib.flag(sys.argv[1], int(sys.argv[2])))' "$h" "$d")
    j=$(node --input-type=module -e 'import { flag } from "./worker/src/flag.js"; console.log(await flag(process.argv[1], Number(process.argv[2])))' "$h" "$d")
    n=$((n+1))
    if [ "$b" != "$p" ] || [ "$b" != "$j" ]; then echo "MISMATCH '$h' day $d: bash=$b python=$p js=$j"; fail=1; fi
  done
done
# Normalisation sanity: these must all be the same player.
[ "$(b2b_flag "@Priya_Dev" 4)" = "$(b2b_flag "priya_dev" 4)" ] || { echo "normalisation broken"; fail=1; }
[ "$fail" = 0 ] && echo "OK: $n bash/python/js flag triples match"
exit "$fail"
