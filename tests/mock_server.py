import http.server
import ssl
import threading


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(f"PATH:{self.path}".encode())

    def do_HEAD(self):
        self.send_response(200)
        self.end_headers()

    def do_POST(self):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b"POST_OK")

    def log_message(self, format, *args):
        pass


if __name__ == "__main__":
    s1 = http.server.HTTPServer(("0.0.0.0", 8080), Handler)
    s2 = http.server.HTTPServer(("0.0.0.0", 8443), Handler)
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.load_cert_chain("/tmp/cert.pem", "/tmp/key.pem")
    s2.socket = ctx.wrap_socket(s2.socket, server_side=True)

    threading.Thread(target=s1.serve_forever, daemon=True).start()
    s2.serve_forever()
