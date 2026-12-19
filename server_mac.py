#!/usr/bin/env python3
import http.server
import os
import socket
import ssl
import subprocess
import sys
import threading
from urllib.parse import urlparse

PORT = 8080
USE_HTTPS = "--https" in sys.argv
ROOT_DIR = os.path.dirname(os.path.abspath(__file__))
INDEX_PATH = os.path.join(ROOT_DIR, "index.html")
DATA_PATH = os.path.join(ROOT_DIR, "event_data.json")
CERT_PATH = os.path.join(ROOT_DIR, "cert.pem")
KEY_PATH = os.path.join(ROOT_DIR, "key.pem")
LOCK = threading.Lock()


def get_local_ip():
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("10.255.255.255", 1))
        ip = s.getsockname()[0]
        s.close()
        return ip
    except Exception:
        return "127.0.0.1"


def ensure_cert(ip):
    if os.path.exists(CERT_PATH) and os.path.exists(KEY_PATH):
        return
    print("Membuat sertifikat HTTPS lokal sementara...")
    subprocess.run([
        "openssl", "req", "-x509", "-newkey", "rsa:2048",
        "-keyout", KEY_PATH, "-out", CERT_PATH,
        "-days", "365", "-nodes",
        "-subj", f"/CN={ip}"
    ], check=True)


class FastCheckHandler(http.server.BaseHTTPRequestHandler):
    def log_message(self, format, *args):
        pass

    def _send(self, code, content_type, body_bytes):
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body_bytes)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body_bytes)

    def do_GET(self):
        path = urlparse(self.path).path
        if path in ("/", "/index.html"):
            with open(INDEX_PATH, "rb") as f:
                self._send(200, "text/html; charset=utf-8", f.read())
        elif path == "/api/state":
            with LOCK:
                if os.path.exists(DATA_PATH):
                    with open(DATA_PATH, "rb") as f:
                        data = f.read()
                else:
                    data = b"{}"
            self._send(200, "application/json; charset=utf-8", data)
        else:
            self._send(404, "text/plain", b"Not Found")

    def do_POST(self):
        path = urlparse(self.path).path
        if path == "/api/state":
            length = int(self.headers.get("Content-Length", "0"))
            body = self.rfile.read(length)
            with LOCK:
                with open(DATA_PATH, "wb") as f:
                    f.write(body)
            self._send(200, "application/json; charset=utf-8", b'{"ok":true}')
        else:
            self._send(404, "text/plain", b"Not Found")


if __name__ == "__main__":
    ip = get_local_ip()
    proto = "https" if USE_HTTPS else "http"
    server = http.server.ThreadingHTTPServer(("0.0.0.0", PORT), FastCheckHandler)
    if USE_HTTPS:
        ensure_cert(ip)
        ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        ctx.load_cert_chain(certfile=CERT_PATH, keyfile=KEY_PATH)
        server.socket = ctx.wrap_socket(server.socket, server_side=True)

    print("=" * 56)
    print(f"  TAMU-FASTCHECK VERSI 2 - SERVER LOKAL MAC ({proto.upper()})")
    print("=" * 56)
    print(f"  Akses di Mac ini   : {proto}://localhost:{PORT}")
    print(f"  Akses dari HP/Lain : {proto}://{ip}:{PORT}")
    if USE_HTTPS:
        print("  [INFO HTTPS] Di HP, klik Lanjutan -> Lanjutkan ke situs.")
    print(f"  Data tersimpan di  : {DATA_PATH}")
    print("  Tekan Ctrl+C untuk menghentikan server.")
    print("=" * 56)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nServer dihentikan.")
