#!/bin/bash
# Day 9 — StartupX gets SSH access to its client's VM, "client-prod" (FreshKart).
# Passwords are switched off there: keys only. Ravi had the only key, and he has left.
#   1. The learner makes a key pair (~/.ssh/client_prod) and, through a one-time "web
#      console" (client-console = su - deploy), adds the public key to deploy's
#      ~/.ssh/authorized_keys and removes Ravi's. Ravi left ~/.ssh 777 and authorized_keys
#      666, so sshd (StrictModes) refuses the key until the learner reads the client's
#      /var/log/auth.log and fixes the permissions (chmod 700 / 600).        -> step 1
#   2. "ssh client-prod" must just work: a Host block in ~/.ssh/config with HostName, Port,
#      User and IdentityFile. Ravi's config starts with "Host * / User ravi", and ssh keeps
#      the first value it finds, so a correct block below it still logs in as ravi.   -> step 2
#
# Simulated on this VM (there is no plain two-node Ubuntu image on Killercoda): client-prod
# is a second sshd on a random IP (added to lo) and a random port, with its own config:
# keys only, AllowUsers deploy, StrictModes yes. It logs to /var/log/auth.log (-E), which
# deploy can read (group adm, like an Ubuntu admin user).
# Randomised per session: client-prod's IP and port, Ravi's key, the staging decoy IP.
# Runs as root at session start. Idempotent.
set -u

B2B=/root/.b2b
CP=$B2B/client-prod              # client-prod's sshd: config, host key, pid
UNIT=startupx-lab-client-prod
AUTHLOG=/var/log/auth.log
DHOME=/home/deploy
rm -f /tmp/.b2b-ready

# Killercoda uploads the assets before/while this runs; wait for them.
for _ in $(seq 60); do
  [ -f "$B2B/getflag.sh" ] && [ -f "$B2B/check.sh" ] && break
  sleep 1
done

mkdir -p "$B2B" && chmod 700 "$B2B"
install -m 755 "$B2B/getflag.sh" /usr/local/bin/getflag
chmod 755 "$B2B/check.sh"
echo 9 > "$B2B/day"

# Undo an earlier run of this script.
systemctl stop "$UNIT" 2>/dev/null
systemctl reset-failed "$UNIT" 2>/dev/null
[ -f "$CP/sshd.pid" ] && kill "$(cat "$CP/sshd.pid")" 2>/dev/null
if [ -f "$B2B/expected" ]; then
  ip_prev=$(sed -n 's/^ip=//p' "$B2B/expected")
  [ -n "$ip_prev" ] && ip addr del "$ip_prev/32" dev lo 2>/dev/null
fi
rm -f /root/.ssh/client_prod /root/.ssh/client_prod.pub

# sshd and ssh-keygen ship with Ubuntu server images; install them if this one hasn't.
if [ ! -x /usr/sbin/sshd ] || ! command -v ssh-keygen >/dev/null 2>&1; then
  timeout 120 apt-get update -qq >/dev/null 2>&1
  DEBIAN_FRONTEND=noninteractive timeout 120 apt-get install -y -qq openssh-server openssh-client >/dev/null 2>&1
fi

# client-prod's address: a random 10.x IP and a random port above 2000 that is free.
rand_ip() { echo "10.$((20 + RANDOM % 200)).$((1 + RANDOM % 250)).$((2 + RANDOM % 250))"; }
ip=$(rand_ip)
staging=$(rand_ip)
while [ "$staging" = "$ip" ]; do staging=$(rand_ip); done
for _ in $(seq 20); do
  port=$((2200 + RANDOM % 700))
  ss -Hltn "sport = :$port" 2>/dev/null | grep -q . || break
done
ip addr add "$ip/32" dev lo 2>/dev/null

# --- client-prod's side: the deploy user, Ravi's key, Ravi's permission "fix" ---
id deploy >/dev/null 2>&1 || useradd -m -s /bin/bash deploy
usermod -p '*' deploy        # no password at all (not "locked"): keys are the only way in
usermod -aG adm deploy       # adm can read /var/log/auth.log, as on any Ubuntu server
chmod 750 "$DHOME"
cp /etc/skel/.bashrc "$DHOME/.bashrc"
cat >> "$DHOME/.bashrc" <<'EOF'

# >>> FreshKart client-prod >>>
PS1='\[\e[1;33m\]deploy@client-prod\[\e[0m\]:\[\e[1;34m\]\w\[\e[0m\]\$ '
# <<< FreshKart client-prod <<<
EOF
chown deploy:deploy "$DHOME/.bashrc"

rm -rf "$DHOME/.ssh" "$CP"
mkdir -p "$DHOME/.ssh" "$CP"
chmod 700 "$CP"
ssh-keygen -q -t ed25519 -N '' -C 'ravi@ravi-thinkpad' -f "$CP/ravi" >/dev/null
ravi_key=$(cat "$CP/ravi.pub")
rm -f "$CP/ravi" "$CP/ravi.pub"     # Ravi took his private key with him
cat > "$DHOME/.ssh/authorized_keys" <<EOF
# client-prod: public keys allowed to log in as deploy. One key per line.
# ravi: ssh kept saying "Permission denied", so I opened up .ssh for everyone. Should work now.
$ravi_key
EOF
chown -R deploy:deploy "$DHOME/.ssh"
# "ssh kept saying Permission denied, so I opened it up" (Ravi). sshd now trusts none of it.
chmod 777 "$DHOME/.ssh"
chmod 666 "$DHOME/.ssh/authorized_keys"

