#!/bin/bash
# Day 7 — PayKaro, StartupX's payment gateway, moved to new servers last night and updated
# its DNS. But months ago someone pinned the gateway's OLD address in /etc/hosts, and Linux
# reads /etc/hosts before it asks DNS. So curl still goes to the old (now unreachable) IP.
# The learner reads /etc/hosts, asks DNS with dig (which never reads /etc/hosts), and
# corrects the pinned line.
#
# Simulated on this VM: the new gateway is a tiny web server on a random IP added to lo, and
# PayKaro's DNS is a tiny DNS server that systemd-resolved uses for paykaro.in only. The old
# IP gets an "unreachable" route so curl fails fast instead of hanging.
# Runs as root at session start. Idempotent.
set -u

B2B=/root/.b2b
HOST=api.paykaro.in
ZONE=paykaro.in
DNS_IP=127.0.0.153
UNIT=startupx-lab-paykaro
RESOLVED_CONF=/etc/systemd/resolved.conf.d/startupx-partners.conf
rm -f /tmp/.b2b-ready

# Killercoda uploads the assets before/while this runs; wait for them.
for _ in $(seq 60); do
  [ -f "$B2B/getflag.sh" ] && [ -f "$B2B/check.sh" ] && [ -f "$B2B/gateway.py" ] && break
  sleep 1
done

mkdir -p "$B2B" && chmod 700 "$B2B"
install -m 755 "$B2B/getflag.sh" /usr/local/bin/getflag
chmod 755 "$B2B/check.sh"
echo 7 > "$B2B/day"

# dig ships with Ubuntu server images; install it only if this one lacks it.
if ! command -v dig >/dev/null 2>&1; then
  timeout 120 apt-get update -qq >/dev/null 2>&1
  DEBIAN_FRONTEND=noninteractive timeout 120 apt-get install -y -qq bind9-dnsutils >/dev/null 2>&1
fi

# Undo an earlier run of this script.
if [ -f "$B2B/expected" ]; then
  prev_old=$(sed -n 's/^old=//p' "$B2B/expected")
  prev_new=$(sed -n 's/^new=//p' "$B2B/expected")
  [ -n "$prev_old" ] && ip route del unreachable "$prev_old/32" 2>/dev/null
  [ -n "$prev_new" ] && ip addr del "$prev_new/32" dev lo 2>/dev/null
fi
systemctl stop "$UNIT" 2>/dev/null
systemctl reset-failed "$UNIT" 2>/dev/null
pkill -f "$B2B/gateway.py" 2>/dev/null

# Old and new addresses: different networks, different every session.
if (( RANDOM % 2 )); then old_net=203.0.113; new_net=198.51.100; else old_net=198.51.100; new_net=203.0.113; fi
old="$old_net.$((RANDOM % 200 + 20))"
new="$new_net.$((RANDOM % 200 + 20))"
token=$(head -c 6 /dev/urandom | od -An -tx1 | tr -d ' \n')

# The old servers are switched off: connections fail straight away ("No route to host").
ip route replace unreachable "$old/32"
# The new gateway lives on this VM.
ip addr add "$new/32" dev lo 2>/dev/null

if [ -d /run/systemd/system ] && command -v systemd-run >/dev/null 2>&1; then
  systemd-run --quiet --unit="$UNIT" -p Restart=always -p RestartSec=1 \
    /usr/bin/python3 "$B2B/gateway.py" "$HOST" "$new" "$DNS_IP" "$token"
else
  setsid -f /usr/bin/python3 "$B2B/gateway.py" "$HOST" "$new" "$DNS_IP" "$token" >/dev/null 2>&1 < /dev/null
fi
for _ in $(seq 20); do
  curl -s --max-time 1 "http://$new/health" | grep -q "$token" && break
  sleep 0.5
done

# Send paykaro.in lookups to PayKaro's DNS. Plain `dig` asks the systemd-resolved stub
# (127.0.0.53), which by default also answers from /etc/hosts; turn that off so dig shows
# what DNS really says, the way it does on any server without the stub.
dns_ok() { [ "$(dig +short +time=2 +tries=1 "$HOST" A 2>/dev/null | tail -n1)" = "$new" ]; }
if systemctl is-active --quiet systemd-resolved 2>/dev/null; then
  want=$(printf '[Resolve]\nDNS=%s\nDomains=~%s\nReadEtcHosts=no' "$DNS_IP" "$ZONE")
  if [ "$(cat "$RESOLVED_CONF" 2>/dev/null)" != "$want" ]; then
    mkdir -p "$(dirname "$RESOLVED_CONF")"
    printf '%s\n' "$want" > "$RESOLVED_CONF"
    systemctl restart systemd-resolved
    sleep 1
  fi
fi
# No systemd-resolved, or /etc/resolv.conf doesn't use its stub: list PayKaro's DNS first.
# It refuses every other name, so other lookups fall through to the next nameserver.
if ! dns_ok && ! grep -q "^nameserver $DNS_IP\$" /etc/resolv.conf 2>/dev/null; then
  conf=$(grep -v "^nameserver $DNS_IP\$" /etc/resolv.conf 2>/dev/null)
  [ -L /etc/resolv.conf ] && rm -f /etc/resolv.conf
  printf 'nameserver %s\n%s\n' "$DNS_IP" "$conf" > /etc/resolv.conf
fi
dns_ok || echo "day07: WARNING: dig $HOST does not return $new" >&2

# The stale pin. Rewrite in place (cat >) so it also works where /etc/hosts is a bind mount.
hosts=$(grep -v -e 'paykaro' -e 'PayKaro' -e 'TEMPORARY, remove later' /etc/hosts)
{
  printf '%s\n\n' "$hosts"
  echo "# PayKaro payment gateway. Their DNS was flaky during the June outage, so I pinned it here."
  echo "# TEMPORARY, remove later! (ravi, 12 Jun 2026)"
  printf '%s\t%s\n' "$old" "$HOST"
} | cat -s > /etc/hosts.b2b && cat /etc/hosts.b2b > /etc/hosts && rm -f /etc/hosts.b2b

printf 'host=%s\nold=%s\nnew=%s\ntoken=%s\n' "$HOST" "$old" "$new" "$token" > "$B2B/expected"
chmod 600 "$B2B/expected"

touch /tmp/.b2b-ready
