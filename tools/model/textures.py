"""リールの帯(12 コマ)と看板のテクスチャを PIL で描く。図柄は docs/design/three_view_spec.md の 6 章に従う。

帯のテクスチャ: 幅 256、高さ 12 コマ × 256。上から順にコマ 0..11。
メッシュ(meshkit.cylinder の uv_full)では V が増える方向 = 回転角が増える方向 = 正面では +Z(上)。
つまり画像の下方向がリールの上方向になるので、各コマの図柄は上下を反転して描く。
"""
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

TILE = 256
FONT_DIR = os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "Fonts")

REELS = {
    "L": ["S7", "SM", "SB", "SP", "SM", "SB", "SM", "SP", "SB", "SM", "S7", "SP"],
    "C": ["SB", "SP", "SM", "S7", "SB", "SM", "SP", "SM", "SB", "SP", "SM", "S7"],
    "R": ["SP", "SM", "SB", "SM", "SP", "S7", "SM", "SB", "SP", "SM", "S7", "SB"],
}

BG = "#FFF6DF"


def font(name, size):
    return ImageFont.truetype(os.path.join(FONT_DIR, name), size)


def draw_seven(img):
    d = ImageDraw.Draw(img)
    f = font("ariblk.ttf", 210)
    # 縁(金)→ 本体(赤)→ ハイライト
    for dx in range(-7, 8):
        for dy in range(-7, 8):
            if dx * dx + dy * dy <= 49:
                d.text((TILE / 2 + dx, TILE / 2 + 6 + dy), "7", font=f, fill="#D5A441", anchor="mm")
    d.text((TILE / 2, TILE / 2 + 6), "7", font=f, fill="#D93C32", anchor="mm")
    hl = Image.new("L", img.size, 0)
    ImageDraw.Draw(hl).text((TILE / 2 - 5, TILE / 2 + 1), "7", font=f, fill=255, anchor="mm")
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).text((TILE / 2, TILE / 2 + 6), "7", font=f, fill=255, anchor="mm")
    from PIL import ImageChops
    edge = ImageChops.subtract(mask, hl)  # 右下側の縁だけ = 影
    img.paste("#A82B32", (0, 0), edge.point(lambda v: 160 if v > 0 else 0))


def draw_bell(img):
    d = ImageDraw.Draw(img)
    cx = TILE / 2
    # 胴(台形 + 丸い頂部)
    body = [(cx - 38, 70), (cx + 38, 70), (cx + 70, 185), (cx - 70, 185)]
    d.ellipse((cx - 40, 40, cx + 40, 120), fill="#E7B84C", outline="#9B6C21", width=6)
    d.polygon(body, fill="#E7B84C")
    d.line([body[1], body[2]], fill="#9B6C21", width=6)
    d.line([body[0], body[3]], fill="#9B6C21", width=6)
    # 裾
    d.rounded_rectangle((cx - 86, 178, cx + 86, 202), radius=12, fill="#E7B84C", outline="#9B6C21", width=6)
    # 舌
    d.ellipse((cx - 17, 198, cx + 17, 232), fill="#9B6C21")
    # 頂部のつまみ
    d.ellipse((cx - 12, 24, cx + 12, 48), fill="#E7B84C", outline="#9B6C21", width=5)
    # 光
    d.line([(cx - 22, 70), (cx - 42, 168)], fill="#FFF1C7", width=12)
    # 影(右側)
    d.polygon([(cx + 22, 82), (cx + 38, 72), (cx + 66, 180), (cx + 44, 180)], fill="#C99634")


def draw_plum(img):
    d = ImageDraw.Draw(img)
    cx = TILE / 2
    d.ellipse((cx - 72, 52, cx + 72, 222), fill="#7847A8", outline="#4E2B75", width=7)
    # 影
    d.chord((cx - 66, 58, cx + 66, 216), 300, 60, fill="#5F3790")
    # 筋
    d.arc((cx - 30, 70, cx + 20, 210), 280, 80, fill="#4E2B75", width=6)
    # 光
    d.ellipse((cx - 48, 88, cx - 20, 140), fill="#B28BD6")
    # 葉と軸
    d.line([(cx + 2, 56), (cx + 10, 26)], fill="#4E2B75", width=8)
    d.ellipse((cx + 8, 14, cx + 70, 46), fill="#5B8F58", outline="#3D6A3B", width=4)


def draw_bowl(img):
    d = ImageDraw.Draw(img)
    cx = TILE / 2
    # 湯気 2 本
    for ox in (-26, 22):
        pts = []
        for i in range(30):
            t = i / 29
            pts.append((cx + ox + 12 * math.sin(t * math.pi * 2), 50 + t * 70))
        d.line(pts, fill="#397F83", width=10, joint="curve")
    # 丼(浅い半円)
    d.chord((cx - 98, 52, cx + 98, 222), 0, 180, fill="#83C9C3", outline="#397F83", width=7)
    d.rectangle((cx - 100, 132, cx + 100, 146), fill="#397F83")
    d.rectangle((cx - 34, 214, cx + 34, 226), fill="#397F83")