cat > "$DHOME/README.txt" <<'EOF'
Welcome to client-prod, FreshKart's production VM.
Logins: SSH keys only. Passwords are switched off.
Questions: meera@freshkart.in (IT admin)
EOF
chown deploy:deploy "$DHOME/README.txt"

# client-prod's sshd: keys only, only deploy, and strict about file permissions.
ssh-keygen -q -t ed25519 -N '' -C client-prod -f "$CP/ssh_host_ed25519_key" >/dev/null
cat > "$CP/sshd_config" <<EOF
# client-prod (FreshKart) SSH server.
ListenAddress $ip:$port
HostKey $CP/ssh_host_ed25519_key
PidFile $CP/sshd.pid
AllowUsers deploy
PermitRootLogin no
PubkeyAuthentication yes
AuthorizedKeysFile .ssh/authorized_keys
PasswordAuthentication no
KbdInteractiveAuthentication no
StrictModes yes
UsePAM yes
PrintMotd no
LogLevel INFO
EOF

[ -e "$AUTHLOG" ] || install -m 640 -o root -g adm /dev/null "$AUTHLOG"
mkdir -p /run/sshd && chmod 755 /run/sshd

if ! /usr/sbin/sshd -t -f "$CP/sshd_config"; then
  echo "day09: WARNING: client-prod's sshd_config does not pass sshd -t" >&2
fi
if [ -d /run/systemd/system ] && command -v systemd-run >/dev/null 2>&1; then
  systemd-run --quiet --unit="$UNIT" -p Restart=always -p RestartSec=1 \
    /usr/sbin/sshd -D -f "$CP/sshd_config" -E "$AUTHLOG"
else
  /usr/sbin/sshd -f "$CP/sshd_config" -E "$AUTHLOG"
fi
for _ in $(seq 20); do
  ss -Hltn "sport = :$port" 2>/dev/null | grep -q . && break
  sleep 0.5
done
ss -Hltn "sport = :$port" 2>/dev/null | grep -q . \
  || echo "day09: WARNING: client-prod's sshd is not listening on $ip:$port" >&2

# FreshKart's "web console": a shell on client-prod as deploy, for adding the first key.
cat > /usr/local/bin/client-console <<'EOF'
#!/bin/bash
# FreshKart web console: a shell on client-prod as the deploy user (simulated).
if [ "$(id -u)" -ne 0 ]; then
  echo "client-console: run it from the StartupX ops box (as root), not from inside client-prod."
  exit 1
fi
printf '\n  ===== FreshKart web console: client-prod =====\n'
printf '  You are logged in as deploy. Type  exit  to go back to the StartupX ops box.\n\n'
cd /home/deploy || exit 1
exec su - deploy
EOF
chmod 755 /usr/local/bin/client-console

# --- The StartupX ops box (this terminal): Ravi's ssh settings, Meera's email ---
mkdir -p /root/.ssh && chmod 700 /root/.ssh
[ -f "$B2B/ssh_config.orig" ] || cp /root/.ssh/config "$B2B/ssh_config.orig" 2>/dev/null \
  || : > "$B2B/ssh_config.orig"
{
  cat <<EOF
# Ravi's ssh shortcuts: type "ssh staging" instead of the whole ssh command.

# My username on every server
Host *
    User ravi
    ServerAliveInterval 60

Host staging
    HostName $staging
EOF
  if [ -s "$B2B/ssh_config.orig" ]; then echo; cat "$B2B/ssh_config.orig"; fi
} > /root/.ssh/config
chmod 600 /root/.ssh/config
[ -f /root/.ssh/known_hosts ] && ssh-keygen -R "[$ip]:$port" -f /root/.ssh/known_hosts >/dev/null 2>&1

cat > /root/client-access.txt <<EOF
From:    Meera <meera@freshkart.in>  (IT admin, FreshKart)
To:      tech@startupx.in
Subject: Your access to client-prod

Hi StartupX team,

Here are the details for our production VM, client-prod:

  IP:    $ip
  Port:  $port   (not 22)
  User:  deploy

Password login is switched off. SSH keys only.

To add your key the first time, use our web console. On your ops box, run:

    client-console

It opens a shell on client-prod as deploy. Type exit to leave it.

Ravi has left StartupX, so please remove his key while you are in there.
Ravi set up deploy's .ssh folder himself before he left.

Thanks,
Meera
EOF

printf 'ip=%s\nport=%s\nravi=%s\n' "$ip" "$port" "$(awk '{print $2}' <<<"$ravi_key")" > "$B2B/expected"
chmod 600 "$B2B/expected"

touch /tmp/.b2b-ready
