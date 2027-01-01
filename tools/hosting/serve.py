"""A pretend GitHub for tools/hosting.sh:  serve.py FOLDER PORT

/latest answers with the address of the newest release, whose name is in FOLDER/newest. Whoever
asks for the first byte of a file hears how large it is, or what FILE.size says it is.
"""
import http.server, os, sys
root, port = sys.argv[1], int(sys.argv[2])


class H(http.server.SimpleHTTPRequestHandler):
    def __init__(s, *a):
        super().__init__(*a, directory=root)

    def go(s, body):
        if s.path == "/latest":
            s.send_response(302)
            s.send_header("Location", "/tag/v" + open(root + "/newest").read().strip())
            s.end_headers()
            return
        if s.path.startswith("/tag/"):
            s.send_response(200)
            s.send_header("Content-Length", "0")
            s.end_headers()
            return
        if s.path.endswith(".zip") and not body:
            s.send_error(401)          # as GitHub does
            return
        if s.headers.get("Range") == "bytes=0-0" and os.path.exists(root + s.path):
            size = os.path.getsize(root + s.path)
            if os.path.exists(root + s.path + ".size"):
                size = int(open(root + s.path + ".size").read())
            s.send_response(206)
            s.send_header("Content-Range", "bytes 0-0/%d" % size)
            s.send_header("Content-Length", "1")
            s.end_headers()
            s.wfile.write(b"x")
            return
        if body:
            super().do_GET()
        else:
            super().do_HEAD()

    def do_GET(s):
        s.go(True)

    def do_HEAD(s):
        s.go(False)

    def log_message(s, *a):
        pass


http.server.ThreadingHTTPServer(("127.0.0.1", port), H).serve_forever()
