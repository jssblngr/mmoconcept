#!/usr/bin/env python3
"""Sends a signed Android bundle to Google Play's internal testing (tools/android.sh send).

    python3 tools/packaging/play.py PACKAGE BUNDLE ACCOUNT.json

ACCOUNT.json is the key of a service account that may release this app to testing tracks, and
nothing else (docs/releasing.md). The very first bundle has to be given to Google by hand, in
the Play Console: until then it knows no app of that name.

An edit at Google is all or nothing. Until the commit at the end nobody sees any of it.
PLAY_STATUS=draft leaves it lying there for a person to publish, which is all Google allows
as long as the app's forms in the Play Console aren't filled in.
"""
import base64, json, os, pathlib, subprocess, sys, tempfile, time, urllib.error, urllib.parse, urllib.request

API = os.environ.get("PLAY_API", "https://androidpublisher.googleapis.com")
SCOPE = "https://www.googleapis.com/auth/androidpublisher"
TRACK = "internal"
PIECE = 32 * 1024 * 1024       # Google wants a multiple of 256 KB


def plain(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=")


def ask(method, url, data=None, headers=None, fine=()):
    job = urllib.request.Request(url, data=data, headers=headers or {}, method=method)
    try:
        with urllib.request.urlopen(job, timeout=300) as answer:
            return answer.status, dict(answer.headers), answer.read()
    except urllib.error.HTTPError as wrong:
        said = wrong.read()
        if wrong.code in fine:
            return wrong.code, dict(wrong.headers), said
        try:
            said = json.loads(said)["error"]
            said = said.get("message", said) if isinstance(said, dict) else said
        except (ValueError, KeyError):
            said = said[:300].decode("utf-8", "replace")
        sys.exit(f"Google Play says no ({wrong.code}): {said}")


def sign_in(account):
    """An hour's pass, for a statement signed with the account's key."""
    now = int(time.time())
    where = account["token_uri"]
    claim = {"iss": account["client_email"], "scope": SCOPE, "aud": where, "iat": now, "exp": now + 3600}
    text = plain(b'{"alg":"RS256","typ":"JWT"}') + b"." + plain(json.dumps(claim).encode())
    with tempfile.NamedTemporaryFile("w", suffix=".pem") as key:      # readable by nobody else
        key.write(account["private_key"])
        key.flush()
        signed = subprocess.run(["openssl", "dgst", "-sha256", "-sign", key.name], input=text, capture_output=True)
    if signed.returncode:
        sys.exit("The key in the service account's file can't be used.")
    form = urllib.parse.urlencode({"grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
                                   "assertion": (text + b"." + plain(signed.stdout)).decode()}).encode()
    return json.loads(ask("POST", where, form)[2])["access_token"]


def upload(url, bundle, pass_):
    """In pieces, so that a connection that breaks costs one piece and not all of it."""
    size = bundle.stat().st_size
    start = {**pass_, "X-Upload-Content-Type": "application/octet-stream", "X-Upload-Content-Length": str(size)}
    there = {k.lower(): v for k, v in ask("POST", url, b"", start)[1].items()}["location"]
    at, tries = 0, 0
    with open(bundle, "rb") as f:
        while True:
            f.seek(at)
            piece = f.read(PIECE)
            head = {"Content-Range": f"bytes {at}-{at + len(piece) - 1}/{size}"}
            try:
                code, headers, said = ask("PUT", there, piece, head, fine=(308, 500, 502, 503, 504))
            except OSError:
                code, headers, said = 0, {}, b""
            if code in (200, 201):
                return json.loads(said)
            if code == 308:
                got = {k.lower(): v for k, v in headers.items()}.get("range", "")
                at, tries = int(got.rsplit("-", 1)[1]) + 1 if got else 0, 0
                continue
            tries += 1
            if tries > 5:
                sys.exit("The connection to Google Play broke off too often. Nothing was published.")
            time.sleep(0 if "PLAY_API" in os.environ else 2 ** tries)
            code, headers, said = ask("PUT", there, b"", {"Content-Range": f"bytes */{size}"}, fine=(308, 500, 502, 503, 504))
            if code in (200, 201):
                return json.loads(said)
            if code == 308:
                got = {k.lower(): v for k, v in headers.items()}.get("range", "")
                at = int(got.rsplit("-", 1)[1]) + 1 if got else 0


def main():
    if len(sys.argv) != 4 or not sys.argv[3]:
        sys.exit("Say which package, which bundle, and with PLAY_ACCOUNT_FILE which service account.")
    package, bundle = sys.argv[1], pathlib.Path(sys.argv[2])
    if not bundle.is_file():
        sys.exit(f"There is no {bundle}. Sign one first: sh tools/android.sh sign")
    status = os.environ.get("PLAY_STATUS") or "completed"
    if status not in ("completed", "draft"):
        sys.exit("PLAY_STATUS is completed or draft.")
    pass_ = {"Authorization": "Bearer " + sign_in(json.loads(pathlib.Path(sys.argv[3]).read_text()))}
    told = {**pass_, "Content-Type": "application/json"}
    app = f"{API}/androidpublisher/v3/applications/{package}/edits"
    edit = json.loads(ask("POST", app, b"{}", told)[2])["id"]
    print(f"Sending {bundle.stat().st_size / 1e6:.0f} MB to Google Play…", flush=True)
    sent = upload(f"{API}/upload/androidpublisher/v3/applications/{package}/edits/{edit}/bundles"
                  "?uploadType=resumable&ackBundleInstallationWarning=true", bundle, pass_)
    code = sent["versionCode"]
    release = {"track": TRACK, "releases": [{"versionCodes": [str(code)], "status": status}]}
    ask("PUT", f"{app}/{edit}/tracks/{TRACK}", json.dumps(release).encode(), told)
    ask("POST", f"{app}/{edit}:commit", b"", told)
    print(f"Sent: build {code}, to internal testing" + (", as a draft. Publish it in the Play Console." if status == "draft" else "."))


main()
