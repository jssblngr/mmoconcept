"""Build a local, searchable Puddleopedia reader from Wayback captures."""
import argparse
import gzip
import hashlib
import io
import zlib
import json
import re
import sys
import time
import zipfile
from datetime import datetime
from html.parser import HTMLParser
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import parse_qs, unquote, urlencode, urlsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener

ROOT = Path(__file__).resolve().parents[1]
ARCHIVE = "https://web.archive.org"
TARGET = datetime(2023, 9, 15)
TOPICS = re.compile(
    r"moonstone|heal|rais|resurrect|fallen|falling|depart|death|spirit|trainer|"
    r"train|rank|experience|share|fighter|class|untrain|balance|karma|licen[cs]e|copyright",
    re.I,
)


class ReplayOnly(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        if not newurl.startswith(ARCHIVE + "/"):
            raise ValueError("Redirect outside Wayback refused")
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def unpack(data, limit):
    # Some raw Wayback replays retain gzip bytes without a Content-Encoding header.
    if data.startswith(b"\x1f\x8b"):
        try:
            with gzip.GzipFile(fileobj=io.BytesIO(data)) as stream:
                data = stream.read(limit + 1)
        except (EOFError, OSError, zlib.error) as exc:
            raise ValueError("Damaged gzip capture") from exc
    if len(data) > limit or b"\x00" in data:
        raise ValueError("Oversized or binary response")
    return data


def readable(path):
    if not path.exists():
        return False
    body = path.read_bytes().partition(b"\n\n")[2]
    return len(body.strip()) >= 20 and b"\0" not in body


def fetch(url, limit):
    for attempt in range(3):
        try:
            request = Request(url, headers={"User-Agent": "KettlewickReference/1.0"})
            with build_opener(ReplayOnly).open(request, timeout=90) as reply:
                data = reply.read(limit + 1)
                if len(data) > limit:
                    raise ValueError("Response exceeds size limit")
                return unpack(data, limit).decode(reply.headers.get_content_charset() or "utf-8", "replace"), reply.url
        except HTTPError as exc:
            if exc.code == 429:
                raise SystemExit("Wayback rate limit. Stop here and resume later.")
            if exc.code < 500 or attempt == 2:
                raise
        except (URLError, TimeoutError):
            if attempt == 2:
                raise
        time.sleep(5 * (attempt + 1))


def page_key(url):
    parts = urlsplit(url)
    if parts.hostname not in ("puddleopedia.org", "www.puddleopedia.org"):
        return None
    if parts.scheme not in ("http", "https") or parts.username is not None:
        return None
    query = parse_qs(parts.query, keep_blank_values=True)
    if query:
        if set(query) != {"n"}:
            return None
        return query["n"][0]
    path = unquote(parts.path).strip("/")
    if re.search(r"\.(php|html?)$", path, re.I) or not path:
        return path or "Home"
    return re.sub(r"^.*?\.php/", "", path).replace("/", ".")


def priority(key):
    if key.lower().split(".")[-1] in ("home", "homepage", "moonstone", "healer", "fighter",
                                     "fallen", "depart", "death", "trainer", "trainers",
                                     "healing", "experience", "ranks", "copyright", "license"):
        return 0, key
    return (1 if TOPICS.search(key) else 2), key


def select(rows):
    best = {}
    for row in rows:
        stamp, url = row
        if stamp == "timestamp":
            continue
        key = page_key(url)
        if not key:
            continue
        distance = abs(datetime.strptime(stamp, "%Y%m%d%H%M%S") - TARGET)
        candidate = (distance, stamp, url)
        if key not in best or candidate < best[key]:
            best[key] = candidate
    if not best:
        raise ValueError("No usable archived HTML pages found")
    return [(key, *best[key][1:]) for key in sorted(best, key=priority)]


class Article(HTMLParser):
    def __init__(self):
        super().__init__()
        self.skip = 0
        self.body = []
        self.wiki = []
        self.depth = 0

    def handle_starttag(self, tag, attrs):
        if tag in ("script", "style", "nav", "footer", "noscript", "form"):
            self.skip += 1
        if tag == "div" and (self.depth or dict(attrs).get("id") == "wikitext"):
            self.depth += 1
        if tag in ("p", "li", "br", "div", "h1", "h2", "h3", "tr", "hr"):
            self.handle_data("\n")

    def handle_endtag(self, tag):
        if tag in ("script", "style", "nav", "footer", "noscript", "form"):
            self.skip = max(0, self.skip - 1)
        if tag == "div" and self.depth:
            self.depth -= 1
        if tag in ("td", "th"):
            self.handle_data(" ")

    def handle_data(self, data):
        if not self.skip:
            self.body.append(data)
            if self.depth:
                self.wiki.append(data)

    def text(self):
        lines = "".join(self.wiki or self.body).splitlines()
        return "\n".join(" ".join(line.split()) for line in lines if line.strip())


def save(path, text):
    temp = path.with_suffix(".tmp")
    temp.write_text(text, encoding="utf-8")
    temp.replace(path)


def collect(root, limit, refresh=False, entries=False):
    cache = root / ".puddleopedia"
    cache.mkdir(exist_ok=True)
    index = cache / "captures.json"
    if refresh or not index.exists():
        params = urlencode([("url", "puddleopedia.org"), ("matchType", "domain"),
                            ("output", "json"), ("fl", "timestamp,original"),
                            ("filter", "statuscode:200"), ("filter", "mimetype:text/html")])
        print("Requesting Wayback's capture list. This can take a while.", flush=True)
        raw, _ = fetch(ARCHIVE + "/cdx/search/cdx?" + params, 32 << 20)
        pages = select(json.loads(raw))
        save(index, json.dumps(pages, indent=2))
    pages = json.loads(index.read_text(encoding="utf-8"))
    if entries:
        pages = [row for row in pages if row[0].startswith("Entry.")]
    print(len(pages), "candidate pages. Reading mechanics entries first.", flush=True)
    errors, files = [], []
    failed_in_a_row = 0
    for key, stamp, url in pages[:limit]:
        if page_key(url) != key or not re.fullmatch(r"\d{14}", stamp):
            raise ValueError("Invalid cached URL or timestamp")
        slug = re.sub(r"[^a-zA-Z0-9_.-]", "_", key)[:90]
        suffix = hashlib.sha256(url.encode()).hexdigest()[:12]
        path = cache / f"{slug}-{stamp}-{suffix}.txt"
        if not readable(path):
            print("Reading", key, stamp, flush=True)
            time.sleep(2)
            try:
                html, replay = fetch(f"{ARCHIVE}/web/{stamp}id_/{url}", 4 << 20)
                parser = Article()
                parser.feed(html)
                parser.close()
                body = parser.text()
                if len(body) < 20 or "Wayback Machine has not archived" in body:
                    raise ValueError("No usable article text")
                save(path, f"{key}\nOriginal  {url}\nReplay  {replay}\n\n{body}\n")
            except (ValueError, OSError) as exc:
                errors.append(f"{key}  {exc}")
                print(errors[-1], file=sys.stderr)
                failed_in_a_row += 1
                if failed_in_a_row >= 4 or (isinstance(exc, HTTPError) and exc.code == 403):
                    break
                continue
        failed_in_a_row = 0
        files.append(path)
    save(cache / "errors.log", "\n".join(errors))
    if not files:
        raise ValueError("No readable pages. See .puddleopedia/errors.log")
    archive = root / "Puddleopedia-reference.zip"
    temp = archive.with_suffix(".zip.tmp")
    with zipfile.ZipFile(temp, "w", zipfile.ZIP_DEFLATED) as output:
        for path in files:
            output.write(path, path.name)
        output.write(index, index.name)
    temp.replace(archive)
    print(f"Saved {len(files)} pages, {len(errors)} errors. Private copy at {archive}")
    return bool(errors)


if __name__ == "__main__":
    args = argparse.ArgumentParser(description=__doc__)
    scope = args.add_mutually_exclusive_group()
    scope.add_argument("--entries", action="store_true", help="Only encyclopedia articles in the Entry group")
    scope.add_argument("--all", action="store_true", help="Try every indexed article instead of the first 30")
    args.add_argument("--refresh", action="store_true", help="Update the cached capture list")
    options = args.parse_args()
    try:
        sys.exit(collect(ROOT, None if options.all or options.entries else 30, options.refresh, options.entries))
    except (ValueError, OSError) as error:
        sys.exit(f"Archive unavailable. {error}")
