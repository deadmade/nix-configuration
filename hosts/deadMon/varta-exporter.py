"""Reads the VARTA battery's web UI (cgi/data, cgi/error) for Prometheus.

Read-only: the only POST it sends is the login. TLS is pinned to the
VARTA's own self-signed certificate. A refused login is never retried
before a restart and any other failed one not for 10 minutes, so it can
never lock the account.
"""
import argparse
import hashlib
import http.client
import json
import os
import signal
import ssl
import sys
import time
import uuid
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlsplit

DEADLINE = 15
SESSION_RETRY = 600
REFUSED = (401, 403, 423)
BODY_LIMIT = 1 << 20

# metric, HELP, path in cgi/data, divisor (None: the raw value)
VALUES = [
    ("varta_pv_power_watts", "PV power the VARTA reads from the inverter.",
     ("common", "power_W"), None),
    ("varta_grid_power_watts",
     "Grid power: positive = export to the grid, negative = import.",
     ("pulse", "procImg", "gridPower_W"), None),
    ("varta_battery_power_watts",
     "Battery power: positive = charging, negative = discharging.",
     ("pulse", "procImg", "activePowerAc_W"), None),
    ("varta_soc_ratio", "State of charge.",
     ("pulse", "procImg", "soc_pct"), 100),
    ("varta_soh_ratio", "State of health.",
     ("pulse", "procImg", "soh_pct"), 100),
    ("varta_storage_state", "The VARTA's storage state code.",
     ("pulse", "procImg", "storageState"), None),
    ("varta_error_code", "The VARTA's error code, 0 without an error.",
     ("pulse", "procImg", "errorCode"), None),
    ("varta_battery_temperature_celsius", "Battery temperature.",
     ("pulse", "bmAct", "batteryTemp_dC"), 10),
]


def log(line):
    print(line, file=sys.stderr, flush=True)


class Failure(Exception):
    def __init__(self, reason):
        super().__init__(reason)
        self.reason = reason


class Pinned(http.client.HTTPSConnection):
    """Checks the peer certificate on every connect, before any request."""

    def __init__(self, host, pin):
        ctx = ssl.create_default_context()
        ctx.check_hostname = False
        ctx.verify_mode = ssl.CERT_NONE
        super().__init__(host, context=ctx)
        self.pin = pin

    def connect(self):
        super().connect()
        # A peer without a certificate hashes b"" and never matches.
        cert = self.sock.getpeercert(binary_form=True) or b""
        if hashlib.sha256(cert).hexdigest() != self.pin:
            self.sock.close()
            raise Failure("certificate")


