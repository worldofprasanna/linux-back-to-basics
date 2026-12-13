#!/bin/bash
# Day 6 — the StartupX backend API (a tiny Python web server) is not running.
# Until now a developer ran it by hand in a terminal; it died when their session dropped.
# They left a ready-made unit file in /opt/startupx/api/ that is missing one line:
# Restart=always. The learner adds it, copies the file to /etc/systemd/system/, then
# starts and enables the service (step 1), and kills its main process to watch systemd
# bring it back (step 2).
# Randomised per session: the port the API listens on.
# Runs as root at session start. Idempotent.
set -u

B2B=/root/.b2b
APP=/opt/startupx/api
UNIT=startupx-api
rm -f /tmp/.b2b-ready

# Killercoda uploads the assets before/while this runs; wait for them.
for _ in $(seq 60); do
  [ -f "$B2B/getflag.sh" ] && [ -f "$B2B/check.sh" ] && break
  sleep 1
done

mkdir -p "$B2B" && chmod 700 "$B2B"
install -m 755 "$B2B/getflag.sh" /usr/local/bin/getflag
chmod 755 "$B2B/check.sh"
echo 6 > "$B2B/day"

# Undo an earlier run of this script (or an earlier attempt).
systemctl disable --now "$UNIT" >/dev/null 2>&1
rm -f "/etc/systemd/system/$UNIT.service" "/lib/systemd/system/$UNIT.service"
systemctl daemon-reload 2>/dev/null
systemctl reset-failed "$UNIT" 2>/dev/null
pkill -9 -f "$APP/server.py" 2>/dev/null
rm -rf "$APP"
mkdir -p "$APP"

command -v python3 >/dev/null 2>&1 || { apt-get update -qq && apt-get install -y -qq python3; } >/dev/null 2>&1
id startupx >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin startupx

# A free port in 8100-8999.
port=""
for _ in $(seq 50); do
  p=$((8100 + RANDOM % 900))
  ss -ltn "sport = :$p" 2>/dev/null | grep -q LISTEN || { port=$p; break; }
done
port=${port:-8437}

cat > "$APP/server.py" <<EOF
#!/usr/bin/env python3
"""StartupX backend API. The mobile app calls it for everything."""
import json
import os
from http.server import BaseHTTPRequestHandler, HTTPServer

PORT = $port
EOF
cat >> "$APP/server.py" <<'EOF'


class API(BaseHTTPRequestHandler):
    def do_GET(self):
        body = json.dumps({"service": "startupx-api", "status": "ok", "pid": os.getpid()}) + "\n"
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(body.encode())

    def log_message(self, fmt, *args):
        print("request from %s: %s" % (self.client_address[0], fmt % args), flush=True)


print("startupx-api starting (pid %d)" % os.getpid(), flush=True)
server = HTTPServer(("0.0.0.0", PORT), API)
print("listening on port %d. try: curl localhost:%d" % (PORT, PORT), flush=True)
server.serve_forever()
EOF

cat > "$APP/$UNIT.service" <<'EOF'
# StartupX backend API: systemd unit file.
# Written by the backend team. Ops: please install this on the server.

[Unit]
Description=StartupX backend API
After=network.target

[Service]
User=startupx
WorkingDirectory=/opt/startupx/api
ExecStart=/usr/bin/python3 -u /opt/startupx/api/server.py
SyslogIdentifier=startupx-api
RestartSec=3
# TODO(ops): it died at 2 AM and stayed down until morning.
#            systemd must bring it back on its own, every time it dies.
#            Add that one line here.

[Install]
WantedBy=multi-user.target
EOF

cat > "$APP/HANDOVER.txt" <<'EOF'
Hey ops,

Sorry about last night. I was running the API by hand from my terminal:

    cd /opt/startupx/api && python3 server.py &

My SSH session dropped at 2:14 AM and took the API down with it.
Nothing was watching it, so it stayed down until someone woke up.

I wrote a systemd unit file for it (startupx-api.service, right here),
but I didn't finish it. It still needs the line that makes systemd
restart the API whenever it dies. Can you finish it and install it?

It should also start by itself after a reboot.

Thanks!
- backend team
EOF
chmod 644 "$APP"/*
chmod 755 "$APP/server.py"

printf 'port=%s\nsetup=%s\n' "$port" "$(date +%s)" > "$B2B/expected"
chmod 600 "$B2B/expected"

touch /tmp/.b2b-ready
