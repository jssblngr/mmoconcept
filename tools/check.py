#!/usr/bin/env python3
"""Runs the tests and says what failed. GitHub does it for every change (.github/workflows/tests.yml).

    python3 tools/check.py                     every suite, two side by side
    python3 tools/check.py combat blows        only these
    python3 tools/check.py --together          the tools/*.sh with a server and two players
    python3 tools/check.py --part 2/6          the second of six equal shares
    python3 tools/check.py --list              what there is, how long it takes, what is left out

What there is to run stands in tools/checks.txt. Linux only: elsewhere a test would write where
your own travellers are kept. Import the project first (godot --headless --import, in game/).
Set GODOT to the program if it isn't called godot.
"""
import argparse, concurrent.futures, fnmatch, os, pathlib, re, signal, subprocess, sys, tempfile, time

ROOT = pathlib.Path(__file__).resolve().parent.parent
GAME = ROOT / "game"
USUAL = 15            # seconds, for a suite nobody has given a line
BAD = re.compile(r"SCRIPT ERROR|Parse Error|\bFAIL\b")
# When a script won't load, a test that needs it neither fails nor ends.
BROKEN = re.compile(r"Parse Error|Compile Error|Compilation failed")
PATIENCE = 15         # seconds more, to say the rest


def plan():
    run, together, leave, meant = {}, {}, [], {}
    for number, line in enumerate((ROOT / "tools/checks.txt").read_text().splitlines(), 1):
        words = line.split()
        if not words or line.startswith("#"):
            continue
        if words[0] == "run" and len(words) >= 3:
            run[words[1]] = (int(words[2]), words[3:])
        elif words[0] == "together" and len(words) == 3:
            together[words[1]] = (int(words[2]), [])
        elif words[0] == "meant" and len(words) >= 4:
            meant[words[1]] = int(words[2])
        elif words[0] == "leave" and len(words) >= 3:
            leave.append((words[1], " ".join(words[2:])))
        else:
            sys.exit(f"tools/checks.txt line {number} says nothing I know: {line}")
    there = {p.stem for p in (GAME / "tests").glob("*.gd")}
    left = {}
    for name in sorted(there):
        for pattern, why in leave:
            if fnmatch.fnmatchcase(name, pattern):
                left[name] = why
                break
    # A line for something that is gone would quietly test nothing.
    gone = [n for n in [*run, *meant] if n not in there]
    gone += [n for n in together if not (ROOT / f"tools/{n}.sh").exists()]
    gone += [p for p, _ in leave if not fnmatch.filter(there, p)]
    if gone:
        sys.exit("tools/checks.txt names what isn't there: " + ", ".join(gone))
    suites = {n: run.get(n, (USUAL, [])) for n in there if n not in left}
    return suites, together, left, meant


def share(things, which, of):
    """The longest first, each to whoever has least to do. The same every time."""
    piles = [[0, i, []] for i in range(of)]
    for name in sorted(things, key=lambda n: (-things[n][0], n)):
        least = min(piles)
        least[0] += things[name][0]
        least[2].append(name)
    return piles[which - 1][2]


