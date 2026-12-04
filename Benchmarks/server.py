"""Local HTTP/1.1 server for the benchmark: /small (about 100 B JSON) and /big (4 MB)."""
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
http.server.ThreadingHTTPServer(("0.0.0.0", int(sys.argv[1])), H).serve_forever()
