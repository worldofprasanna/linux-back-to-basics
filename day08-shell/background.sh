#!/bin/bash
# Day 8 — learn your shell before you get SSH access to the client's VM (Day 9).
# Ravi, who set this server up, left. He left four problems behind, one per step:
#   1. He created ~/.bash_profile (it holds CLIENT_ID). Once that file exists, a login shell
#      (SSH, bash -l) reads it and skips ~/.profile, and it never loads ~/.bashrc. So login
#      shells lose the team prompt that ~/.bashrc sets.           -> source ~/.bashrc from it
#   2. He SSHed into the client's new VM once and never wrote the IP down. It's in his shell
#      history (with timestamps), between decoy ssh commands.      -> history, HISTTIMEFORMAT,
#                                                                     HISTSIZE/HISTFILESIZE=-1
#   3. He typed `ss -tulpn` and `mkdir -p X && cd X` all day.     -> functions bak, mkcd; alias ports
#   4. The client tool clientctl v2 is in /opt/startupx/bin, which isn't on PATH, and a retired
#      v1 sits in /usr/local/bin (keep it: another team uses it).  -> PATH, in front; alias path
# Randomised per session: CLIENT_ID, the client VM IP and the decoy IPs, the history dates.
# Runs as root at session start. Idempotent: restores root's original dotfiles first.
set -u

B2B=/root/.b2b
rm -f /tmp/.b2b-ready

# Killercoda uploads the assets before/while this runs; wait for them.
for _ in $(seq 60); do
  [ -f "$B2B/getflag.sh" ] && [ -f "$B2B/check.sh" ] && [ -f "$B2B/probe.sh" ] && break
  sleep 1
done

mkdir -p "$B2B" && chmod 700 "$B2B"
install -m 755 "$B2B/getflag.sh" /usr/local/bin/getflag
chmod 755 "$B2B/check.sh"
echo 8 > "$B2B/day"

# Keep root's original ~/.bashrc once, and start every run from it.
[ -f "$B2B/bashrc.orig" ] || cp /root/.bashrc "$B2B/bashrc.orig" 2>/dev/null || : > "$B2B/bashrc.orig"
cp "$B2B/bashrc.orig" /root/.bashrc
rm -f /root/answer.txt

rand_ip() { echo "10.$((20 + RANDOM % 200)).$((1 + RANDOM % 250)).$((2 + RANDOM % 250))"; }
ips=()
while [ "${#ips[@]}" -lt 6 ]; do
  ip=$(rand_ip)
  case " ${ips[*]} " in *" $ip "*) ;; *) ips+=("$ip") ;; esac
done
client=${ips[0]} old=${ips[1]} staging=${ips[2]} monitor=${ips[3]} test1=${ips[4]} test2=${ips[5]}
client_id="cx-$(od -An -N3 -tx1 /dev/urandom | tr -d ' \n')"

# --- Step 1: the team settings in ~/.bashrc, and Ravi's ~/.bash_profile that skips them ---
cat >> /root/.bashrc <<'EOF'

# >>> StartupX team settings >>>
# Every interactive shell should look and behave the same on our servers.
PS1='\[\e[1;35m\]startupx\[\e[0m\]:\[\e[1;34m\]\w\[\e[0m\]\$ '
shopt -s histappend
# <<< StartupX team settings <<<
EOF

cat > /root/.bash_profile <<EOF
# ~/.bash_profile: Ravi's login settings for the client project.
# bash reads this file when you log in (SSH, or bash -l).
export CLIENT_ID=$client_id
export EDITOR=nano
EOF

