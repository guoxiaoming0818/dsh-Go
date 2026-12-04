"""Local dev reverse proxy for the Flutter Web port.

- Serves the compiled bundle from build/web.
- Proxies API prefixes to the local DSH bridges:
    /pocket/* -> 127.0.0.1:5883  (preferred)
    /p/*      -> 127.0.0.1:1751
    /sys/*    -> 127.0.0.1:1749
    /train/*  -> 127.0.0.1:1752
- Does NOT forward an Origin header to DSH (the authority rejects it with 403).
- Static file falls back to index.html for SPA routes.

Run:  python serve_web_proxy.py  [port]
"""

import http.server
import http.client
import os
import sys
import urllib.parse

STATIC_ROOT = os.path.normpath(
    os.path.join(os.path.dirname(__file__), "..", "build", "web")
)

UPSTREAMS = [
    ("/pocket/", "127.0.0.1", 5883),
    ("/p/", "127.0.0.1", 1751),
    ("/sys/", "127.0.0.1", 1749),
    ("/train/", "127.0.0.1", 1752),
]

# Headers we are willing to forward to the bridge. Origin is deliberately
# excluded: DSH authority returns 403 when an Origin header is present.
FORWARD_HEADERS = {"content-type", "accept", "cookie", "authorization", "x-requested-with"}


def pick_upstream(path: str):
    for prefix, host, port in UPSTREAMS:
        if path.startswith(prefix):
            return host, port
    return None


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=STATIC_ROOT, **kwargs)

    def log_message(self, fmt, *args):
        sys.stderr.write("[proxy] %s\n" % (fmt % args))

    def end_headers(self):
        # 本地自测：禁止浏览器启发式缓存静态与脚本，避免旧 main.dart.js 配新 assets。
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def _proxy(self, method: str):
        path = self.path
        upstream = pick_upstream(path)
        if upstream is None:
            return self._static()

        host, port = upstream
        parsed = urllib.parse.urlsplit(path)
        body = None
        length = int(self.headers.get("Content-Length", 0) or 0)
        if length:
            body = self.rfile.read(length)

        headers = {
            "Host": f"{host}:{port}",
        }
        for key in FORWARD_HEADERS:
            if key in self.headers:
                headers[key] = self.headers[key]

        try:
            conn = http.client.HTTPConnection(host, port, timeout=30)
            conn.request(
                method,
                parsed.path + (("?" + parsed.query) if parsed.query else ""),
                body=body,
                headers=headers,
            )
            resp = conn.getresponse()
            data = resp.read()
            self.send_response(resp.status)
            ct = resp.getheader("Content-Type", "application/octet-stream")
            self.send_header("Content-Type", ct)
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
            conn.close()
        except Exception as exc:  # surface the bridge failure to the page/console
            msg = ("proxy upstream %s:%s failed: %s" % (host, port, exc)).encode()
            self.send_response(502)
            self.send_header("Content-Type", "text/plain; charset=utf-8")
            self.send_header("Content-Length", str(len(msg)))
            self.end_headers()
            self.wfile.write(msg)

    def _static(self):
        # SPA fallback: unknown non-asset routes serve index.html.
        parsed = urllib.parse.urlsplit(self.path)
        rel = urllib.parse.unquote(parsed.path).lstrip("/")
        if rel and not os.path.exists(os.path.join(STATIC_ROOT, rel)):
            self.path = "/index.html"
        return super().do_GET()

    def do_GET(self):
        if pick_upstream(self.path):
            self._proxy("GET")
        else:
            self._static()

    def do_POST(self):
        self._proxy("POST")

    def do_PUT(self):
        self._proxy("PUT")

    def do_DELETE(self):
        self._proxy("DELETE")


def main():
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8133
    server = http.server.ThreadingHTTPServer(("127.0.0.1", port), Handler)
    print(f"[proxy] static={STATIC_ROOT} on http://127.0.0.1:{port}")
    server.serve_forever()


if __name__ == "__main__":
    main()
