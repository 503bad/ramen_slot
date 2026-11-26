"""Lua の文字列リテラル中の不正なエスケープ(例: "Scripts\dev")を検出する簡易チェッカー。
python tools/check_lua_escapes.py  (mod/RamenSlot/Scripts と tools/probe の .lua を検査)
"""
import glob
import os
import sys

ROOT = os.path.join(os.path.dirname(__file__), "..")
VALID = set("abfnrtvz\\\"'xu0123456789\n")


def check(path):
    bad = 0
    src = open(path, encoding="utf-8").read()
    i, n, line = 0, len(src), 1
    while i < n:
        c = src[i]
        if c == "\n":
            line += 1
        if src.startswith("--", i):
            if src.startswith("--[[", i):
                j = src.find("]]", i)
            else:
                j = src.find("\n", i)
            j = n if j < 0 else j
            line += src.count("\n", i, j)
            i = j
            continue
        if src.startswith("[[", i):
            j = src.find("]]", i)
            j = n if j < 0 else j + 2
            line += src.count("\n", i, j)
            i = j
            continue
        if c in "\"'":
            q = c
            i += 1
            while i < n and src[i] != q:
                if src[i] == "\\":
                    if src[i + 1] not in VALID:
                        print(f"{path}:{line}: invalid escape \\{src[i + 1]}")
                        bad += 1
                    i += 2
                    continue
                if src[i] == "\n":
                    print(f"{path}:{line}: unterminated string")
                    bad += 1
                    break
                i += 1
        i += 1
    return bad


total = 0
for f in glob.glob(os.path.join(ROOT, "mod", "RamenSlot", "Scripts", "*.lua")) + glob.glob(os.path.join(ROOT, "tools", "probe", "*.lua")):
    total += check(f)
print("invalid escapes:", total)
sys.exit(1 if total else 0)
