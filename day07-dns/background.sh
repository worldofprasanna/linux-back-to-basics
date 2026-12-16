#!/bin/bash
# Day 7 — PayKaro, StartupX's payment gateway, moved to new servers last night and updated
# its DNS. Two things on this server are stuck in the past, both left by Ravi during an
# outage back in June:
#   1. /etc/hosts pins the gateway's OLD address. Linux reads /etc/hosts before it asks DNS,
#      so curl still goes to the old (now unreachable) IP.               -> step 1
#   2. /etc/resolv.conf sends every DNS question to a "backup" DNS server that has since
#      been switched off, so dig can't reach any DNS server at all. StartupX's real DNS
#      server (dnsmasq) runs on this box, on a random IP.                 -> step 2
# The learner fixes the pin with the new IP from PayKaro's email (step 1), then deletes the
# pin, finds the dnsmasq address and points resolv.conf at it (step 2).
#
# Simulated on this VM: the new gateway is a tiny web server on a random IP added to lo.
# dnsmasq answers api.paykaro.in with that IP (standing in for PayKaro's own DNS) and
# forwards every other name to the VM's normal resolver. The old gateway IP and the dead DNS
# server get "unreachable" routes so curl and dig fail fast instead of hanging.
# Runs as root at session start. Idempotent.
set -u

B2B=/root/.b2b
HOST=api.paykaro.in
UNIT=startupx-lab-paykaro
DNSMASQ_CONF=/etc/dnsmasq.d/startupx.conf
LAB_CONF=/etc/dnsmasq.d/zz-lab-paykaro.conf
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

# Undo an earlier run of this script (and restore working DNS so apt can run).
if [ -f "$B2B/expected" ]; then
  for key in old new dns dead; do
    ip_prev=$(sed -n "s/^$key=//p" "$B2B/expected")
    [ -z "$ip_prev" ] && continue
    ip route del unreachable "$ip_prev/32" 2>/dev/null
    ip addr del "$ip_prev/32" dev lo 2>/dev/null
  done
  [ -f "$B2B/resolv.conf.orig" ] && cat "$B2B/resolv.conf.orig" > /etc/resolv.conf
fi
systemctl stop "$UNIT" 2>/dev/null
systemctl reset-failed "$UNIT" 2>/dev/null
pkill -f "$B2B/gateway.py" 2>/dev/null

# Addresses: different networks, different every session.
if (( RANDOM % 2 )); then old_net=203.0.113; new_net=198.51.100; else old_net=198.51.100; new_net=203.0.113; fi
old="$old_net.$((RANDOM % 200 + 20))"
new="$new_net.$((RANDOM % 200 + 20))"
dns="10.$((RANDOM % 200 + 20)).$((RANDOM % 250 + 1)).53"
dead="192.168.$((RANDOM % 250 + 1)).$((RANDOM % 200 + 20))"
token=$(head -c 6 /dev/urandom | od -An -tx1 | tr -d ' \n')

ip addr add "$new/32" dev lo 2>/dev/null   # the new gateway lives on this VM
ip addr add "$dns/32" dev lo 2>/dev/null   # so does StartupX's DNS server

# StartupX's DNS server. Written before dnsmasq is installed, so the package's own start
# already uses it. bind-interfaces + listen-address: only our IP, never the systemd-resolved
# stub's 127.0.0.53. no-hosts: answer from DNS data only, never from /etc/hosts.
upstream=127.0.0.53
if ! systemctl is-active --quiet systemd-resolved 2>/dev/null; then
  upstream=$(awk '/^nameserver/ {print $2; exit}' /etc/resolv.conf 2>/dev/null)
fi
mkdir -p /etc/dnsmasq.d
cat > "$DNSMASQ_CONF" <<EOF
# StartupX internal DNS server (dnsmasq). Every server should ask this one.
listen-address=$dns
bind-interfaces
no-hosts
no-resolv
server=${upstream:-1.1.1.1}
cache-size=1000
EOF
cat > "$LAB_CONF" <<EOF
# Lab only: stands in for PayKaro's own DNS servers on the internet.
local=/paykaro.in/
host-record=$HOST,$new
EOF