def one(name, words, together, limit, logs, meant=0):
    log = logs / f"{name}.log"
    home = tempfile.mkdtemp(prefix="shared.", dir="/tmp")
    godot = os.environ.get("GODOT", "godot")
    if together:
        what, where = ["sh", f"tools/{name}.sh"], ROOT
    else:
        what, where = [godot, "--headless", "-s", f"tests/{name}.gd", *words], GAME
    began = time.monotonic()
    with open(log, "wb") as out:
        # A group of its own, so that a server it started goes with it.
        job = subprocess.Popen(what, cwd=where, stdout=out, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                               env={**os.environ, "XDG_DATA_HOME": home}, start_new_session=True)
        code, stuck = None, 0.0
        while code is None and time.monotonic() - began < limit and not (stuck and time.monotonic() - stuck > PATIENCE):
            try:
                code = job.wait(1)
            except subprocess.TimeoutExpired:
                if not stuck and BROKEN.search(log.read_text(errors="replace")):
                    stuck = time.monotonic()
        try:
            os.killpg(job.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        job.wait()
    lines = log.read_text(errors="replace").splitlines()
    wrong = [line.strip() for line in lines if BAD.search(line)]
    if len(wrong) == meant:
        wrong = []
    if code is None:
        wrong.append("a script has a mistake in it, and Godot never ends then" if stuck else f"not done after {limit} seconds")
    elif code:
        wrong.append(f"ended with {code}")
    return wrong, time.monotonic() - began, lines


def main():
    suites, together, left, meant = plan()
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument("names", nargs="*")
    ask.add_argument("--together", action="store_true")
    ask.add_argument("--part", default="1/1")
    ask.add_argument("--jobs", type=int, default=2)
    ask.add_argument("--limit", type=int, default=600, help="seconds for each")
    ask.add_argument("--logs", default=str(ROOT / "dist/checks"))
    ask.add_argument("--list", action="store_true")
    given = ask.parse_args()
    things = together if given.together else suites
    if given.names:
        for name in given.names:
            if name not in things:
                sys.exit(f"{name}: " + (f"left out, {left[name]}" if name in left else "no such test"))
        things = {n: things[n] for n in given.names}
    which, of = (int(n) for n in given.part.split("/"))
    if not 1 <= which <= of:
        sys.exit("--part 2/6 is the second of six")
    mine = share(things, which, of)
    if given.list:
        for name in mine:
            print(f"{things[name][0]:5} s  {name}")
        print(f"\n{len(mine)} to run. Left out:")
        for name, why in left.items():
            print(f"         {name}: {why}")
        return
    if sys.platform != "linux":
        sys.exit("These run on Linux only: here they would write where your own travellers are kept.")
    logs = pathlib.Path(given.logs)
    logs.mkdir(parents=True, exist_ok=True)
    on_github = os.environ.get("GITHUB_ACTIONS") == "true"
    # With a server and two players a crowded computer skips steps, and that looks like a fault.
    jobs = 1 if given.together else given.jobs
    failed, unsteady = {}, {}

    def go(name):
        wrong, took, lines = one(name, things[name][1], given.together, given.limit, logs,
                                 0 if given.together else meant.get(name, 0))
        first = wrong
        if wrong and given.together:
            # They play in real time, so a slow moment can spoil one. Once more, and never in silence.
            wrong, took, lines = one(name, [], True, given.limit, logs)
        return name, wrong, took, lines, first

    with concurrent.futures.ThreadPoolExecutor(jobs) as pool:
        for done in concurrent.futures.as_completed([pool.submit(go, name) for name in mine]):
            name, wrong, took, lines, first = done.result()
            print(f"{'FAILED' if wrong else 'ok':7} {name:18} {took:4.0f} s", flush=True)
            if wrong:
                failed[name] = wrong
                print("::group::" + name if on_github else "", *lines[-60:], sep="\n")
                print("::endgroup::" if on_github else "", flush=True)
            elif first:
                unsteady[name] = first
    print()
    for name, wrong in sorted(unsteady.items()):
        text = f"{name} failed once and then passed: {wrong[0][:200]}"
        print(f"::warning::{text}" if on_github else text)
    for name, wrong in sorted(failed.items()):
        text = f"{name}: " + " · ".join(w[:200] for w in wrong[:3])
        print(f"::error::{text}" if on_github else f"FAILED {text}")
    print(f"{len(mine) - len(failed)} of {len(mine)} passed")
    if on_github and "GITHUB_STEP_SUMMARY" in os.environ:
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as page:
            for name, wrong in sorted(failed.items()):
                page.write(f"- ❌ **{name}** · {wrong[0][:300]}\n")
            for name in sorted(unsteady):
                page.write(f"- ⚠️ **{name}** passed at the second try\n")
            if not failed:
                page.write(f"- ✅ {len(mine)} passed: {', '.join(sorted(mine))}\n")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