# --- Step 2: Ravi's shell history (timestamped), with the client VM in it once ---
today=$(date +%F)
day_of() { date -d "$today -$1 days" +%F; }
at() { date -d "$(day_of "$1") $2" +%s; }   # at <days-ago> <HH:MM>
the_day=6
the_day_human=$(date -d "$(day_of $the_day)" '+%A %-d %B')
filler=(
  'ls -la' 'cd /opt/startupx' 'git pull' 'systemctl status nginx' 'df -h' 'free -m' 'uptime'
  'ss -tulpn' 'ss -tulpn' 'ss -tulpn | grep 443' 'top' 'tail -n 50 /var/log/syslog' 'docker ps'
  'journalctl -u nginx --since today' 'curl -I localhost' 'cat /etc/os-release' 'du -sh /var/log/*'
  'ps aux | grep python' 'clientctl status' '/opt/startupx/bin/clientctl status'
  '/opt/startupx/bin/clientctl status' 'mkdir -p /opt/startupx/releases/new && cd /opt/startupx/releases/new'
  'mkdir -p ~/notes/client && cd ~/notes/client' 'nano /etc/nginx/sites-enabled/default'
  'sudo apt update' 'history | grep nginx' 'clear' 'cd ~' 'ls' 'vim ~/.bash_profile'
)
tmp=$(mktemp)
for d in $(seq 1 10); do
  for _ in $(seq 13); do
    printf '%s\t%s\n' "$(at "$d" "$((9 + RANDOM % 13)):$((RANDOM % 60))")" "${filler[RANDOM % ${#filler[@]}]}"
  done
done >> "$tmp"
{
  # The old client VM, until it was deleted on the_day.
  for d in 10 9 8 7; do printf '%s\tssh deploy@%s\n' "$(at "$d" "10:$((10 + RANDOM % 40))")" "$old"; done
  printf '%s\tssh deploy@%s\n' "$(at "$the_day" "10:1$((RANDOM % 10))")" "$old"
  # Staging, all the time.
  for d in 9 7 6 5 3 2 1; do printf '%s\tssh deploy@%s\n' "$(at "$d" "15:$((10 + RANDOM % 40))")" "$staging"; done
  printf '%s\tssh deploy@%s\n' "$(at "$the_day" "21:4$((RANDOM % 10))")" "$staging"
  # The answer: the new client VM, about 7 PM on the_day. Only once.
  printf '%s\tssh deploy@%s\n' "$(at "$the_day" "19:0$((RANDOM % 10))")" "$client"
  # One-off decoys, one of them also at about 7 PM (but on another day).
  printf '%s\tssh deploy@%s\n' "$(at $((the_day + 1)) "19:0$((RANDOM % 10))")" "$monitor"
  printf '%s\tssh deploy@%s\n' "$(at 4 "11:2$((RANDOM % 10))")" "$test1"
  printf '%s\tssh deploy@%s\n' "$(at 2 "18:5$((RANDOM % 10))")" "$test2"
  printf '%s\tping -c 3 %s\n' "$(at "$the_day" "18:59")" "$client"
} >> "$tmp"
sort -n "$tmp" | while IFS=$'\t' read -r ts cmd; do printf '#%s\n%s\n' "$ts" "$cmd"; done > /root/.bash_history
rm -f "$tmp"
chmod 600 /root/.bash_history

cat > /root/handover-ravi.txt <<EOF
Handover from Ravi (my last day)

1. Shell: I made ~/.bash_profile for the client project. Since then my
   SSH logins look different from my other terminals, and I never found out why.

2. The client's VM: on $the_day_human they deleted the old VM and gave us a
   new one. I logged in to the new one that evening, at about 7 PM. I never
   wrote its IP down, sorry! It's in my shell history somewhere.

3. Tools: clientctl v2 is in /opt/startupx/bin/. I always typed the full path.
   The old v1 in /usr/local/bin is retired, but the billing team's cron jobs
   still use it, so please don't delete it.

- Ravi
EOF

# --- Step 4: clientctl v2 (off PATH) and the retired v1 (on PATH) ---
mkdir -p /opt/startupx/bin
cat > /opt/startupx/bin/clientctl <<'EOF'
#!/bin/bash
# clientctl v2: StartupX's tool for the client project.
echo "clientctl v2"
echo "  client project : ${CLIENT_ID:-NOT SET (is ~/.bash_profile loaded?)}"
echo "  client VM      : ssh access opens on Day 9"
EOF
cat > /usr/local/bin/clientctl <<'EOF'
#!/bin/bash
# clientctl v1: retired. Kept for the billing team's cron jobs.
echo "clientctl v1: this version is retired and can't talk to the client project." >&2
echo "Use clientctl v2." >&2
exit 1
EOF
chmod 755 /opt/startupx/bin/clientctl /usr/local/bin/clientctl

printf 'client_ip=%s\nclient_id=%s\n' "$client" "$client_id" > "$B2B/expected"
chmod 600 "$B2B/expected"

touch /tmp/.b2b-ready
