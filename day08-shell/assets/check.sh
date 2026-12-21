#!/bin/bash
# shellcheck disable=SC2016,SC2028  # messages show literal $1, $PATH, \n for the learner to type
# Shared by the four steps' verify.sh and getflag. Exit 0 = solved. End-state checks only.
# Every check starts fresh shells the way the learner will meet them on the client VM:
#   login   a login shell, like an SSH session (bash -l): reads /etc/profile, ~/.bash_profile
#   inner   a new shell started from inside that login shell (bash, tmux): reads ~/.bashrc
#           and inherits exported variables from the login shell
# Both get a clean environment, so only what is saved in the startup files counts.
#   check.sh 1   login shells load ~/.bashrc (team prompt) and keep CLIENT_ID
#   check.sh 2   ~/answer.txt = the client VM's IP; new shells keep unlimited history with timestamps
#   check.sh 3   functions bak and mkcd, and alias ports (ss: listening + processes), in both shells
#   check.sh 4   clientctl runs v2 from /opt/startupx/bin in both shells (v1 still there), and
#                alias path prints PATH one folder per line
#   check.sh     all four (used by getflag)
B2B=/root/.b2b
client_ip=$(sed -n 's/^client_ip=//p' "$B2B/expected" 2>/dev/null)
client_id=$(sed -n 's/^client_id=//p' "$B2B/expected" 2>/dev/null)
if [ -z "$client_ip" ] || [ -z "$client_id" ]; then
  echo 'The server is still being prepared. Wait a moment and try again.'
  exit 1
fi

SSH_PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
fresh() {  # fresh login|inner: run probe.sh there, print its output
  local cmd=". $B2B/probe.sh"
  [ "$1" = inner ] && cmd="/bin/bash -ic '. $B2B/probe.sh'"
  # setsid: no controlling terminal. Run from a terminal (getflag), timeout puts the shell in a
  # background process group, and an interactive bash there stops itself (SIGTTIN) and ignores
  # timeout's SIGTERM, so it hung forever. -k: SIGKILL anything that still doesn't exit.
  (cd /root && timeout -k 1 5 setsid env -i HOME=/root USER=root LOGNAME=root SHELL=/bin/bash TERM=xterm \
    PATH="$SSH_PATH" bash -lic "$cmd" </dev/null 2>/dev/null)
}
login=$(fresh login)
inner=$(fresh inner)
get() { printf '%s\n' "$2" | sed -n "s/^$1=//p" | tail -n1; }
L() { get "$1" "$login"; }
I() { get "$1" "$inner"; }

started() {
  if [ "$(L END)" != yes ] || [ "$(I END)" != yes ]; then
    echo "A new shell didn't finish starting (it hung or crashed)."
    echo 'Does ~/.bashrc load ~/.bash_profile, which loads ~/.bashrc again, forever? Only .bash_profile should load .bashrc.'
    echo 'Open a new shell with: bash -l   and read the errors.'
    return 1
  fi
}

step1() {
  started || return 1
  case $(L PS1) in
    *startupx*) ;;
    *)
      echo 'A login shell (what SSH gives you) still has the plain prompt: it never loads ~/.bashrc.'
      echo 'Compare: run bash, then exit, then run bash -l. Which file does a login shell read?'
      return 1 ;;
  esac
  if [ "$(L CID)" != "$client_id" ]; then
    echo "CLIENT_ID is missing in login shells. It should still be $client_id: keep Ravi's export line."
    return 1
  fi
  case $(I PS1) in
    *startupx*) ;;
    *) echo 'A normal (non-login) shell lost the startupx prompt. Did ~/.bashrc change? It should still set PS1.'; return 1 ;;
  esac
}