# dig ships with Ubuntu server images; dnsmasq usually doesn't. Install while DNS still works.
pkgs=()
command -v dig >/dev/null 2>&1 || pkgs+=(bind9-dnsutils)
command -v dnsmasq >/dev/null 2>&1 || pkgs+=(dnsmasq)
if [ "${#pkgs[@]}" -gt 0 ]; then
  timeout 120 apt-get update -qq >/dev/null 2>&1
  DEBIAN_FRONTEND=noninteractive timeout 120 apt-get install -y -qq "${pkgs[@]}" >/dev/null 2>&1
fi

gateway_dns=-
if command -v dnsmasq >/dev/null 2>&1; then
  systemctl enable --quiet dnsmasq 2>/dev/null
  systemctl restart dnsmasq 2>/dev/null
else
  # No dnsmasq (apt failed): gateway.py answers for PayKaro on the same IP instead.
  echo "day07: WARNING: dnsmasq is not installed; using gateway.py's DNS" >&2
  gateway_dns=$dns
fi

if [ -d /run/systemd/system ] && command -v systemd-run >/dev/null 2>&1; then
  systemd-run --quiet --unit="$UNIT" -p Restart=always -p RestartSec=1 \
    /usr/bin/python3 "$B2B/gateway.py" "$HOST" "$new" "$gateway_dns" "$token"
else
  setsid -f /usr/bin/python3 "$B2B/gateway.py" "$HOST" "$new" "$gateway_dns" "$token" >/dev/null 2>&1 < /dev/null
fi
for _ in $(seq 20); do
  curl -s --max-time 1 "http://$new/health" | grep -q "$token" && \
    [ "$(dig +short +time=1 +tries=1 "@$dns" "$HOST" A 2>/dev/null | tail -n1)" = "$new" ] && break
  sleep 0.5
done
[ "$(dig +short +time=2 +tries=1 "@$dns" "$HOST" A 2>/dev/null | tail -n1)" = "$new" ] \
  || echo "day07: WARNING: dig @$dns $HOST does not return $new" >&2

# Programs must find names through /etc/resolv.conf, like on any server. Ubuntu may route
# them to systemd-resolved instead (nss "resolve"), which would ignore resolv.conf.
sed -i -E '/^hosts:/ s/[[:space:]]+resolve([[:space:]]+\[[^]]*\])?//' /etc/nsswitch.conf

# The old servers are switched off: connections fail straight away.
ip route replace unreachable "$old/32"
ip route replace unreachable "$dead/32"

# The dead resolver. Keep the original to undo on a re-run. A real file, not the stub symlink.
[ -f "$B2B/resolv.conf.orig" ] || cat /etc/resolv.conf > "$B2B/resolv.conf.orig" 2>/dev/null
[ -L /etc/resolv.conf ] && rm -f /etc/resolv.conf
cat > /etc/resolv.conf <<EOF
# Our DNS was flaky during the June outage, so I pointed this server at the backup one.
# TEMPORARY, switch back later! (ravi, 12 Jun 2026)
nameserver $dead
options timeout:2 attempts:1
EOF

# The stale pin. Rewrite in place (cat >) so it also works where /etc/hosts is a bind mount.
hosts=$(grep -v -e 'paykaro' -e 'PayKaro' -e 'TEMPORARY, remove later' /etc/hosts)
{
  printf '%s\n\n' "$hosts"
  echo "# PayKaro payment gateway. DNS was flaky during the June outage, so I pinned it here."
  echo "# TEMPORARY, remove later! (ravi, 12 Jun 2026)"
  printf '%s\t%s\n' "$old" "$HOST"
} | cat -s > /etc/hosts.b2b && cat /etc/hosts.b2b > /etc/hosts && rm -f /etc/hosts.b2b

# PayKaro's migration email, with the new IP (step 1 needs it: DNS is broken until step 2).
cat > /root/paykaro-email.txt <<EOF
From:    PayKaro Merchant Support <support@paykaro.in>
To:      tech@startupx.in
Subject: Migration complete: api.paykaro.in has moved

Hi StartupX team,

Last night we moved api.paykaro.in to our new data centre.

  Old IP (switched off): $old
  New IP:                $new

DNS is already updated, so no action is needed on your side.
If your firewall only allows certain IPs, please add the new one.

Thanks,
PayKaro Merchant Support
EOF

printf 'host=%s\nold=%s\nnew=%s\ndns=%s\ndead=%s\ntoken=%s\n' \
  "$HOST" "$old" "$new" "$dns" "$dead" "$token" > "$B2B/expected"
chmod 600 "$B2B/expected"

touch /tmp/.b2b-ready
