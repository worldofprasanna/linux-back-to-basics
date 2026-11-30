// Flag computation. Must match common/getflag.sh and tools/flaglib.py exactly
// (tools/test_flags.sh proves it).
export const SALT = "b2b-linux-2026-back-to-basics";

const trimWs = (s) => s.replace(/^[ \t\r\n]+|[ \t\r\n]+$/g, "");

export function normalize(handle) {
  let h = trimWs(String(handle));
  if (h.startsWith("@")) h = h.slice(1);
  return trimWs(h).toLowerCase();
}

export async function flag(handle, day) {
  const dd = String(Number(day)).padStart(2, "0");
  const data = new TextEncoder().encode(`${normalize(handle)}:${dd}:${SALT}`);
  const digest = new Uint8Array(await crypto.subtle.digest("SHA-256", data));
  const hex = Array.from(digest, (b) => b.toString(16).padStart(2, "0")).join("");
  return `B2B-D${dd}-${hex.slice(0, 8)}`;
}
