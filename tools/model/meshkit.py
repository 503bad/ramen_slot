"""小さな形状キット: 箱・円柱などを組み合わせて OBJ(+ MTL)を書き出す。

座標は UE と同じ(左手系、+X 前、+Y 右、+Z 上、単位 cm)で持つ。
UE 5.7 の OBJ 取り込み(FbxFactory)は OBJ の (a, b, c) を UE の (a, -b, c) として読む(右手系 Z-up 扱い。
ue/scripts/create_assets.py の向きの確認で実測)。そこで書き出し時に Y を反転する: obj = (x, -y, z)。
三角形の巻き順は OBJ の決まり(外から見て反時計回り)に揃える。Y の反転は鏡映なので、UE の数値で見ると
外積が外向き法線と逆向きになる並びが、OBJ で反時計回りになる。
"""
import math


class Mesh:
    def __init__(self):
        self.v = []      # (x, y, z) UE 座標
        self.vt = []     # (u, v)
        self.vn = []     # (x, y, z) UE 座標
        self.faces = {}  # material -> [ [(vi, ti, ni), ...], ... ]
        self.order = []

    def _mat(self, m):
        if m not in self.faces:
            self.faces[m] = []
            self.order.append(m)
        return self.faces[m]

    def quad(self, mat, p, uv, n):
        """巻き順は法線 n と照合して自動で揃える。"""
        self.poly(mat, p, uv, n)

    def poly(self, mat, p, uv, n):
        # 外向き法線 n に対し、OBJ の決まり(外から見て反時計回り)に揃える(モジュールの説明を参照)。
        a, b, c = p[0], p[1], p[2]
        e1 = [b[i] - a[i] for i in range(3)]
        e2 = [c[i] - a[i] for i in range(3)]
        cr = [e1[1] * e2[2] - e1[2] * e2[1], e1[2] * e2[0] - e1[0] * e2[2], e1[0] * e2[1] - e1[1] * e2[0]]
        if sum(cr[i] * n[i] for i in range(3)) > 0:
            p = list(reversed(p))
            uv = list(reversed(uv))
        face = []
        ln = math.sqrt(sum(c * c for c in n)) or 1.0
        self.vn.append(tuple(c / ln for c in n))
        ni = len(self.vn)
        for q, t in zip(p, uv):
            self.v.append(tuple(q))
            self.vt.append(tuple(t))
            face.append((len(self.v), len(self.vt), ni))
        self._mat(mat).append(face)

    def tri_smooth(self, mat, p, uv, n):
        """頂点ごとの法線を持つ三角形(円柱の側面などのなめらかな面)。n は 3 個。"""
        a, b, c = p
        e1 = [b[i] - a[i] for i in range(3)]
        e2 = [c[i] - a[i] for i in range(3)]
        cr = [e1[1] * e2[2] - e1[2] * e2[1], e1[2] * e2[0] - e1[0] * e2[2], e1[0] * e2[1] - e1[1] * e2[0]]
        avg = [sum(nn[i] for nn in n) for i in range(3)]
        if sum(cr[i] * avg[i] for i in range(3)) > 0:
            p, uv, n = list(reversed(p)), list(reversed(uv)), list(reversed(n))
        face = []
        for q, t, nn in zip(p, uv, n):
            self.v.append(tuple(q))
            self.vt.append(tuple(t))
            ln = math.sqrt(sum(c * c for c in nn)) or 1.0
            self.vn.append(tuple(c / ln for c in nn))
            face.append((len(self.v), len(self.vt), len(self.vn)))
        self._mat(mat).append(face)

    # ---- 基本形 ----
    def box(self, mat, center, size, uv_scale=0.01, skip=()):
        """軸に沿った箱。size = (X, Y, Z) cm。skip に '+x','-x','+y','-y','+z','-z' を入れるとその面を作らない。"""
        cx, cy, cz = center
        hx, hy, hz = size[0] / 2, size[1] / 2, size[2] / 2
        s = uv_scale
        faces = {
            '+x': ([(cx + hx, cy - hy, cz - hz), (cx + hx, cy + hy, cz - hz), (cx + hx, cy + hy, cz + hz), (cx + hx, cy - hy, cz + hz)], (1, 0, 0), (1, 2)),
            '-x': ([(cx - hx, cy + hy, cz - hz), (cx - hx, cy - hy, cz - hz), (cx - hx, cy - hy, cz + hz), (cx - hx, cy + hy, cz + hz)], (-1, 0, 0), (1, 2)),
            '+y': ([(cx + hx, cy + hy, cz - hz), (cx - hx, cy + hy, cz - hz), (cx - hx, cy + hy, cz + hz), (cx + hx, cy + hy, cz + hz)], (0, 1, 0), (0, 2)),
            '-y': ([(cx - hx, cy - hy, cz - hz), (cx + hx, cy - hy, cz - hz), (cx + hx, cy - hy, cz + hz), (cx - hx, cy - hy, cz + hz)], (0, -1, 0), (0, 2)),
            '+z': ([(cx - hx, cy - hy, cz + hz), (cx + hx, cy - hy, cz + hz), (cx + hx, cy + hy, cz + hz), (cx - hx, cy + hy, cz + hz)], (0, 0, 1), (0, 1)),
            '-z': ([(cx - hx, cy + hy, cz - hz), (cx + hx, cy + hy, cz - hz), (cx + hx, cy - hy, cz - hz), (cx - hx, cy - hy, cz - hz)], (0, 0, -1), (0, 1)),
        }
        for k, (pts, n, ax) in faces.items():
            if k in skip:
                continue
            uv = [(q[ax[0]] * s, -q[ax[1]] * s) for q in pts]
            self.poly(mat, pts, uv, n)

    def cylinder(self, mat, center, radius, length, axis='z', seg=24, caps=True, cap_mat=None,
                 uv_full=False, smooth=True, radius2=None, arc=(0.0, 360.0)):
        """円柱(radius2 を与えると円錐台)。axis は 'x' / 'y' / 'z'。
        uv_full=True のとき、側面の UV は U = 軸方向 0..1、V = 周方向 0..1(リールの帯テクスチャ用)。
        arc で部分円柱(半円柱など)。角度 0 は軸ごとの基準方向(z 軸: +X、x 軸: +Z、y 軸: -X)。"""
        r1 = radius
        r2 = radius if radius2 is None else radius2
        cap_mat = cap_mat or mat
        a0, a1 = math.radians(arc[0]), math.radians(arc[1])
        full = abs((arc[1] - arc[0]) - 360.0) < 1e-6

        def basis(a):
            c, s_ = math.cos(a), math.sin(a)
            if axis == 'z':
                return (c, s_, 0.0)
            if axis == 'x':
                return (0.0, s_, c)
            # y 軸: 角度 0 = -X(プレイヤー側)、角度が増えると上(+Z)へ回る
            return (-c, 0.0, s_)

        ax = {'x': (1, 0, 0), 'y': (0, 1, 0), 'z': (0, 0, 1)}[axis]
        h = length / 2
        base0 = [center[i] - ax[i] * h for i in range(3)]
        base1 = [center[i] + ax[i] * h for i in range(3)]
        ring = []
        for k in range(seg + 1):
            a = a0 + (a1 - a0) * k / seg
            ring.append((a, basis(a)))
        slope = (r1 - r2) / length
        for k in range(seg):
            (aa, d0), (ab, d1) = ring[k], ring[k + 1]
            p00 = [base0[i] + d0[i] * r1 for i in range(3)]
            p01 = [base1[i] + d0[i] * r2 for i in range(3)]
            p10 = [base0[i] + d1[i] * r1 for i in range(3)]
            p11 = [base1[i] + d1[i] * r2 for i in range(3)]
            n0 = [d0[i] + ax[i] * slope for i in range(3)]
            n1 = [d1[i] + ax[i] * slope for i in range(3)]
            if uv_full:
                v0, v1 = k / seg, (k + 1) / seg
                t00, t01, t10, t11 = (0, v0), (1, v0), (0, v1), (1, v1)
            else:
                L0 = aa * r1 * 0.01
                L1 = ab * r1 * 0.01
                t00, t01, t10, t11 = (L0, 0), (L0, length * 0.01), (L1, 0), (L1, length * 0.01)
            if smooth:
                self.tri_smooth(mat, [p00, p10, p11], [t00, t10, t11], [n0, n1, n1])
                self.tri_smooth(mat, [p00, p11, p01], [t00, t11, t01], [n0, n1, n0])
            else:
                nm = [(n0[i] + n1[i]) / 2 for i in range(3)]
                self.poly(mat, [p00, p10, p11, p01], [t00, t10, t11, t01], nm)
        if caps:
            for base, r, sign in ((base0, r1, -1), (base1, r2, 1)):
                pts = [[base[i] + d[i] * r for i in range(3)] for _, d in ring[:seg if full else seg + 1]]
                if not full:
                    pts.append(list(base))
                n = tuple(ax[i] * sign for i in range(3))
                uv = [((q[0] + q[1]) * 0.01, (q[2] + q[1]) * 0.01) for q in pts]
                self.poly(cap_mat, pts, uv, n)

    def merge(self, other, offset=(0, 0, 0), pitch=0.0):
        """other を Y 軸まわりに pitch 度回してから offset へ置いて取り込む。
        回転の向き: x' = x cos + z sin, z' = -x sin + z cos(-X を向いた面は (-cos, 0, sin) を向く)。
        回転なので巻き順はそのまま正しい。"""
        c, s = math.cos(math.radians(pitch)), math.sin(math.radians(pitch))

        def rot(p):
            return (p[0] * c + p[2] * s, p[1], -p[0] * s + p[2] * c)
        for m in other.order:
            for f in other.faces[m]:
                pts = [tuple(rot(other.v[vi - 1])[i] + offset[i] for i in range(3)) for vi, _, _ in f]
                uvs = [other.vt[ti - 1] for _, ti, _ in f]
                ns = [rot(other.vn[ni - 1]) for _, _, ni in f]
                face = []
                for q, t, nn in zip(pts, uvs, ns):
                    self.v.append(q)
                    self.vt.append(t)
                    self.vn.append(nn)
                    face.append((len(self.v), len(self.vt), len(self.vn)))
                self._mat(m).append(face)

    # ---- 書き出し ----
    def write_obj(self, path, mtl_name=None):
        def conv(p):  # UE → OBJ(取り込み時に Y が反転される)
            return (p[0], -p[1], p[2])
        with open(path, 'w', encoding='ascii', newline='\n') as f:
            f.write('# generated by tools/model (Ramen Slot MOD)\n')
            if mtl_name:
                f.write(f'mtllib {mtl_name}\n')
            for p in self.v:
                q = conv(p)
                f.write(f'v {q[0]:.4f} {q[1]:.4f} {q[2]:.4f}\n')
            for t in self.vt:
                f.write(f'vt {t[0]:.5f} {1.0 - t[1]:.5f}\n')
            for n in self.vn:
                q = conv(n)
                f.write(f'vn {q[0]:.4f} {q[1]:.4f} {q[2]:.4f}\n')
            for m in self.order:
                # g(グループ)を書くと取り込み時に別々のメッシュに分かれるので、材質の切り替えだけにする
                f.write(f'usemtl {m}\n')
                for face in self.faces[m]:
                    f.write('f ' + ' '.join(f'{a}/{b}/{c}' for a, b, c in face) + '\n')
        if mtl_name:
            import os
            with open(os.path.join(os.path.dirname(path), mtl_name), 'w', encoding='ascii', newline='\n') as f:
                for m in self.order:
                    f.write(f'newmtl {m}\nKd 0.8 0.8 0.8\n\n')

    def tri_count(self):
        return sum(len(f) - 2 for m in self.order for f in self.faces[m])
