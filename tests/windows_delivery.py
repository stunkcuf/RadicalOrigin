"""Loopback HTTPS exercise. No test URL or certificate ships in the launcher."""
import http.server
import json
import os
from pathlib import Path
import shutil
import ssl
import subprocess
import tempfile
import threading

ROOT = Path(__file__).resolve().parents[1]
CHANNEL = ROOT / "updates/windows"
requests = []


class Feed(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        requests.append(self.path)
        responses = {"/repo": b'{"id":993001160}',
                     "/channel.json": (CHANNEL/"channel.json").read_bytes(),
                     "/game.pck": (CHANNEL/"game.pck").read_bytes()}
        body = responses[self.path]
        self.send_response(200)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


def exercise(tmp):
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Feed)
    url = "https://127.0.0.1:%d/" % server.server_port
    cert, key = tmp/"ca.crt", tmp/"key.pem"
    subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes",
                    "-keyout", key, "-out", cert, "-days", "1", "-subj", "/CN=127.0.0.1",
                    "-addext", "subjectAltName=IP:127.0.0.1"], check=True, stderr=subprocess.DEVNULL)
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.load_cert_chain(cert, key)
    server.socket = context.wrap_socket(server.socket, server_side=True)
    project = tmp/"test"
    shutil.copytree(ROOT/"launcher", project, ignore=shutil.ignore_patterns(".godot"))
    script = project/"boot.gd"
    source = script.read_text()
    source = source.replace("https://raw.githubusercontent.com/stunkcuf/RadicalOrigin/playable-eldryth-campaign/updates/windows/", url)
    source = source.replace("https://api.github.com/repos/stunkcuf/RadicalOrigin", url+"repo")
    assert "https://" not in source.replace(url, "")
    source = source.replace("request.max_redirects=0", f'''request.max_redirects=0
	var ca:=X509Certificate.new()
	ca.load("{cert}")
	request.set_tls_options(TLSOptions.client(ca))''')
    script.write_text(source)
    env = dict(os.environ, XDG_DATA_HOME=str(tmp), XDG_CACHE_HOME=str(tmp), XDG_CONFIG_HOME=str(tmp))
    version = json.loads((CHANNEL/"channel.json").read_text())["build"]
    threading.Thread(target=server.serve_forever, daemon=True).start()
    try:
        for label in ["Update installed", "Up to date"]:
            result = subprocess.run(["godot","--headless","--path",project,"--quit-after","230",
                                     "--max-fps","60"],env=env,timeout=25,stdout=subprocess.PIPE,
                                    stderr=subprocess.STDOUT,text=True)
            print(result.stdout[-750:])
            assert not result.returncode and "ERROR:" not in result.stdout
            assert f"{label} • build {version}" in result.stdout
        assert requests==["/channel.json","/repo","/game.pck","/channel.json"],requests
        print("PASS: isolated HTTPS, full game patch, new process rechecks without redownload")
    finally:
        server.shutdown()
        server.server_close()


if __name__=="__main__":
    with tempfile.TemporaryDirectory() as folder:
        exercise(Path(folder))