DRAW = {"S7": draw_seven, "SB": draw_bell, "SP": draw_plum, "SM": draw_bowl}


def tile(sym):
    img = Image.new("RGB", (TILE, TILE), BG)
    DRAW[sym](img)
    # 正面で図柄の上 = 画像の下(帯の V 方向)になるので上下反転
    return img.transpose(Image.FLIP_TOP_BOTTOM)


def reel_strip(order):
    strip = Image.new("RGB", (TILE, TILE * len(order)), BG)
    for k, sym in enumerate(order):
        strip.paste(tile(sym), (0, k * TILE))
    # 左右の端に細い金の線(リールの縁)
    d = ImageDraw.Draw(strip)
    d.rectangle((0, 0, 5, strip.height), fill="#D5A441")
    d.rectangle((TILE - 6, 0, TILE, strip.height), fill="#D5A441")
    return strip


# 配色。normal = 通常台(赤)、high = 高レート台(青)
THEMES = {
    "normal": {"panel": "#B72C2C", "shadow": "#6E1414", "seat": "#A82B32", "button": "#E3443D", "sub": None},
    "high": {"panel": "#1F55B5", "shadow": "#0B2457", "seat": "#2A5DB0", "button": "#3FA9F5", "sub": "HIGH RATE"},
}


def sign(theme="normal"):
    """看板の発光面(56 × 22 cm)。SLOT の文字と、丼のマーク(高レート台は HIGH RATE の文字)。"""
    th = THEMES[theme]
    W, H = 1024, 402
    img = Image.new("RGB", (W, H), th["panel"])
    d = ImageDraw.Draw(img)
    d.rectangle((10, 10, W - 11, H - 11), outline="#D5A441", width=14)
    f = font("ariblk.ttf", 170)
    d.text((W / 2 + 6, 140 + 6), "SLOT", font=f, fill=th["shadow"], anchor="mm")
    d.text((W / 2, 140), "SLOT", font=f, fill="#FFF1C7", anchor="mm")
    if th["sub"]:
        d.text((W / 2, 312), th["sub"], font=font("ariblk.ttf", 84), fill="#D5A441", anchor="mm")
        return img
    # 丼と湯気
    cx, top = W / 2, 312
    d.chord((cx - 70, top - 50, cx + 70, top + 70), 0, 180, fill="#D5A441")
    d.rectangle((cx - 74, top + 6, cx + 74, top + 14), fill="#D5A441")
    for ox in (-22, 18):
        pts = [(cx + ox + 8 * math.sin(i / 19 * math.pi * 2), top - 4 - i * 2.4) for i in range(20)]
        d.line(pts, fill="#FFF1C7", width=7)
    return img


def symbol_icon(sym, size=256):
    img = Image.new("RGB", (TILE, TILE), BG)
    DRAW[sym](img)
    return img.resize((size, size), Image.LANCZOS)


def icon(theme="normal"):
    """ストア用のアイコン(512 × 512、透過)。筐体の正面を簡略化した絵。"""
    th = THEMES[theme]
    S = 512
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((96, 40, 416, 488), radius=18, fill="#181A1F")
    d.rectangle((110, 52, 402, 132), fill="#D5A441")
    d.rectangle((120, 60, 392, 124), fill=th["panel"])
    d.text((256, 94), "SLOT", font=font("ariblk.ttf", 52), fill="#FFF1C7", anchor="mm")
    d.rectangle((110, 146, 402, 300), fill=th["panel"])
    d.rectangle((124, 160, 388, 288), fill="#D5A441")
    for i, sym in enumerate(["S7", "S7", "S7"]):
        t = symbol_icon(sym, 80).convert("RGBA")
        bg = Image.new("RGBA", (80, 120), BG)
        bg.paste(t, (0, 20))
        img.paste(bg, (132 + i * 88, 164))
    d.rectangle((100, 310, 412, 336), fill=th["panel"])
    for i in range(3):
        d.ellipse((180 + i * 60, 314, 204 + i * 60, 332), fill=th["button"], outline="#D5A441", width=3)
    d.line([(122, 300), (122, 250)], fill="#D5A441", width=8)
    d.ellipse((108, 232, 136, 260), fill=th["seat"])
    # スツール
    d.rounded_rectangle((176, 380, 336, 408), radius=10, fill=th["seat"], outline="#D5A441", width=4)
    d.rectangle((246, 408, 266, 470), fill="#2A2C31")
    d.ellipse((196, 462, 316, 482), fill="#2A2C31")
    return img


def main(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    for k, order in REELS.items():
        reel_strip(order).save(os.path.join(out_dir, f"T_RamenSlot_Reel_{k}.png"))
    sign().save(os.path.join(out_dir, "T_RamenSlot_Sign.png"))
    icon().save(os.path.join(out_dir, "T_RamenSlot_Icon.png"))
    sign("high").save(os.path.join(out_dir, "T_RamenSlot_Sign_High.png"))
    icon("high").save(os.path.join(out_dir, "T_RamenSlot_Icon_High.png"))
    print("textures ->", out_dir)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..", "ue", "source"))
