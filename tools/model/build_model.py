"""スロット筐体+スツールのモデルを docs/design/three_view_spec.md の部品表どおりに組み立て、OBJ で書き出す。

出力(ue/source/):
  SM_RamenSlot_Body.obj … リール以外すべて(原点 = 床面中心、+X = プレイヤーが筐体を見る向き)
  SM_RamenSlot_Reel_{L,C,R}.obj … リール 1 本(原点 = リール中心、軸 Y、直径 28、幅 13)。
                                    材質スロット名でリールごとの帯テクスチャを割り当てる
マテリアルのスロット名(ue/scripts/create_assets.py と合わせる):
  Black / Red / Gold / Seat / Dark / Button / Sign / Reel_L / Reel_C / Reel_R
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from meshkit import Mesh  # noqa: E402

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "ue", "source")


def sphere(m, mat, c, r, seg=16, rings=10):
    for i in range(rings):
        t0, t1 = math.pi * i / rings, math.pi * (i + 1) / rings
        for j in range(seg):
            p0, p1 = 2 * math.pi * j / seg, 2 * math.pi * (j + 1) / seg

            def pt(t, p):
                n = (math.sin(t) * math.cos(p), math.sin(t) * math.sin(p), math.cos(t))
                return [c[k] + n[k] * r for k in range(3)], n
            a, na = pt(t0, p0)
            b, nb = pt(t1, p0)
            cc, nc = pt(t1, p1)
            d, nd = pt(t0, p1)
            if i > 0:
                m.tri_smooth(mat, [a, b, cc], [(0, 0)] * 3, [na, nb, nc])
            if i < rings - 1:
                m.tri_smooth(mat, [a, cc, d], [(0, 0)] * 3, [na, nc, nd])


def quad_facing_minus_x(m, mat, x, yc, zc, w, h):
    """-X を向いた長方形(テクスチャを 0..1 で貼る)。画像の右 = +Y、上 = +Z。"""
    y0, y1, z0, z1 = yc - w / 2, yc + w / 2, zc - h / 2, zc + h / 2
    m.poly(mat, [(x, y0, z0), (x, y1, z0), (x, y1, z1), (x, y0, z1)],
           [(0, 1), (1, 1), (1, 0), (0, 0)], (-1, 0, 0))


# 操作パネルの傾き: パネル面が水平から 60 度起きて、ほぼ正面(プレイヤー側)を向く
PANEL_PITCH = 30.0


def control_panel():
    """操作パネル(停止ボタン 3 個とレバー)。パネル面が -X を向いた状態で作り、merge で傾けて置く。
    原点 = パネル面の中心。幅(Y)55.6(棚の側面と面が重ならないよう少し狭く)、高さ 16、厚み 3(+X 側へ)。"""
    m = Mesh()
    m.box("Red", (1.5, 0, 0), (3, 55.6, 16))
    m.box("Gold", (-0.15, 0, -7.6), (0.3, 55.2, 0.8))
    for y in (-15, 0, 15):
        m.cylinder("Gold", (-0.4, y, -1.5), 3, 0.8, axis='x', seg=20)
        m.cylinder("Button", (-1.3, y, -1.5), 2.5, 1.8, axis='x', seg=20)
    # レバー: 台座からプレイヤー側へ突き出す
    m.cylinder("Black", (-0.5, -23, 2.5), 2.5, 1, axis='x', seg=16)
    m.cylinder("Gold", (-4.5, -23, 2.5), 0.6, 7, axis='x', seg=10)
    sphere(m, "Seat", (-8.6, -23, 2.5), 2)
    return m


def body():
    m = Mesh()
    B, R, G, S, D, BT = "Black", "Red", "Gold", "Seat", "Dark", "Button"
    # 4.1 台座・筐体
    m.box(B, (0, 0, 1.5), (120, 60, 3))
    m.box(B, (34, 0, 49.5), (52, 58, 93))
    m.box(B, (58.5, 0, 125), (3, 58, 58))
    # 上部の側板・天板は正面の化粧帯(X 8〜10)の後ろから始める(正面 X=8 で面が重なるとちらつくため)
    m.box(B, (33.5, -27.5, 125), (47, 3, 58))
    m.box(B, (33.5, 27.5, 125), (47, 3, 58))
    m.box(B, (33.5, 0, 152.5), (47, 52, 3))  # 天板は側板・背板の内側に収める
    m.box(R, (9, 0, 98.5), (2, 58, 5))
    m.box(R, (9, 0, 144.5), (2, 58, 19))
    m.box(R, (9, -26, 118), (2, 6, 34))
    m.box(R, (9, 26, 118), (2, 6, 34))
    m.box(R, (7.8, 0, 36), (0.4, 50, 58))
    # 側面の金の縁取り(図の側面にある縦の金線)
    for y in (-29.1, 29.1):
        m.box(G, (9, y * 29.2 / 29.1, 78), (2.2, 0.4, 150))
    # 4.2 看板・窓・暗幕
    m.box(G, (34, 0, 167), (48, 60, 26))
    # 看板の発光面(赤い箱は看板の絵と重なってちらつくので作らず、絵の板だけにする)
    quad_facing_minus_x(m, "Sign", 9.5, 0, 167, 56, 22)
    m.box(G, (7, 0, 136), (2, 50, 2))
    m.box(G, (7, 0, 100), (2, 50, 2))
    m.box(G, (7, -24, 118), (2, 2, 34))
    m.box(G, (7, 24, 118), (2, 2, 34))
    m.box(D, (37, 0, 118), (1, 50, 38))
    # 窓の上下(リール空間の天井と床。中を暗くする)
    m.box(D, (22.5, 0, 136.5), (27, 50, 1))
    m.box(D, (22.5, 0, 99.5), (27, 50, 1))
    for y in (-7.5, 7.5):
        m.box(G, (7.9, y, 118), (0.3, 0.7, 34))
    # 当たりのライン(1 ライン): リールの前を横切る赤い発光の線と、左右の目印
    m.box("Line", (7.0, 0, 118), (0.3, 46, 0.5))
    for y in (-24, 24):
        m.box("Line", (5.6, y, 118), (0.6, 1.5, 1.5))
    # 4.3 操作パネル・受け皿
    # 操作棚(奥の部分)。正面は手前に傾けた操作パネルで覆う
    m.box(R, (9, 0, 87), (14, 56, 6))
    m.merge(control_panel(), offset=(-1, 0, 85), pitch=PANEL_PITCH)
    m.box(B, (3, 0, 60.75), (14, 42, 1.5))
    m.box(G, (-3.25, 0, 64.75), (1.5, 42, 6.5))
    m.box(B, (9.25, 0, 64.75), (1.5, 42, 6.5))
    m.box(G, (3, -20.25, 64.75), (11, 1.5, 6.5))
    m.box(G, (3, 20.25, 64.75), (11, 1.5, 6.5))
    # 4.4 スツール
    m.cylinder(B, (-42, 0, 5), 15, 4, axis='z', seg=32)
    m.cylinder(B, (-42, 0, 24.5), 3, 35, axis='z', seg=16)
    m.cylinder(G, (-42, 0, 41), 17, 2, axis='z', seg=32)
    m.cylinder(S, (-42, 0, 45), 18, 6, axis='z', seg=32)
    return m


def reel(slot):
    m = Mesh()
    # コマ k の中心が角度 30k に来るよう、帯の始まりを -15 度にずらす
    m.cylinder(slot, (0, 0, 0), 14, 13, axis='y', seg=48, caps=True, cap_mat="Dark",
               uv_full=True, arc=(-15.0, 345.0))
    return m


def main():
    os.makedirs(OUT, exist_ok=True)
    b = body()
    b.write_obj(os.path.join(OUT, "SM_RamenSlot_Body.obj"), "SM_RamenSlot_Body.mtl")
    print("body tris", b.tri_count(), "materials", b.order)
    for k in ("L", "C", "R"):
        r = reel("Reel_" + k)
        r.write_obj(os.path.join(OUT, f"SM_RamenSlot_Reel_{k}.obj"), f"SM_RamenSlot_Reel_{k}.mtl")
    print("reel tris", r.tri_count())
    # 取り込み時の軸の確認用(UE の (50, 20, 10) に小さな箱)
    p = Mesh()
    p.box("Probe", (50, 20, 10), (2, 2, 2))
    p.write_obj(os.path.join(OUT, "orientation_probe.obj"))


if __name__ == "__main__":
    main()
