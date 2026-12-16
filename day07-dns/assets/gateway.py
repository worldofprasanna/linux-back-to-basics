#!/usr/bin/env python3
"""Day 7 lab simulator: PayKaro's new gateway (HTTP), plus a fallback DNS server.

Runs on the learner's VM so the lab needs no outside services and every session
gets its own random gateway IP. dnsmasq normally answers DNS for the lab; the DNS
server here only runs when background.sh couldn't install dnsmasq (dns-ip != "-").

  HTTP  <gateway-ip>:80     GET /health -> {"gateway": "PayKaro", "status": "UP", ...}
  DNS   <dns-ip>:53 (UDP)   answers for the zone: <host> A <gateway-ip>;
                            other names in the zone -> NXDOMAIN; anything else -> REFUSED

usage: gateway.py <host> <gateway-ip> <dns-ip|-> <session-token>
"""
import json
import socket
import struct
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HOST, GATEWAY_IP, DNS_IP, TOKEN = sys.argv[1].lower(), sys.argv[2], sys.argv[3], sys.argv[4]
ZONE = HOST.split(".", 1)[1]  # api.paykaro.in -> paykaro.in
TTL = 60


class Gateway(BaseHTTPRequestHandler):
    server_version = "PayKaro-Edge/2.0"
    sys_version = ""

    def do_GET(self):
        if self.path.rstrip("/") == "/health":
            code, body = 200, {"gateway": "PayKaro", "status": "UP", "datacenter": "new", "session": TOKEN}
        else:
            code, body = 404, {"error": "not found", "try": "/health"}
        data = (json.dumps(body) + "\n").encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, format, *args):  # noqa: A002 (keep the parent's signature)
        pass  # stay quiet


def dns_answer(query):
    """Build the reply to one DNS query, or None to drop it."""
    if len(query) < 12:
        return None
    tid, flags, qdcount, _, _, arcount = struct.unpack(">HHHHHH", query[:12])
    if flags & 0x8000 or qdcount != 1:
        return None
    i, labels = 12, []
    try:
        while query[i]:
            if query[i] & 0xC0:
                return None
            labels.append(query[i + 1:i + 1 + query[i]])
            i += 1 + query[i]
        qtype, qclass = struct.unpack(">HH", query[i + 1:i + 5])
    except (IndexError, struct.error):
        return None
    question = query[12:i + 5]
    name = b".".join(labels).decode("ascii", "replace").lower().rstrip(".")

    answers, ancount = b"", 0
    if name == HOST and qclass == 1 and qtype in (1, 255):  # A or ANY
        answers = b"\xc0\x0c" + struct.pack(">HHIH", 1, 1, TTL, 4) + socket.inet_aton(GATEWAY_IP)
        ancount, rcode = 1, 0
    elif name == HOST or name == ZONE:
        rcode = 0  # name exists, no record of that type
    elif name.endswith("." + ZONE):
        rcode = 3  # NXDOMAIN
    else:
        rcode = 5  # REFUSED: not our zone
    # QR + RD echoed + RA, like the reply of an everyday resolver (dig warns without RA).
    reply_flags = 0x8000 | (flags & 0x0100) | 0x0080 | rcode
    edns = b"\x00" + struct.pack(">HHIH", 41, 1232, 0, 0) if arcount else b""  # echo EDNS0
    header = struct.pack(">HHHHHH", tid, reply_flags, 1, ancount, 0, 1 if edns else 0)
    return header + question + answers + edns


def serve_dns():
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.bind((DNS_IP, 53))
    while True:
        query, addr = sock.recvfrom(4096)
        reply = dns_answer(query)
        if reply:
            sock.sendto(reply, addr)


if __name__ == "__main__":
    if DNS_IP != "-":
        threading.Thread(target=serve_dns, daemon=True).start()
    ThreadingHTTPServer((GATEWAY_IP, 80), Gateway).serve_forever()
