"""Local HTTP/1.1 server for the benchmark: /small (about 100 B JSON) and /big (4 MB).

usage: server.py [port] [bind address]
The defaults, 8099 and 127.0.0.1, serve the simulator. For a device, bind 0.0.0.0: every
machine on the network can then reach the server while it runs."""
import http.server, os, sys
SMALL = b'{"balance":"62235.38467666","confirmed":"62235.38467666","success":1,"unconfirmed":"0.00000000"}'
BIG = os.urandom(4 * 1024 * 1024)
class H(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def do_GET(self):
        body = SMALL if self.path == "/small" else BIG if self.path == "/big" else None
        if body is None:
            self.send_response(404); self.send_header("Content-Length", "0"); self.end_headers(); return
        self.send_response(200)
        self.send_header("Content-Type", "application/json" if body is SMALL else "application/octet-stream")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
    def log_message(self, *a): pass
port = int(sys.argv[1]) if len(sys.argv) > 1 else 8099
bind = sys.argv[2] if len(sys.argv) > 2 else "127.0.0.1"
print(f"serving on http://{bind}:{port}", flush=True)
http.server.ThreadingHTTPServer((bind, port), H).serve_forever()
