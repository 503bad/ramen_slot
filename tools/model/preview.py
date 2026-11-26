"""OBJ の簡易プレビュー(matplotlib)。面の巻き順(右手系で反時計回り = 外向き)も検査する。
python tools/model/preview.py out.png
"""
import math
import os
import sys

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.collections import PolyCollection  # noqa: E402
import numpy as np  # noqa: E402

SRC = os.path.join(os.path.dirname(__file__), "..", "..", "ue", "source")
COL = {"Black": "#181A1F", "Red": "#B72C2C", "Gold": "#D5A441", "Seat": "#A82B32", "Dark": "#090B0F",
       "Button": "#E3443D", "Line": "#FF2A1F", "Sign": "#E0B060", "Reel_L": "#FFF6DF", "Reel_C": "#FFF6DF", "Reel_R": "#FFF6DF"}


def load(path, offset=(0, 0, 0)):
    v, vn, faces = [], [], []
    mat = None
    bad = 0
    for line in open(path):
        p = line.split()
        if not p:
            continue
        if p[0] == "v":
            x, y, z = map(float, p[1:4])
            v.append((x + offset[0], -y + offset[1], z + offset[2]))  # OBJ → UE
        elif p[0] == "vn":
            vn.append(tuple(map(float, p[1:4])))
        elif p[0] == "usemtl":
            mat = p[1]
        elif p[0] == "f":
            idx = [tuple(int(a) for a in q.split("/")) for q in p[1:]]
            # 巻き順の検査は OBJ 座標で(UE 座標の逆変換)
            pts = [np.array([v[i[0] - 1][0] - offset[0], -(v[i[0] - 1][1] - offset[1]), v[i[0] - 1][2] - offset[2]]) for i in idx]
            n = np.cross(pts[1] - pts[0], pts[2] - pts[0])
            nn = np.array(vn[idx[0][2] - 1])
            if np.dot(n, nn) < 0 and np.linalg.norm(n) > 1e-9:
                bad += 1
            faces.append(([v[i[0] - 1] for i in idx], mat))
    return faces, bad


def render(ax, faces, view, title):
    eye = np.array(view["eye"], dtype=float)
    target = np.array(view["target"], dtype=float)
    fwd = target - eye
    fwd /= np.linalg.norm(fwd)
    up0 = np.array([0, 0, 1.0]) if abs(fwd[2]) < 0.99 else np.array([0, -1.0, 0])
    right = np.cross(up0, fwd)  # 左手系(UE)では +X 前・+Z 上のとき右 = +Y
    right = -right if view.get("flip") else right
    right /= np.linalg.norm(right)
    up = np.cross(fwd, right)
    up = up / np.linalg.norm(up)
    if np.dot(up, up0) < 0:
        up = -up
    light = np.array([-0.5, 0.3, 0.8])
    light /= np.linalg.norm(light)
    polys, cols, depth = [], [], []
    ortho = view.get("ortho", False)
    for pts, mat in faces:
        P = np.array(pts)
        c = P.mean(axis=0)
        n = np.cross(P[1] - P[0], P[2] - P[0])  # Y 反転の鏡映のため、UE の数値上の外積は外向きの逆
        if np.linalg.norm(n) < 1e-9:
            continue
        n = -n / np.linalg.norm(n)
        d = fwd if ortho else (c - eye) / np.linalg.norm(c - eye)
        if np.dot(n, d) >= 0:
            continue  # 裏面
        rel = P - eye
        z = rel @ fwd
        if ortho:
            xy = np.stack([rel @ right, rel @ up], axis=1)
        else:
            if (z <= 1).any():
                continue
            xy = np.stack([rel @ right / z, rel @ up / z], axis=1)
        shade = 0.45 + 0.55 * max(0.0, float(np.dot(n, light)))
        base = np.array(matplotlib.colors.to_rgb(COL.get(mat, "#888888")))
        polys.append(xy)
        cols.append(np.clip(base * shade + 0.04, 0, 1))
        depth.append(float(c @ fwd))
    order = np.argsort(depth)[::-1]
    ax.add_collection(PolyCollection([polys[i] for i in order], facecolors=[cols[i] for i in order], edgecolors="none"))
    ax.autoscale()
    ax.set_aspect("equal")
    ax.set_title(title)
    ax.axis("off")


def main(out):
    faces, bad = load(os.path.join(SRC, "SM_RamenSlot_Body.obj"))
    for k, y in (("L", -15), ("C", 0), ("R", 15)):
        f2, b2 = load(os.path.join(SRC, f"SM_RamenSlot_Reel_{k}.obj"), (22, y, 118))
        faces += f2
        bad += b2
    print("faces", len(faces), "winding mismatches", bad)
    views = [
        ({"eye": (-500, 0, 90), "target": (0, 0, 90), "ortho": True}, "front (-X)"),
        ({"eye": (0, -500, 90), "target": (0, 0, 90), "ortho": True}, "side (from -Y)"),
        ({"eye": (0, 0, 600), "target": (0, 0, 0), "ortho": True}, "top"),
        ({"eye": (-150, -110, 170), "target": (10, 0, 90)}, "perspective"),
        ({"eye": (-42, 0, 115), "target": (20, 0, 112)}, "seated eye (-42,0,115)"),
        ({"eye": (180, 120, 200), "target": (0, 0, 80)}, "back"),
    ]
    fig, axs = plt.subplots(2, 3, figsize=(18, 13))
    for ax, (v, t) in zip(axs.flat, views):
        render(ax, faces, v, t)
    fig.tight_layout()
    fig.savefig(out, dpi=70)
    print("->", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "preview.png")
