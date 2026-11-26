"""UE4SS のクラッシュダンプ(crash_*.dmp)から、例外の種類・発生場所(モジュール + オフセット)と
スタック上に残っている戻り先らしきアドレスを、モジュールごとに表示する。
python tools/crash/analyze_dump.py <dmp>
"""
import struct
import sys

from minidump.minidumpfile import MinidumpFile


def main(path):
    md = MinidumpFile.parse(path)
    mods = sorted(((m.baseaddress, m.baseaddress + m.size, m.name.split("\\")[-1]) for m in md.modules.modules))

    def where(addr):
        for b, e, n in mods:
            if b <= addr < e:
                return f"{n}+0x{addr - b:x}"
        return None

    exc = md.exception.exception_records[0]
    rec = exc.ExceptionRecord
    print("exception code:", hex(rec.ExceptionCode if isinstance(rec.ExceptionCode, int) else rec.ExceptionCode.value),
          "at", hex(rec.ExceptionAddress), where(rec.ExceptionAddress))
    print("params:", [hex(x) for x in rec.ExceptionInformation[:rec.NumberParameters]])
    tid = exc.ThreadId
    reader = md.get_reader()
    # 例外が起きた時点のレジスタ(例外ストリームの ThreadContext。x64 CONTEXT 構造体)
    loc = exc.ThreadContext
    with open(path, "rb") as f:
        f.seek(loc.Rva)
        raw = f.read(loc.DataSize)
    regs = {}
    names = ["Rax", "Rcx", "Rdx", "Rbx", "Rsp", "Rbp", "Rsi", "Rdi", "R8", "R9", "R10", "R11", "R12", "R13", "R14", "R15", "Rip"]
    for i, n in enumerate(names):
        regs[n] = struct.unpack_from("<Q", raw, 0x78 + i * 8)[0]
    ctx = True
    if ctx is not None:
        rip, rsp = regs["Rip"], regs["Rsp"]
        print("thread", tid, "rip", hex(rip), where(rip), "rsp", hex(rsp))
        for r in names[:-1]:
            v = regs[r]
            print(f"  {r}={v:#x} {where(v) or ''}")
        try:
            data = reader.read(rsp, 0x2000)
        except Exception as e:  # noqa: BLE001
            print("stack read failed", e)
            return
        print("stack return-address candidates:")
        n = 0
        for i in range(0, len(data) - 8, 8):
            v = struct.unpack_from("<Q", data, i)[0]
            w = where(v)
            if w and not w.startswith("ntdll") and not w.startswith("KERNEL"):
                print(f"  [rsp+0x{i:x}] {w}")
                n += 1
                if n > 60:
                    break


if __name__ == "__main__":
    main(sys.argv[1])