step2() {
  started || return 1
  if [ ! -s /root/answer.txt ]; then
    echo "Write the client VM's IP into ~/answer.txt, e.g.: echo 10.1.2.3 > ~/answer.txt"
    return 1
  fi
  local found
  found=$(grep -Eo '([0-9]{1,3}\.){3}[0-9]{1,3}' /root/answer.txt | sort -u)
  if [ "$found" != "$client_ip" ]; then
    if [ -z "$found" ]; then
      echo "Your answer.txt doesn't contain an IP address."
    elif [ "$(printf '%s\n' "$found" | wc -l)" -gt 1 ]; then
      echo 'Your answer.txt has more than one IP in it. Put only the client VM'"'"'s IP there.'
    else
      echo "$found isn't the client's new VM. Ravi used several servers: check the date AND the time."
      echo 'history only shows times when HISTTIMEFORMAT is set.'
    fi
    return 1
  fi
  if [ -z "$(L HTF)" ] || [ -z "$(I HTF)" ]; then
    echo "Right IP! Now make history show the date and time in every new shell:"
    echo 'save HISTTIMEFORMAT in a startup file (setting it in this shell only lasts until you exit).'
    return 1
  fi
  local where v
  for where in login inner; do
    for v in HS HFS; do
      case $(get "$v" "${!where}") in
        -[0-9]*) ;;
        *)
          echo "History is still limited: in a new shell HISTSIZE=$(get HS "${!where}") and HISTFILESIZE=$(get HFS "${!where}")."
          echo 'Set both to -1 (no limit) in your startup file. Ubuntu'"'"'s ~/.bashrc already sets them to 1000 and 2000: change those lines, or set yours after them.'
          return 1 ;;
      esac
    done
  done
}

# ports must be ss, showing listening sockets (-l / --listening) and their processes (-p / --processes).
ports_ok() {
  local cmd=${1#alias ports=} t l='' p=''
  cmd=${cmd#\'} cmd=${cmd%\'}
  set -f
  # shellcheck disable=SC2086  # split the alias into words on purpose
  set -- $cmd
  set +f
  [ "${1-}" = ss ] || return 1
  shift
  for t in "$@"; do
    case $t in
      --listening) l=1 ;;
      --processes) p=1 ;;
      --*) ;;
      -*) [[ $t == *l* ]] && l=1; [[ $t == *p* ]] && p=1 ;;
    esac
  done
  [ -n "$l" ] && [ -n "$p" ]
}

# bak <file> must leave an identical copy next to the file, named file + .bak + today's date.
bak_ok() {
  local out=$1 shell=$2 today new f
  today=$(get TODAY "$out")
  case $(get BAK_TYPE "$out") in
    function) ;;
    alias) echo 'bak is an alias, but it needs the file name twice (copy from it, copy to it + .bak). Make bak a function.'; return 1 ;;
    file) echo 'bak is a script. That works, but the challenge asks for a function, saved in a startup file.'; return 1 ;;
    *) echo "The function bak is missing in $shell. Save it in the startup file that this kind of shell reads."; return 1 ;;
  esac
  if [ "$(get BAK_ORIG "$out")" != yes ]; then
    echo 'bak changed or removed the original file. It must only make a copy (cp, not mv).'
    return 1
  fi
  new=$(get BAK_NEW "$out")
  if [ -z "$new" ]; then
    if [ -n "$(get BAK_STRAY "$out")" ]; then
      echo 'bak /some/folder/app.conf put the copy in the folder you were in, not next to the file. Use "$1" as it is: "$1.bak..."'
    else
      echo 'bak app.conf made no copy of app.conf next to it. Try it: bak ~/handover-ravi.txt; ls ~'
    fi
    return 1
  fi
  IFS=/ read -ra new <<< "$new"
  for f in "${new[@]}"; do
    [[ $f == app.conf* && $f == *.bak* ]] || continue
    [[ $f == *"$today"* || $f == *"${today//-/}"* ]] && return 0
  done
  echo "bak made a copy called ${new[0]}, but the name should be the file name + .bak + today's date, like app.conf.bak.$today"
  echo 'date +%F prints today'"'"'s date. Use it inside the name with $(date +%F).'
  return 1
}

