#!/bin/bash
# Back to Basics: Linux — getflag
# Source of truth. tools/sync_common.sh copies this into every dayNN-*/assets/.
# Flag = "B2B-D<DD>-" + first 8 hex of sha256(lower(trim(handle)) ":" DD ":" SALT)
# Must stay identical to tools/flaglib.py (see tools/test_flags.sh).

B2B_SALT="b2b-linux-2026-back-to-basics"

# Trim whitespace/CR, strip one leading @, trim again, lowercase.
b2b_normalize() {
  printf '%s' "$1" | tr -d '\r' \
    | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' \
          -e 's/^@//' -e 's/^[[:space:]]*//' \
    | tr '[:upper:]' '[:lower:]'
}

b2b_sha256() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum; else shasum -a 256; fi
}

# b2b_flag <handle> <day-number>
b2b_flag() {
  local dd norm hash
  dd=$(printf '%02d' "$((10#$2))")
  norm=$(b2b_normalize "$1")
  hash=$(printf '%s:%s:%s' "$norm" "$dd" "$B2B_SALT" | b2b_sha256 | cut -c1-8)
  printf 'B2B-D%s-%s\n' "$dd" "$hash"
}

b2b_main() {
  local dir="${B2B_DIR:-/root/.b2b}"
  local handle_file="${B2B_HANDLE_FILE:-$HOME/handle.txt}"
  local day handle out flag

  day=$(cat "$dir/day" 2>/dev/null) || { echo "getflag: this server isn't set up yet. Wait a moment and try again."; return 1; }

  if [ ! -s "$handle_file" ]; then
    echo "I don't know your Instagram handle yet. Run this first:"
    echo
    echo "    echo \"your_instagram_handle\" > ~/handle.txt"
    echo
    echo "Then run getflag again."
    return 1
  fi
  handle=$(head -n1 "$handle_file")
  if [ -z "$(b2b_normalize "$handle")" ]; then
    echo 'Your handle file is empty. Put your Instagram handle in it and try again.'
    return 1
  fi

  if ! out=$(bash "$dir/check.sh" 2>&1); then
    echo "Not solved yet."
    [ -n "$out" ] && echo "$out"
    return 1
  fi

  flag=$(b2b_flag "$handle" "$day")
  printf '\n  +----------------------------------------+\n'
  printf '  |  Day %s solved. Your flag:\n' "$day"
  printf '  |\n  |      %s\n  |\n' "$flag"
  printf '  |  DM this to @devops_with_prasanna\n'
  printf '  +----------------------------------------+\n\n'
  printf '  Made for @%s. Wrong handle? Run these two commands:\n\n' "$(b2b_normalize "$handle")"
  printf '    echo "your_instagram_handle" > ~/handle.txt\n'
  printf '    getflag\n\n'
}

# Run only when executed, not when sourced (tools/test_flags.sh sources this).
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  b2b_main "$@"
fi
