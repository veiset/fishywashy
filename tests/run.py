"""Runs FishyWashy's tests outside the game.

    python tests/run.py              every test
    python tests/run.py skill ui     only the files with "skill" or "ui" in their name
    python tests/run.py -v           also list the tests that pass

Each test in tests/test_*.lua runs in its own fresh Lua 5.1, with the WoW stand-ins in
wow_api.lua and the addon loaded as the game loads it, from FishyWashy.toc.
Needs lupa: pip install lupa
"""
import glob
import os
import sys
import time

try:
    from lupa import lua51
except ImportError:
    sys.exit("The tests need lupa, a Lua 5.1 for Python: pip install lupa")

TESTS = os.path.dirname(os.path.abspath(__file__))
ADDON = os.path.dirname(TESTS)
NAME = "FishyWashy"


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def addon_files():
    """The addon's Lua files and their source, in the .toc's order."""
    lines = read(os.path.join(ADDON, NAME + ".toc")).splitlines()
    names = [line.strip().replace("\\", "/") for line in lines if line.strip().endswith(".lua")]
    return [(name, read(os.path.join(ADDON, name))) for name in names]


def run(path, source, files, only=None):
    """Runs a test file in a fresh Lua: its test number `only`, or none to just list them.

    Returns [(name, ran, ok, error)] for every test in the file.
    """
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    load = lua.eval(
        "function(src, name) local f, e = loadstring(src, '@' .. name); "
        "if not f then error(e, 0) end; return f() end"
    )
    load(read(os.path.join(TESTS, "wow_api.lua")), "tests/wow_api.lua")
    load(read(os.path.join(TESTS, "framework.lua")), "tests/framework.lua")
    g = lua.globals()
    g.ADDON = lua.table(name=NAME, files=lua.table(*[lua.table(name=n, source=s) for n, s in files]))
    g.RUN_ONLY = only
    g.LoadAddon()
    load(source, "tests/" + os.path.basename(path))
    return [(r.name, bool(r.ran), bool(r.ok), r.err) for r in g.RESULTS.values()]


def main():
    args = sys.argv[1:]
    verbose = "-v" in args
    wanted = [a for a in args if not a.startswith("-")]
    paths = sorted(glob.glob(os.path.join(TESTS, "test_*.lua")))
    if wanted:
        paths = [p for p in paths if any(w in os.path.basename(p) for w in wanted)]
    if not paths:
        sys.exit("No test files match")

    files = addon_files()
    started = time.time()
    passed, failures = 0, []
    for path in paths:
        name = os.path.basename(path)
        source = read(path)
        try:
            tests = run(path, source, files)
            if not tests:
                raise Exception("no tests in the file")
        except Exception as e:  # The addon or the test file doesn't load
            failures.append((name, "(loading)", str(e)))
            print(f"FAIL  {name}: doesn't load")
            continue
        results = []
        for number, (test_name, _, _, _) in enumerate(tests, 1):
            try:
                _, ran, ok, err = run(path, source, files, number)[number - 1]
                if not ran:
                    ok, err = False, "the test didn't run"
            except Exception as e:
                ok, err = False, str(e)
            results.append((test_name, ok, err))
        failed = [r for r in results if not r[1]]
        passed += len(results) - len(failed)
        failures += [(name, test_name, err) for test_name, _, err in failed]
        print(f"{'FAIL' if failed else 'ok  '}  {name}: {len(results) - len(failed)}/{len(results)}")
        if verbose:
            for test_name, ok, _ in results:
                print(f"        {'ok  ' if ok else 'FAIL'}  {test_name}")

    for name, test_name, err in failures:
        print(f"\nFAIL  {name}: {test_name}")
        for line in str(err).splitlines():
            print(f"      {line}")
    print(f"\n{passed} passed, {len(failures)} failed in {time.time() - started:.1f}s")
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    main()