step3() {
  started || return 1
  local where shell
  for where in login inner; do
    if [ "$where" = login ]; then shell='a login shell (bash -l, like SSH)'; else shell='a normal shell (bash)'; fi
    if [ "$(get PORTS_TYPE "${!where}")" != alias ]; then
      if [ -n "$(get PORTS_TYPE "${!where}")" ]; then
        echo "ports exists in $shell, but it's a $(get PORTS_TYPE "${!where}"), not an alias."
      else
        echo "The alias ports is missing in $shell. Save it in the startup file that this kind of shell reads."
      fi
      return 1
    fi
    if ! ports_ok "$(get PORTS "${!where}")"; then
      echo "ports should run ss with the flags for listening ports (-l) and the process that owns each one (-p), like ss -tulpn."
      echo "It is: $(get PORTS "${!where}")"
      return 1
    fi
    bak_ok "${!where}" "$shell" || return 1
    case $(get MKCD_TYPE "${!where}") in
      function) ;;
      alias)
        echo 'mkcd is an alias. An alias only pastes text in front of what you type, so it can'"'"'t use'
        echo 'the folder name twice (once for mkdir, once for cd). Make mkcd a function.'
        return 1 ;;
      file)
        echo 'mkcd is a script. A script runs as its own process, so its cd can'"'"'t move your shell.'
        echo 'Make mkcd a function in a startup file.'
        return 1 ;;
      *) echo "The function mkcd is missing in $shell. Save it in the startup file that this kind of shell reads."; return 1 ;;
    esac
    if [ "$(get MKCD_DIR "${!where}")" != yes ]; then
      echo 'mkcd /tmp/a/b should create the folder (and any missing parents). Try mkdir -p.'
      return 1
    fi
    if [ "$(get MKCD_PWD "${!where}")" != /tmp/.b2b-mkcd/one/two ]; then
      echo 'mkcd /tmp/a/b created the folder, but your shell is not inside it afterwards. mkcd must also cd into it.'
      return 1
    fi
  done
}

# alias path prints each PATH folder on its own line.
path_alias_ok() {
  local out=$1 shell=$2 want got
  case $(get PATHA_TYPE "$out") in
    alias) ;;
    '') echo "PATH works! Last thing: the alias path is missing in $shell. Save it in the startup file that this kind of shell reads."; return 1 ;;
    *) echo "path exists in $shell, but it's a $(get PATHA_TYPE "$out"), not an alias."; return 1 ;;
  esac
  want=$(get PATH "$out" | tr ':' '|')
  got=$(get PATH_OUT "$out")
  got=${got%|}
  if [ "$got" != "$want" ]; then
    echo 'path should print every folder in $PATH on its own line. Hint: tr can swap every : for a new line (\n).'
    return 1
  fi
}

step4() {
  started || return 1
  local v2=/opt/startupx/bin/clientctl v1=/usr/local/bin/clientctl where shell ctl path
  if [ ! -x "$v1" ]; then
    echo "clientctl v1 is gone from /usr/local/bin. The billing team still needs it: put it back."
    echo '(The point is to make bash find v2 first, by changing PATH.)'
    return 1
  fi
  if [ ! -x "$v2" ]; then
    echo "$v2 is missing or not executable. Don't move it: change PATH instead."
    return 1
  fi
  for where in login inner; do
    if [ "$where" = login ]; then shell='a login shell (bash -l)'; else shell='a normal shell (bash)'; fi
    ctl=$(get CTL "${!where}") path=$(get PATH "${!where}")
    if [ "$ctl" = "$v2" ] && [ -n "$(get LS "${!where}")" ]; then
      path_alias_ok "${!where}" "$shell" || return 1
      continue
    fi
    if [ -z "$(get LS "${!where}")" ]; then
      echo "In $shell even ls is 'command not found': PATH was replaced instead of extended."
      echo 'Keep the old folders: add yours in front of $PATH, like  PATH="/new/folder:$PATH"'
    elif [ "$ctl" = "$v1" ] && [[ ":$path:" == *":/opt/startupx/bin:"* ]]; then
      echo "/opt/startupx/bin is in PATH, but after /usr/local/bin, so bash still finds v1 first."
      echo 'bash searches PATH from left to right. Put the new folder in front.'
    else
      echo "In $shell, clientctl still isn't v2. Add /opt/startupx/bin to PATH in ~/.bash_profile, above the line that loads ~/.bashrc."
      echo "(PATH there is: $path)"
    fi
    return 1
  done
}

case ${1:-all} in
  1) step1 ;;
  2) step2 ;;
  3) step3 ;;
  4) step4 ;;
  *) step1 && step2 && step3 && step4 ;;
esac
