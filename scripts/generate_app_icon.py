#!/usr/bin/env python3
"""產生 App Icon 的 Icon Composer `.icon`（分層）。

版面：品牌「JD」＋產品名稱「logbook」兩元素（PM 2026-12-16 品牌裁示：對外只用 JD，移除上標）。
座標沿用 `_App管理/COLOR_SYSTEM.md` §6.3（512 畫布；本檔一律 ×2 換成 1024）：
  JD 字級 270、基線 290；名稱圖層取自家族 `brand-assets/tools/icon_render/name_lb_white.png`（唯讀）。
格式依 `_App管理/APP_ICON_GUIDE.md`：背景＝icon.json 漸層填色；前景給方形、不切圓角、不帶光影；
文字轉外框（Fredoka One，OFL-1.1，外框嵌入不屬散布字型軟體）。

用法：
  python3 scripts/generate_app_icon.py --variant A   # JD y 不動（§6.3 原位）
  python3 scripts/generate_app_icon.py --variant B   # JD＋logbook 整組垂直置中
輸出：JD2-Logbook/JD2-Logbook/AppIcon.icon/
配色暫用現行值（COLOR_SYSTEM §1／§3／§6.6）；奶油黃的新用途待 COLOR_SYSTEM 改版（家族總指揮 12-19）。
"""
import argparse
import json
import pathlib
import shutil

from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.ttLib import TTFont
from PIL import Image

REPO = pathlib.Path(__file__).resolve().parent.parent
FAMILY_TOOLS = REPO.parent / "_JD2-family/brand-assets/tools/icon_render"
FONT = FAMILY_TOOLS / "fonts/FredokaOne-Regular.ttf"
NAME_MASK = FAMILY_TOOLS / "name_lb_white.png"
OUT = REPO / "JD2-Logbook/JD2-Logbook/AppIcon.icon"

S = 1024          # 畫布
K = S / 512       # §6.3 座標倍率
JD_SIZE = 270 * K
JD_BASELINE = 290 * K

# 配色（暫用現行值）
JD_LIGHT, JD_DARK = "#5BB8DC", "#7DD4F0"
NAME_LIGHT, NAME_DARK = "#5CC8A0", "#6DD4AE"
# §2 漸層有三站（中點 #0D2840／#06131F），但 icon.json 線性漸層只接受兩色
# （ictool 實測：「Linear gradients require exactly 2 colors」）⇒ 只取起訖兩站，中段會比原圖略亮。
BG_LIGHT = ["#1A4060", "#0A1628"]
BG_DARK = ["#0C1F2E", "#050B13"]


def srgb(h):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return f"srgb:{r:.5f},{g:.5f},{b:.5f},1.00000"


def jd_paths():
    """回傳 JD 兩字的外框（字型單位）與以字型單位計的墨跡範圍。"""
    font = TTFont(FONT)
    gs = font.getGlyphSet()
    cmap = font.getBestCmap()
    upm = font["head"].unitsPerEm
    pen_x, glyphs = 0, []
    x0 = y0 = float("inf")
    x1 = y1 = float("-inf")
    for ch in "JD":
        name = cmap[ord(ch)]
        bp = BoundsPen(gs)
        gs[name].draw(bp)
        bx0, by0, bx1, by1 = bp.bounds
        x0, x1 = min(x0, pen_x + bx0), max(x1, pen_x + bx1)
        y0, y1 = min(y0, by0), max(y1, by1)
        sp = SVGPathPen(gs)
        gs[name].draw(sp)
        glyphs.append((pen_x, sp.getCommands()))
        pen_x += font["hmtx"][name][0]
    return glyphs, (x0, y0, x1, y1), upm


def build(variant):
    glyphs, (fx0, fy0, fx1, fy1), upm = jd_paths()
    sc = JD_SIZE / upm
    ink_l, ink_r = fx0 * sc, fx1 * sc              # 相對於 origin_x
    ink_top, ink_bot = JD_BASELINE - fy1 * sc, JD_BASELINE - fy0 * sc
    origin_x = S / 2 - (ink_l + ink_r) / 2          # JD 墨跡水平置中

    mask = Image.open(NAME_MASK).convert("RGBA").resize((S, S), Image.LANCZOS)
    n_box = mask.getchannel("A").getbbox()          # (l, t, r, b)
    dy = 0.0
    if variant == "B":
        top, bot = min(ink_top, n_box[1]), max(ink_bot, n_box[3])
        dy = S / 2 - (top + bot) / 2
    baseline = JD_BASELINE + dy

    paths = "\n".join(
        f'<path transform="translate({origin_x + gx * sc:.3f} {baseline:.3f}) '
        f'scale({sc:.6f} {-sc:.6f})" fill="{JD_LIGHT}" d="{d}"/>'
        for gx, d in glyphs)
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{S}" height="{S}" '
           f'viewBox="0 0 {S} {S}">\n{paths}\n</svg>\n')

    name = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    r, g, b = (int(NAME_LIGHT[i:i + 2], 16) for i in (1, 3, 5))
    solid = Image.new("RGBA", (S, S), (r, g, b, 255))
    solid.putalpha(mask.getchannel("A"))
    name.paste(solid, (0, round(dy)))

    if OUT.exists():
        shutil.rmtree(OUT)
    (OUT / "Assets").mkdir(parents=True)
    (OUT / "Assets/JD.svg").write_text(svg, encoding="utf-8")
    name.save(OUT / "Assets/logbook.png")

    def grad(stops):
        return {"linear-gradient": [srgb(c) for c in stops],
                "orientation": {"start": {"x": 0.2, "y": 0}, "stop": {"x": 0.8, "y": 1}}}

    def fill(light, dark):
        return [{"value": {"solid": srgb(light)}},
                {"appearance": "dark", "value": {"solid": srgb(dark)}}]

    doc = {
        "fill-specializations": [
            {"value": grad(BG_LIGHT)},
            {"appearance": "dark", "value": grad(BG_DARK)},
        ],
        "groups": [
            {"name": "JD", "layers": [{"image-name": "JD.svg", "name": "JD",
                                       "fill-specializations": fill(JD_LIGHT, JD_DARK)}]},
            {"name": "logbook", "layers": [{"image-name": "logbook.png", "name": "logbook",
                                            "fill-specializations": fill(NAME_LIGHT, NAME_DARK)}]},
        ],
        "supported-platforms": {"squares": "shared"},
    }
    (OUT / "icon.json").write_text(json.dumps(doc, indent=2) + "\n", encoding="utf-8")
    return {
        "variant": variant,
        "JD_ink_x": [round(origin_x + ink_l, 1), round(origin_x + ink_r, 1)],
        "JD_ink_y": [round(ink_top + dy, 1), round(ink_bot + dy, 1)],
        "logbook_y": [n_box[1] + round(dy), n_box[3] + round(dy)],
        "dy": round(dy, 1),
    }


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--variant", choices=["A", "B"], required=True)
    print(json.dumps(build(ap.parse_args().variant)))
