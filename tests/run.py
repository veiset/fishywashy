"""Runs FishyWashy's tests outside the game: python tests/run.py [name ...]

Each tests/test_*.lua file runs in a fresh Lua 5.1 with the WoW stand-ins in wow_api.lua and the
addon loaded as the game loads it, from FishyWashy.toc. Give names, such as "stats", to run only
those files. Needs lupa: pip install lupa
"""
import glob
import os
import sys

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
    lines = read(os.path.join(ADDON, NAME + ".toc")).splitlines()
    return [line.strip().replace("\\", "/") for line in lines if line.strip().endswith(".lua")]


def run_file(path):
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    load = lua.eval(
        "function(src, name, ...) local f, e = loadstring(src, '@' .. name); "
        "if not f then error(e, 0) end; return f(...) end"
    )
    load(read(os.path.join(TESTS, "wow_api.lua")), "tests/wow_api.lua")
    load(read(os.path.join(TESTS, "framework.lua")), "tests/framework.lua")
    ns = lua.table()
    for file in addon_files():
        load(read(os.path.join(ADDON, file)), file, NAME, ns)
    lua.globals().ns = ns
    lua.globals().FireEvent("ADDON_LOADED", NAME)
    load(read(path), "tests/" + os.path.basename(path))
    return [(r.name, r.ok, r.err) for r in lua.globals().RESULTS.values()]


def main():
    wanted = sys.argv[1:]
    files = sorted(glob.glob(os.path.join(TESTS, "test_*.lua")))
    if wanted:
        files = [f for f in files if any(w in os.path.basename(f) for w in wanted)]
    passed = failed = 0
    for path in files:
        print(os.path.basename(path))
        try:
            results = run_file(path)
        except Exception as e:  # The file or the addon failed to load
            print(f"  ERROR {e}")
            failed += 1
            continue
        for name, ok, err in results:
            if ok:
                passed += 1
                print(f"  ok    {name}")
            else:
                failed += 1
                print(f"  FAIL  {name}\n        {err}")
    print(f"\n{passed} passed, {failed} failed")
    sys.exit(1 if failed or not files else 0)


if __name__ == "__main__":
    main()
