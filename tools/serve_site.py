"""Serve the website locally: python tools/serve_site.py [port]

`python -m http.server` takes file types from the Windows registry, which on some
machines calls .mjs plain text. Browsers then refuse to run the shape builder.
"""
import functools
import http.server
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map,
                      ".js": "text/javascript", ".mjs": "text/javascript", ".css": "text/css", ".svg": "image/svg+xml"}

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def log_message(self, *_):
        pass


class Server(http.server.ThreadingHTTPServer):
    request_queue_size = 128  # the default of 5 refuses some of the builder's parallel requests


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8000
    server = Server(("127.0.0.1", port), functools.partial(Handler, directory=str(ROOT)))
    print(f"Homepage  http://127.0.0.1:{port}/\nBuilder   http://127.0.0.1:{port}/builder/\nPress Ctrl+C to stop.", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
