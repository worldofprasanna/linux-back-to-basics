#!/bin/bash
# Shared by the two steps' verify.sh and getflag. Exit 0 = solved. End-state checks only.
#   check.sh 1   ~/.ssh/client_prod exists (no passphrase), its public key is in deploy's
#                authorized_keys on client-prod, ssh with that key logs in (so the
#                permissions are fixed), and Ravi's key is gone
#   check.sh 2   "ssh client-prod" (no flags) resolves to client-prod's IP, port, user deploy
#                and the client_prod key, and logs in
#   check.sh     both (used by getflag)
B2B=/root/.b2b
KEY=/root/.ssh/client_prod
AK=/home/deploy/.ssh/authorized_keys
get() { sed -n "s/^$1=//p" "$B2B/expected" 2>/dev/null; }
ip=$(get ip) port=$(get port) ravi=$(get ravi)
if [ -z "$ip" ] || [ -z "$port" ] || [ -z "$ravi" ]; then
  echo 'The server is still being prepared. Wait a moment and try again.'
  exit 1
fi

# Log in non-interactively and run "true". Never touches known_hosts.
try_ssh() {
  timeout 10 ssh -o BatchMode=yes -o ConnectTimeout=4 -o StrictHostKeyChecking=no \
    -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR "$@" true </dev/null >/dev/null 2>&1
}
# Active (not commented-out) authorized_keys lines that contain this key's data.
ak_has() { grep -v '^[[:space:]]*#' "$AK" 2>/dev/null | awk -v k="$1" '{for (i = 1; i <= NF; i++) if ($i == k) f = 1} END {exit !f}'; }
# "Someone other than the owner could write it": what sshd's StrictModes refuses.
loose() { [ -n "$(find "$1" -maxdepth 0 -perm /022 2>/dev/null)" ]; }
owned_ok() { case "$(stat -c %U "$1" 2>/dev/null)" in deploy|root) return 0 ;; esac; return 1; }

step1() {
  local blob
  if [ ! -f "$KEY" ] || [ ! -f "$KEY.pub" ]; then
    echo "No key pair at ~/.ssh/client_prod yet. Our rule: one key per client, named after it."
    echo 'Create it with ssh-keygen (look at its -f option).'
    return 1
  fi
  if ! ssh-keygen -y -P '' -f "$KEY" >/dev/null 2>&1; then
    echo "Your key has a passphrase. Good habit, but Check can't type it for you."
    echo 'For this lab, remove it: ssh-keygen -p -f ~/.ssh/client_prod  (press Enter for an empty one)'
    return 1
  fi
  blob=$(awk '{print $2; exit}' "$KEY.pub")
  if [ ! -f "$AK" ]; then
    echo "deploy has no ~/.ssh/authorized_keys on client-prod any more. Open client-console and create it again."
    return 1
  fi
  if grep -q 'PRIVATE KEY' "$AK" 2>/dev/null; then
    echo "There's a PRIVATE key in deploy's authorized_keys! Never paste that anywhere."
    echo 'Remove it, and paste the line from ~/.ssh/client_prod.pub (the .pub one) instead.'
    return 1
  fi
  if ! ak_has "$blob"; then
    if grep -v '^[[:space:]]*#' "$AK" 2>/dev/null | tr -d ' \t\r\n' | grep -qF "$blob"; then
      echo "Your key is in authorized_keys, but it got split or cut. A public key must be ONE whole line."
    else
      echo "client-prod doesn't know your key yet. Its list of allowed keys is deploy's ~/.ssh/authorized_keys."
      echo 'Add the line from ~/.ssh/client_prod.pub there (use client-console).'
    fi
    return 1
  fi
  if ! try_ssh -F /dev/null -o IdentitiesOnly=yes -i "$KEY" -p "$port" "deploy@$ip"; then
    if loose /home/deploy || loose /home/deploy/.ssh || loose "$AK" \
      || ! owned_ok /home/deploy/.ssh || ! owned_ok "$AK"; then
      echo 'Your key is in authorized_keys, but client-prod still refuses it.'
      echo "Your ssh never says why. The server does: open client-console and read the end of /var/log/auth.log."
    else
      echo "ssh -i ~/.ssh/client_prod -p $port deploy@$ip still doesn't log in."
      echo "Read the newest lines of /var/log/auth.log in client-console: the server says why."
    fi
    return 1
  fi
  if ak_has "$ravi"; then
    echo "You're in! But Ravi has left, and his key still opens client-prod."
    echo "Remove his line from deploy's authorized_keys (it ends with ravi@ravi-thinkpad)."
    return 1
  fi
  return 0
}

step2() {
  local g host user p ids
  if [ ! -f /root/.ssh/config ]; then
    echo 'There is no ~/.ssh/config. Create it with a Host client-prod block.'
    return 1
  fi
  if ! g=$(ssh -G client-prod 2>&1); then
    echo "ssh can't read your ~/.ssh/config:"
    printf '%s\n' "$g" | head -n3
    return 1
  fi
  host=$(awk '$1 == "hostname" {print $2; exit}' <<<"$g")
  user=$(awk '$1 == "user" {print $2; exit}' <<<"$g")
  p=$(awk '$1 == "port" {print $2; exit}' <<<"$g")
  ids=$(awk '$1 == "identityfile" {print $2}' <<<"$g" | sed 's|^~/|/root/|')
  if ! getent ahostsv4 "$host" 2>/dev/null | awk '{print $1}' | grep -qxF "$ip"; then
    if [ "$host" = client-prod ]; then
      echo "ssh doesn't know where client-prod is. Add a Host client-prod block with a HostName line."
    else
      echo "ssh would connect client-prod to $host, but that isn't client-prod's IP. Check Meera's email."
    fi
    return 1
  fi
  if [ "$p" != "$port" ]; then
    echo "ssh would connect to port $p. Which port does client-prod listen on? (Meera's email)"
    return 1
  fi
  if [ "$user" != deploy ]; then
    echo "ssh would log in to client-prod as \"$user\", not deploy."
    echo "Run ssh -G client-prod | grep -i '^user' and look at every Host block that matches client-prod."
    return 1
  fi
  if ! grep -qxF "$KEY" <<<"$ids"; then
    echo "ssh won't use your client_prod key for client-prod. Which line tells ssh which key to use?"
    return 1
  fi
  if ! try_ssh client-prod; then
    echo "The settings look right, but ssh client-prod doesn't log in. Run it yourself and read the error."
    return 1
  fi
  return 0
}

case "${1:-all}" in
  1) step1 ;;
  2) step2 ;;
  *) step1 && step2 ;;
esac
