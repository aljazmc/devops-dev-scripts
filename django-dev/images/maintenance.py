"""Answers every request with 503 and a short page: maintenance.py <port> <message>"""
import html
import http.server
import sys

PAGE = """<!DOCTYPE html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width">
<meta http-equiv="refresh" content="3">
<title>{0}</title>
<body style="font: 1.25rem system-ui; display: grid; place-content: center; min-height: 90vh">
<p>{0}</p>
"""


class Maintenance(http.server.BaseHTTPRequestHandler):

    def do_GET(self):
        page = PAGE.format(html.escape(sys.argv[2])).encode()
        self.send_response(503)
        self.send_header("Retry-After", "3")
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(page)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(page)

    do_HEAD = do_POST = do_GET

    def log_message(self, *_):
        pass


http.server.ThreadingHTTPServer(("", int(sys.argv[1])), Maintenance).serve_forever()
