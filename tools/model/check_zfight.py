"""ちらつき(Z ファイティング)の検査: 同じ平面上で同じ向きを向き、面積が重なる軸平行の四角形の組を探す。
python tools/model/check_zfight.py   (ue/source/SM_RamenSlot_Body.obj を検査。見つかれば終了コード 1)
"""
import os
import sys

SRC = os.path.join(os.path.dirname(__file__), "..", "..", "ue", "source", "SM_RamenSlot_Body.obj")
EPS = 0.02   # この距離(cm)以内の平行な面は同じ平面とみなす(0.02cm 未満の差は深度の精度で区別できない)
MIN_OVERLAP = 0.01  # cm^2


def load(path):
    v, vn, faces, mat = [], [], [], None
    for line in open(path):
        p = line.split()
        if not p:
            continue
        if p[0] == "v":
            v.append(tuple(map(float, p[1:4])))
        elif p[0] == "vn":
            vn.append(tuple(map(float, p[1:4])))
        elif p[0] == "usemtl":
            mat = p[1]
        elif p[0] == "f":
            idx = [tuple(int(a) for a in q.split("/")) for q in p[1:]]
            faces.append(([v[i[0] - 1] for i in idx], vn[idx[0][2] - 1], mat))
    return faces


def main():
    quads = []
    for pts, n, mat in load(SRC):
        ax = [i for i in range(3) if abs(abs(n[i]) - 1) < 1e-6]
        if len(pts) != 4 or not ax:
            continue
        a = ax[0]
        others = [i for i in range(3) if i != a]
        lo = [min(p[i] for p in pts) for i in others]
        hi = [max(p[i] for p in pts) for i in others]
        quads.append((a, 1 if n[a] > 0 else -1, pts[0][a], lo, hi, mat))
    bad = 0
    for i in range(len(quads)):
        a1, s1, d1, lo1, hi1, m1 = quads[i]
        for j in range(i + 1, len(quads)):
            a2, s2, d2, lo2, hi2, m2 = quads[j]
            if a1 != a2 or s1 != s2 or abs(d1 - d2) > EPS:
                continue
            w = min(hi1[0], hi2[0]) - max(lo1[0], lo2[0])
            h = min(hi1[1], hi2[1]) - max(lo1[1], lo2[1])
            if w > 0 and h > 0 and w * h > MIN_OVERLAP:
                bad += 1
                axis = "XYZ"[a1]
                print(f"重なり: {axis}={d1:.2f} 向き{'+' if s1 > 0 else '-'}  {m1} と {m2}  {w:.2f} x {h:.2f}")
    print("重なっている面の組:", bad)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
