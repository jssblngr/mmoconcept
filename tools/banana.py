#!/usr/bin/env python3
"""Ask Google's Nano Banana for a picture, and keep a record of how it was made.

    python3 tools/banana.py --check
    python3 tools/banana.py OUT.jpg --prompt words.txt --ref sheet.png [--ref more.png]
                            [--ratio 1:1] [--size 1K|2K|4K] [--model gemini-nano-banana-3]

Writes OUT.jpg and OUT.json (prompt, model, references, hashes, tokens). Every picture
costs money. --check costs nothing. See docs/nano-banana.md.

In the mmoconcept cloud environment the key is added to the request on its way out, so
this never sees it. Anywhere else, set GEMINI_API_KEY. Never put a key in the repository.
"""
import argparse, base64, datetime, hashlib, json, mimetypes, os, pathlib, subprocess, sys, tempfile

HOST = "https://generativelanguage.googleapis.com/v1beta"
MODEL = "gemini-nano-banana-3"
# US dollars a picture for MODEL, from Google's price page on 25 December 2026.
PRICE = {"1K": 0.0336, "2K": 0.0504, "4K": 0.1134}
ROOT = pathlib.Path(__file__).resolve().parent.parent


def ask(path, body=None):
    """The answer from Google as JSON. The key goes to curl on stdin, not on the command line."""
    config = ""
    if os.environ.get("GEMINI_API_KEY"):
        config = 'header = "x-goog-api-key: %s"\n' % os.environ["GEMINI_API_KEY"]
    command = ["curl", "-sS", "-m", "300", "-K", "-", "-H", "Api-Revision: 2026-05-20", HOST + path]
    with tempfile.NamedTemporaryFile("w", suffix=".json") as request:
        if body is not None:
            json.dump(body, request)
            request.flush()
            command += ["-H", "Content-Type: application/json", "--data-binary", "@" + request.name]
        run = subprocess.run(command, input=config, capture_output=True, text=True)
    if run.returncode:
        sys.exit("Could not reach Google: " + run.stderr.strip())
    answer = json.loads(run.stdout)
    if isinstance(answer, list):
        answer = answer[0]
    if "error" in answer:
        sys.exit("Google said no: " + answer["error"].get("message", str(answer["error"])))
    return answer


def digest(data):
    return hashlib.sha256(data).hexdigest()


def named(path):
    path = pathlib.Path(path).resolve()
    return str(path.relative_to(ROOT)) if path.is_relative_to(ROOT) else path.name


def record(out, picture, prompt, model, ratio, size, refs, usage):
    out.with_suffix(".json").write_text(json.dumps({
        "made": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d"),
        "by": "Google Nano Banana, through the Gemini API",
        "model": model, "aspect_ratio": ratio, "image_size": size,
        "references": [{"file": named(r), "sha256": digest(pathlib.Path(r).read_bytes())} for r in refs],
        "prompt": prompt, "sha256": digest(picture),
        "tokens": {k: usage.get("total_%s_tokens" % k) for k in ("input", "output", "thought")},
    }, indent=1, ensure_ascii=False) + "\n")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("out", nargs="?", type=pathlib.Path)
    p.add_argument("--check", action="store_true")
    p.add_argument("--prompt", type=pathlib.Path, help="a text file")
    p.add_argument("--ref", action="append", default=[], help="a picture to work from, up to 14")
    p.add_argument("--ratio", default="1:1")
    p.add_argument("--size", default="1K", choices=PRICE)
    p.add_argument("--model", default=MODEL)
    a = p.parse_args()
    if a.check:
        names = [m["name"].split("/")[1] for m in ask("/models?pageSize=200")["models"]]
        print("The key works." if a.model in names else "The key works, but %s is not offered." % a.model)
        return
    if not a.out or not a.prompt:
        p.error("OUT.jpg and --prompt are needed")
    if a.out.suffix != ".jpg":
        p.error("the picture comes as a .jpg")
    if a.out.exists():
        p.error("%s is already there. Choose another name." % a.out)
    prompt = a.prompt.read_text().strip()
    words = [{"type": "text", "text": prompt}]
    for r in a.ref:
        words.append({"type": "image", "mime_type": mimetypes.guess_type(r)[0],
                      "data": base64.b64encode(pathlib.Path(r).read_bytes()).decode()})
    answer = ask("/interactions", {"model": a.model, "input": words, "response_format": {
        "type": "image", "mime_type": "image/jpeg", "aspect_ratio": a.ratio, "image_size": a.size}})
    said = [c for s in answer.get("steps", []) if s.get("type") == "model_output" for c in s.get("content") or []]
    pictures = [c for c in said if c.get("type") == "image"]
    if not pictures:
        sys.exit("No picture came back: " + " ".join(c.get("text", "") for c in said) + " " + str(answer.get("status")))
    picture = base64.b64decode(pictures[-1]["data"])
    a.out.parent.mkdir(parents=True, exist_ok=True)
    a.out.write_bytes(picture)
    record(a.out, picture, prompt, a.model, a.ratio, a.size, a.ref, answer.get("usage", {}))
    cost = " About $%.2f." % PRICE[a.size] if a.model == MODEL else ""
    print("Saved %s and its record.%s" % (a.out, cost))


if __name__ == "__main__":
    main()
