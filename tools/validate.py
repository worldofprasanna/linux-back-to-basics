#!/usr/bin/env python3
"""Validate flags.

  validate.py <handle> <day> <flag>   -> prints VALID or INVALID (exit 0/1)
  validate.py --file submissions.csv  -> marks every row, lists invalid ones
"""
import csv
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from flaglib import flag as expected_flag  # noqa: E402


def is_valid(handle: str, day, flag: str) -> bool:
    try:
        expected = expected_flag(handle, int(day))
    except (TypeError, ValueError):
        return False
    return bool(handle.strip()) and flag.strip().lower() == expected.lower()


def validate_file(path: str) -> int:
    bad = 0
    with open(path, newline="", encoding="utf-8") as f:
        for n, row in enumerate(csv.DictReader(f), start=2):
            ok = is_valid(row["handle"], row["day"], row["flag"])
            print(f"line {n}: {row['handle']} day {row['day']}: {'VALID' if ok else 'INVALID'}")
            bad += not ok
    print(f"\n{bad} invalid row(s)")
    return 1 if bad else 0


def main(argv: list[str]) -> int:
    if len(argv) == 2 and argv[0] == "--file":
        return validate_file(argv[1])
    if len(argv) == 3 and argv[0] != "--file":
        ok = is_valid(argv[0], argv[1], argv[2])
        print("VALID" if ok else "INVALID")
        return 0 if ok else 1
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
