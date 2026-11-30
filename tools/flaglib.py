"""Flag computation. Must match common/getflag.sh exactly (see test_flags.sh)."""
import hashlib

SALT = "b2b-linux-2026-back-to-basics"
_WS = " \t\r\n"


def normalize(handle: str) -> str:
    h = handle.strip(_WS)
    if h.startswith("@"):
        h = h[1:]
    return h.strip(_WS).lower()


def flag(handle: str, day: int) -> str:
    dd = f"{int(day):02d}"
    digest = hashlib.sha256(f"{normalize(handle)}:{dd}:{SALT}".encode()).hexdigest()
    return f"B2B-D{dd}-{digest[:8]}"
