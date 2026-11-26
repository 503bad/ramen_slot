"""MOD の Lua が参照しているグローバル名を luac -l で調べ、許可リストに無いもの(定義し忘れ・書き間違い)を報告する。
python tools/check_lua_globals.py   (build_luac\\Release\\luac.exe が必要。問題があれば終了コード 1)
"""
import glob
import os
import re
import subprocess
import sys

ROOT = os.path.join(os.path.dirname(__file__), "..")
LUAC = os.path.join(ROOT, "build_luac", "Release", "luac.exe")
ALLOWED = {
    # Lua 標準
    "_G", "assert", "debug", "error", "io", "ipairs", "load", "math", "next", "os", "pairs", "pcall", "print",
    "require", "select", "string", "table", "tonumber", "tostring", "type", "xpcall", "package",
    # UE4SS
    "FindAllOf", "FindFirstOf", "FName", "FText", "LoopInGameThreadWithDelay", "StaticFindObject",
    # この MOD の C++ 部分(native/RamenSlotNative)
    "RamenSlotCloneRow",
}


def main():
    bad = 0
    for f in sorted(glob.glob(os.path.join(ROOT, "mod", "RamenSlot", "Scripts", "*.lua"))):
        out = subprocess.run([LUAC, "-l", "-p", f], capture_output=True, text=True, encoding="utf-8", errors="replace").stdout
        names = set(re.findall(r'_ENV "([A-Za-z_0-9]+)"', out))
        unknown = sorted(names - ALLOWED)
        if unknown:
            bad += 1
            print(f"{os.path.basename(f)}: 許可リストに無いグローバル: {', '.join(unknown)}")
    print("unknown globals:", bad)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