class Varta:
    def __init__(self, target, username, password, pin):
        self.host = urlsplit(target).netloc
        self.username = username
        self.password = password
        self.pin = pin
        self.cookies = {}
        self.session = False
        self.refused = False
        self.next_login = 0.0
        # The reason scrapes fail with until next_login.
        self.held = None
        self.reason = None
        # True once this scrape has logged in.
        self.fresh = False

    def hold(self, reason):
        self.session = False
        self.next_login = time.monotonic() + SESSION_RETRY
        self.held = reason

    def request(self, method, path, body=None, headers=None,
                lost="network"):
        """lost: the reason for a failure once the request may be sent."""
        headers = dict(headers or {})
        if self.cookies:
            headers["Cookie"] = "; ".join(
                f"{k}={v}" for k, v in self.cookies.items())
        conn = Pinned(self.host, self.pin)
        try:
            try:
                conn.connect()
            except OSError:
                raise Failure("network")
            try:
                conn.request(method, path, body, headers)
                resp = conn.getresponse()
                data = resp.read(BODY_LIMIT)
            except Exception:
                raise Failure(lost)
        finally:
            conn.close()
        for header in resp.headers.get_all("Set-Cookie") or []:
            name, sep, value = header.split(";", 1)[0].partition("=")
            if sep:
                self.cookies[name.strip()] = value.strip()
        return resp.status, data

    def login(self):
        if self.refused:
            raise Failure("login_refused")
        if time.monotonic() < self.next_login:
            raise Failure(self.held)
        self.cookies = {}
        self.session = False
        boundary = uuid.uuid4().hex
        body = "".join(
            f"--{boundary}\r\n"
            f'Content-Disposition: form-data; name="{name}"\r\n\r\n'
            f"{value}\r\n"
            for name, value in [("username", self.username),
                                ("password", self.password)]
        ) + f"--{boundary}--\r\n"
        ctype = f"multipart/form-data; boundary={boundary}"
        try:
            status, _ = self.request("POST", "/cgi/login", body.encode(),
                                     {"Content-Type": ctype},
                                     lost="login_failed")
        except Failure as e:
            if e.reason == "login_failed":
                self.hold("login_failed")
            log(f"login: no answer ({e.reason})")
            raise
        log(f"login: HTTP {status}")
        if status in REFUSED:
            self.refused = True
            raise Failure("login_refused")
        if status != 200:
            self.hold("login_failed")
            raise Failure("login_failed")
        self.session = True
        self.fresh = True

    def get(self, path):
        if not self.session:
            self.login()
        status, body = self.request("GET", path)
        if status in (401, 403) and not self.fresh:
            self.login()
            status, body = self.request("GET", path)
        if status in (401, 403):
            # Refused right after a good login.
            self.hold("session")
            raise Failure("session")
        if status != 200:
            raise Failure("network")
        try:
            return json.loads(body)
        except ValueError:
            raise Failure("parse")

    def read(self):
        self.fresh = False
        data = self.get("/cgi/data")
        errors = self.get("/cgi/error")
        out = []
        try:
            for name, text, path, divisor in VALUES:
                value = data
                for key in path:
                    value = value[key]
                if isinstance(value, bool) or not isinstance(
                        value, (int, float)):
                    raise Failure("parse")
                if divisor:
                    value = value / divisor
                out.append((name, text, value))
            active = errors["active_errors"]
            if not isinstance(active, list):
                raise Failure("parse")
        except (KeyError, IndexError, TypeError):
            raise Failure("parse")
        out.append(("varta_active_errors", "Active errors in cgi/error.",
                    len(active)))
        return out

    def metrics(self):
        try:
            # SIGALRM bounds the whole scrape; socket timeouts restart per op.
            signal.setitimer(signal.ITIMER_REAL, DEADLINE)
            try:
                values, reason = self.read(), None
            finally:
                signal.setitimer(signal.ITIMER_REAL, 0)
        except Failure as e:
            values, reason = [], e.reason
        except Exception as e:
            # Never a 500 or a traceback: anything else is unreadable data.
            log(f"scrape: unexpected {type(e).__name__}")
            values, reason = [], "parse"
        if reason != self.reason:
            log(f"scrape: {reason or 'ok'}")
            self.reason = reason
        lines = ["# HELP varta_up 1 if the VARTA's web data could be read.",
                 "# TYPE varta_up gauge",
                 f"varta_up {0 if reason else 1}"]
        if reason:
            lines += ["# HELP varta_scrape_error Why the last read failed: "
                      "network, certificate, login_refused, login_failed, "
                      "session or parse.",
                      "# TYPE varta_scrape_error gauge",
                      f'varta_scrape_error{{reason="{reason}"}} 1']
        for name, text, value in values:
            lines += [f"# HELP {name} {text}", f"# TYPE {name} gauge",
                      f"{name} {value}"]
        return ("\n".join(lines) + "\n").encode()


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--target", required=True)
    p.add_argument("--username", required=True)
    p.add_argument("--cert-sha256", required=True)
    p.add_argument("--web.listen-address", dest="listen", required=True)
    args = p.parse_args()
    path = os.path.join(os.environ["CREDENTIALS_DIRECTORY"], "varta-password")
    with open(path) as f:
        password = f.read().removesuffix("\n")
    pin = args.cert_sha256.replace(":", "").lower()
    varta = Varta(args.target, args.username, password, pin)

    def expire(*_):
        raise Failure("network")

    signal.signal(signal.SIGALRM, expire)

    class Handler(BaseHTTPRequestHandler):
        # A silent local client must not block later scrapes.
        timeout = 10

        def do_GET(self):
            if self.path != "/metrics":
                self.send_error(404)
                return
            body = varta.metrics()
            self.send_response(200)
            self.send_header("Content-Type", "text/plain; version=0.0.4")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *args):
            pass

    host, _, port = args.listen.rpartition(":")
    HTTPServer((host, int(port)), Handler).serve_forever()


if __name__ == "__main__":
    main()
