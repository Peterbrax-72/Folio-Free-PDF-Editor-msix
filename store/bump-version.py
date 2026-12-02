#!/usr/bin/env python3
"""Bump the app version everywhere at once: python3 store/bump-version.py 0.2.0"""
import json, re, sys, pathlib

if len(sys.argv) != 2 or not re.fullmatch(r"\d+\.\d+\.\d+", sys.argv[1]):
    sys.exit("Usage: python3 store/bump-version.py X.Y.Z")
v = sys.argv[1]
root = pathlib.Path(__file__).resolve().parent.parent

def sub_once(path, pattern, repl, flags=0):
    p = root / path
    if not p.exists():
        print("skip (missing):", path)
        return
    t = p.read_text(encoding="utf-8")
    n, c = re.subn(pattern, repl, t, count=1, flags=flags)
    if c != 1:
        sys.exit(f"Could not find the version in {path}")
    p.write_text(n, encoding="utf-8")
    print("updated", path)

def json_file(path, fn):
    p = root / path
    if not p.exists():
        print("skip (missing):", path)
        return
    d = json.loads(p.read_text(encoding="utf-8"))
    fn(d)
    p.write_text(json.dumps(d, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print("updated", path)

json_file("package.json", lambda d: d.__setitem__("version", v))
def lock(d):
    d["version"] = v
    if "" in d.get("packages", {}):
        d["packages"][""]["version"] = v
json_file("package-lock.json", lock)
json_file("src-tauri/tauri.conf.json", lambda d: d.__setitem__("version", v))
sub_once("src-tauri/Cargo.toml", r'(?m)^version = "[^"]+"', f'version = "{v}"')
sub_once("src-tauri/Cargo.lock", r'(name = "folio"\nversion = ")[^"]+(")', rf"\g<1>{v}\g<2>")
sub_once("ui/index.html", r"const APP_VERSION='[^']+'", f"const APP_VERSION='{v}'")
print("Version is now", v, "(MSIX will use", v + ".0)")
