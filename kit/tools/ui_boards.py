"""Draws the UI reference boards in kit/reference/ui from the Theme tokens in data_systems.py.

The boards are a visual floor for the Builder: layout, weight, spacing and color use. They are drawn with a
stand in font (Inter). In the game the font is Theme.Font.Family. Needs rsvg-convert and Pillow.
"""
import math
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import data_core as C  # noqa: E402
import data_systems as S  # noqa: E402

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(REPO, "kit", "reference", "ui")
T = S.THEME
COL = T["Color"]
RAR = {r[0]: r[2] for r in C.RARITIES}
FONT = "Inter"
DEEP = {"Teal": "TealDeep", "Coral": "CoralDeep", "Sun": "SunDeep", "Violet": "VioletDeep", "Mint": "MintDeep"}


def text_on(fill_name):
    """The label color for text on a named theme fill (Theme.TextOn)."""
    return COL[T["TextOn"][fill_name]]


def on_rarity(name):
    """Ink on every rarity color that gives enough contrast, the light text color otherwise (Config/Rarities TextOn)."""
    return COL["TextOnDark"] if name == "Secret" else COL["Ink"]


class Board:
    def __init__(self, w, h, scale=1.0, density=1.0):
        self.w, self.h, self.s, self.d = w, h, scale, density
        self.parts = []
        self.defs = []
        self.grad_ids = set()

    # ---- primitives (coordinates are in viewport pixels, sizes passed through u() are theme pixels) ----
    def u(self, v):
        return v * self.s

    def add(self, s):
        self.parts.append(s)

    def rect(self, x, y, w, h, r=0, fill="none", stroke=None, sw=0, op=1.0):
        st = f' stroke="{stroke}" stroke-width="{sw}"' if stroke else ""
        self.add(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{min(r, h / 2, w / 2):.1f}" fill="{fill}"{st} opacity="{op}"/>')

    def circle(self, cx, cy, r, fill="none", stroke=None, sw=0, op=1.0, dash=None):
        st = f' stroke="{stroke}" stroke-width="{sw}"' if stroke else ""
        da = f' stroke-dasharray="{dash}"' if dash else ""
        self.add(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="{fill}"{st}{da} opacity="{op}"/>')

    def line(self, x1, y1, x2, y2, stroke, sw, op=1.0, cap="round", dash=None):
        da = f' stroke-dasharray="{dash}"' if dash else ""
        self.add(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{stroke}" stroke-width="{sw}" stroke-linecap="{cap}"{da} opacity="{op}"/>')

    def path(self, d, fill="none", stroke=None, sw=0, op=1.0, cap="round"):
        st = f' stroke="{stroke}" stroke-width="{sw}" stroke-linecap="{cap}" stroke-linejoin="round"' if stroke else ""
        self.add(f'<path d="{d}" fill="{fill}"{st} opacity="{op}"/>')

    def text(self, x, y, s, size, weight=700, fill=None, anchor="start", op=1.0, spacing=0):
        fill = fill or COL["Ink"]
        s = s.replace("&", "&amp;").replace("<", "&lt;")
        self.add(f'<text x="{x:.1f}" y="{y:.1f}" font-family="{FONT}" font-size="{size:.1f}" font-weight="{weight}" fill="{fill}" text-anchor="{anchor}" opacity="{op}" letter-spacing="{spacing}">{s}</text>')

    def grad(self, top, bottom):
        gid = "g" + top.strip("#") + bottom.strip("#")
        if gid not in self.grad_ids:
            self.grad_ids.add(gid)
            self.defs.append(f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient>')
        return f"url(#{gid})"

    def arc(self, cx, cy, r, a0, a1, stroke, sw, op=1.0):
        """Angles in degrees, clockwise from 12 o'clock."""
        def pt(a):
            rad = math.radians(a - 90)
            return cx + r * math.cos(rad), cy + r * math.sin(rad)
        x0, y0 = pt(a0)
        x1, y1 = pt(a1)
        large = 1 if (a1 - a0) % 360 > 180 else 0
        self.path(f"M {x0:.1f} {y0:.1f} A {r:.1f} {r:.1f} 0 {large} 1 {x1:.1f} {y1:.1f}", stroke=stroke, sw=sw, op=op)

    # ---- theme components ----
    def shadow(self, x, y, w, h, r):
        self.rect(x, y + self.u(T["Shadow"]["OffsetY"]), w, h, r, fill=COL["Shade"], op=1 - T["Shadow"]["Transparency"])

    def panel(self, x, y, w, h, r=None, fill=None):
        r = self.u(T["Radius"]["Large"]) if r is None else r
        self.shadow(x, y, w, h, r)
        self.rect(x, y, w, h, r, fill=fill or COL["Paper"], stroke=COL["Ink"], sw=self.u(T["Stroke"]["Regular"]))

    def header(self, x, y, w, h, r=None):
        r = self.u(T["Radius"]["Large"]) if r is None else r
        self.path(f"M {x:.1f} {y + h:.1f} L {x:.1f} {y + r:.1f} A {r:.1f} {r:.1f} 0 0 1 {x + r:.1f} {y:.1f} L {x + w - r:.1f} {y:.1f} A {r:.1f} {r:.1f} 0 0 1 {x + w:.1f} {y + r:.1f} L {x + w:.1f} {y + h:.1f} Z",
                  fill=COL["Sand"], stroke=COL["Ink"], sw=self.u(T["Stroke"]["Regular"]))

    def pill(self, x, y, w, h, fill=None, stroke=True, shadow=True):
        if shadow:
            self.shadow(x, y, w, h, h / 2)
        self.rect(x, y, w, h, h / 2, fill=fill or COL["Paper"], stroke=COL["Ink"] if stroke else None, sw=self.u(T["Stroke"]["Regular"]))

    def button(self, x, y, w, h, label, color="Teal", state="idle", size=None, glyph=None, pill=True):
        r = h / 2 if pill else self.u(T["Radius"]["Medium"])
        size = size or self.u(T["TextSize"]["Label"])
        if state == "disabled":
            self.rect(x, y, w, h, r, fill=COL["Mist"], stroke=COL["TextMuted"], sw=self.u(T["Stroke"]["Thin"]))
            self.text(x + w / 2, y + h / 2 + size * 0.36, label, size, 700, COL["TextMuted"], "middle")
            return
        if state == "ghost":
            self.rect(x, y, w, h, r, fill=COL["Paper"], stroke=COL["Ink"], sw=self.u(T["Stroke"]["Thin"]))
            self.text(x + w / 2, y + h / 2 + size * 0.36, label, size, 700, COL["Ink"], "middle")
            return
        top, bottom = COL[color], COL[DEEP[color]]
        if state == "pressed":
            top = bottom
            y += self.u(2)
        else:
            self.shadow(x, y, w, h, r)
        self.rect(x, y, w, h, r, fill=self.grad(top, bottom), stroke=COL["Ink"], sw=self.u(T["Stroke"]["Regular"]))
        self.rect(x + self.u(8), y + self.u(5), w - self.u(16), h * 0.32, h * 0.16, fill=COL["Paper"], op=0.22)
        ink = text_on(color)
        tx = x + w / 2
        if glyph:
            gs = h * 0.5
            total = gs + self.u(8) + len(label) * size * 0.56
            gx = x + (w - total) / 2
            self.glyph(glyph, gx + gs / 2, y + h / 2, gs, ink)
            self.text(gx + gs + self.u(8), y + h / 2 + size * 0.36, label, size, 800, ink, "start")
        else:
            self.text(tx, y + h / 2 + size * 0.36, label, size, 800, ink, "middle")

    def round_button(self, cx, cy, d, glyph, fill=None, badge=None, key=None, ring=None, ink=None):
        fill = fill or COL["Paper"]
        self.circle(cx, cy + self.u(T["Shadow"]["OffsetY"]), d / 2, fill=COL["Shade"], op=1 - T["Shadow"]["Transparency"])
        self.circle(cx, cy, d / 2, fill=fill, stroke=COL["Ink"], sw=self.u(T["Stroke"]["Regular"]))
        self.glyph(glyph, cx, cy, d * 0.5, ink or COL["Ink"])
        if ring is not None:
            self.arc(cx, cy, d / 2 + self.u(6), 0, 360 * ring - 0.01, COL["Teal"], self.u(5))
        if badge:
            bx, by, br = cx + d * 0.34, cy - d * 0.34, self.u(13)
            self.circle(bx, by, br, fill=COL["Coral"], stroke=COL["Ink"], sw=self.u(2))
            self.text(bx, by + self.u(5), str(badge), self.u(14), 800, text_on("Coral"), "middle")
        if key:
            kw = self.u(26)
            self.rect(cx - kw / 2, cy + d / 2 - self.u(6), kw, self.u(22), self.u(6), fill=COL["Ink"])
            self.text(cx, cy + d / 2 + self.u(10), key, self.u(14), 800, COL["TextOnDark"], "middle")

    def chip(self, x, y, w, h, label, fill=None, ink=None, glyph=None, size=None):
        size = size or self.u(T["TextSize"]["Caption"]) * 1.15
        self.rect(x, y, w, h, h / 2, fill=fill or COL["Ink"], stroke=COL["Ink"], sw=self.u(T["Stroke"]["Thin"]))
        ink = ink or COL["TextOnDark"]
        tx = x + h * 0.45
        if glyph:
            self.glyph(glyph, x + h * 0.55, y + h / 2, h * 0.56, ink)
            tx = x + h * 1.0
        self.text(tx, y + h / 2 + size * 0.36, label, size, 700, ink)

    def bar(self, x, y, w, h, frac, fill=None):
        self.rect(x, y, w, h, h / 2, fill=COL["Sand"], stroke=COL["Ink"], sw=self.u(T["Stroke"]["Thin"]))
        if frac > 0:
            self.rect(x + self.u(2), y + self.u(2), max(h, (w - self.u(4)) * frac), h - self.u(4), h / 2, fill=fill or COL["Teal"])

    # ---- glyphs: simple single color marks on a square of side s centered at cx, cy ----
    def glyph(self, name, cx, cy, s, color):
        k = s / 24.0
        sw = 2.6 * k

        def P(pts, close=False, fill="none", stroke=color):
            d = "M " + " L ".join(f"{cx + (x - 12) * k:.1f} {cy + (y - 12) * k:.1f}" for x, y in pts) + (" Z" if close else "")
            self.path(d, fill=fill, stroke=stroke, sw=sw)

        def Cc(x, y, r, fill="none", stroke=color):
            self.circle(cx + (x - 12) * k, cy + (y - 12) * k, r * k, fill=fill, stroke=stroke, sw=sw if stroke else 0)

        def R(x, y, w, h, r=2, fill="none", stroke=color):
            self.rect(cx + (x - 12) * k, cy + (y - 12) * k, w * k, h * k, r * k, fill=fill, stroke=stroke, sw=sw if stroke else 0)

        if name == "coin":
            Cc(12, 12, 9)
            P([(12, 7.5), (12, 16.5)])
            P([(9.5, 9.5), (14.5, 9.5)])
            P([(9.5, 14.5), (14.5, 14.5)])
        elif name == "gem":
            P([(12, 3), (20, 10), (12, 21), (4, 10)], True)
            P([(4, 10), (20, 10)])
            P([(9, 10), (12, 3), (15, 10), (12, 21)], True)
        elif name == "paw":
            Cc(12, 15.5, 4.2, fill=color, stroke=None)
            for x, y in [(6, 10.5), (10, 6.5), (14, 6.5), (18, 10.5)]:
                Cc(x, y, 2.1, fill=color, stroke=None)
        elif name == "egg":
            self.path(f"M {cx:.1f} {cy - 9.5 * k:.1f} C {cx + 9 * k:.1f} {cy - 9.5 * k:.1f} {cx + 9.5 * k:.1f} {cy + 9.5 * k:.1f} {cx:.1f} {cy + 9.5 * k:.1f} C {cx - 9.5 * k:.1f} {cy + 9.5 * k:.1f} {cx - 9 * k:.1f} {cy - 9.5 * k:.1f} {cx:.1f} {cy - 9.5 * k:.1f} Z", stroke=color, sw=sw)
            P([(7.5, 13), (10, 11), (12, 13), (14, 11), (16.5, 13)])
        elif name == "car":
            R(3, 11, 18, 6, 2.5)
            P([(6, 11), (8, 6.5), (16, 6.5), (18, 11)])
            Cc(7.5, 17.5, 2, fill=color, stroke=None)
            Cc(16.5, 17.5, 2, fill=color, stroke=None)
        elif name == "home":
            P([(3.5, 11.5), (12, 4), (20.5, 11.5)])
            P([(6, 10), (6, 20), (18, 20), (18, 10)])
            R(10, 14, 4, 6, 1)
        elif name == "scroll":
            R(5, 4, 14, 16, 2.5)
            P([(8.5, 9), (15.5, 9)])
            P([(8.5, 12.5), (15.5, 12.5)])
            P([(8.5, 16), (13, 16)])
        elif name == "cart":
            P([(3, 5), (6, 5), (8.5, 15), (18, 15), (20, 8), (7, 8)])
            Cc(9.5, 19, 1.6, fill=color, stroke=None)
            Cc(17, 19, 1.6, fill=color, stroke=None)
        elif name == "grid":
            for x in (4.5, 13.5):
                for y in (4.5, 13.5):
                    R(x, y, 6, 6, 1.8)
        elif name == "lock":
            R(5.5, 10.5, 13, 10, 2.5)
            self.path(f"M {cx - 4 * k:.1f} {cy - 1.5 * k:.1f} V {cy - 4.5 * k:.1f} A {4 * k:.1f} {4 * k:.1f} 0 0 1 {cx + 4 * k:.1f} {cy - 4.5 * k:.1f} V {cy - 1.5 * k:.1f}", stroke=color, sw=sw)
        elif name == "star":
            pts = []
            for i in range(10):
                a = math.radians(-90 + i * 36)
                r = 9.5 if i % 2 == 0 else 4.2
                pts.append((12 + r * math.cos(a), 12 + r * math.sin(a)))
            P(pts, True)
        elif name == "bolt":
            P([(13.5, 3), (6, 13.5), (11.5, 13.5), (10, 21), (18, 10), (12.5, 10)], True)
        elif name == "mallet":
            ang = math.radians(-38)
            ca, sa = math.cos(ang), math.sin(ang)
            head = [(-6.5, -4), (6.5, -4), (6.5, 4), (-6.5, 4)]
            P([(9.5 + x * ca - y * sa, 8.5 + x * sa + y * ca) for x, y in head], True, fill=color)
            P([(11.5, 11), (19.5, 20.5)])
        elif name == "pin":
            self.path(f"M {cx:.1f} {cy + 9.5 * k:.1f} C {cx - 8 * k:.1f} {cy:.1f} {cx - 7 * k:.1f} {cy - 9.5 * k:.1f} {cx:.1f} {cy - 9.5 * k:.1f} C {cx + 7 * k:.1f} {cy - 9.5 * k:.1f} {cx + 8 * k:.1f} {cy:.1f} {cx:.1f} {cy + 9.5 * k:.1f} Z", stroke=color, sw=sw)
            Cc(12, 9.5, 2.4)
        elif name == "clock":
            Cc(12, 12, 9)
            P([(12, 7), (12, 12), (15.5, 14)])
        elif name == "close":
            P([(6, 6), (18, 18)])
            P([(18, 6), (6, 18)])
        elif name == "plus":
            P([(12, 5), (12, 19)])
            P([(5, 12), (19, 12)])
        elif name == "check":
            P([(5, 12.5), (10, 17.5), (19, 7)])
        elif name == "arrow_right":
            P([(5, 12), (19, 12)])
            P([(13, 6), (19, 12), (13, 18)])
        elif name == "arrow_up":
            P([(12, 19), (12, 5)])
            P([(6, 11), (12, 5), (18, 11)])
        elif name == "shield":
            P([(12, 3), (20, 6), (20, 12), (12, 21), (4, 12), (4, 6)], True)
        elif name == "trunk":
            R(4, 8, 16, 11, 2.5)
            P([(4, 12.5), (20, 12.5)])
            R(10, 11, 4, 3, 1)
        elif name == "info":
            Cc(12, 12, 9)
            P([(12, 11), (12, 16.5)])
            Cc(12, 7.8, 0.9, fill=color, stroke=None)
        elif name == "key":
            Cc(8, 12, 4.2)
            P([(12, 12), (20, 12)])
            P([(17, 12), (17, 15.5)])
        elif name == "flag":
            P([(6, 3.5), (6, 20.5)])
            P([(6, 5), (18, 5), (15, 9), (18, 13), (6, 13)], True)
        elif name == "exit":
            P([(10, 4), (4, 4), (4, 20), (10, 20)])
            P([(9, 12), (20, 12)])
            P([(15, 7), (20, 12), (15, 17)])
        else:
            Cc(12, 12, 9)

    # ---- output ----
    def svg(self):
        W, H = self.w * self.d, self.h * self.d
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W:.0f}" height="{H:.0f}" viewBox="0 0 {self.w} {self.h}">'
                f'<defs>{"".join(self.defs)}</defs>{"".join(self.parts)}</svg>')

    def save(self, name):
        os.makedirs(OUT, exist_ok=True)
        svg_path = os.path.join(OUT, name + ".svg")
        png_path = os.path.join(OUT, name + ".png")
        with open(svg_path, "w", encoding="utf-8") as f:
            f.write(self.svg())
        subprocess.run(["rsvg-convert", svg_path, "-o", png_path], check=True)
        from PIL import Image
        Image.open(png_path).convert("RGB").save(os.path.join(OUT, name + ".jpg"), quality=88, optimize=True)
        os.remove(png_path)
        os.remove(svg_path)


# ---------- shared drawings ----------
def backdrop(b, drive=False, night=False):
    """A flat stand in for the 3D view so the HUD is judged over a busy picture."""
    w, h = b.w, b.h
    sky_top, sky_bot = ("#2B3A67", "#5E6EA8") if night else ("#9FD8F2", "#FFD9B0")
    b.rect(0, 0, w, h, fill=b.grad(sky_top, sky_bot))
    b.circle(w * 0.78, h * 0.2, h * 0.07, fill="#FFF1DC" if not night else "#E9EEF5", op=0.9)
    hz = h * 0.5
    tones = ["#8D93A3", "#A9AFBF", "#C9CCD3"] if not night else ["#3A4158", "#465070", "#55608A"]
    xs = 0
    i = 0
    while xs < w:
        bw = w * (0.035 + 0.02 * ((i * 7) % 4))
        bh = h * (0.08 + 0.05 * ((i * 5) % 6))
        if 0.36 < xs / w < 0.46:
            bh = h * 0.34
        b.rect(xs, hz - bh, bw - w * 0.004, bh, fill=tones[i % 3])
        if night:
            for wy in range(3):
                b.rect(xs + bw * 0.2, hz - bh + bh * (0.15 + wy * 0.25), bw * 0.25, bh * 0.08, fill="#FFE2A0", op=0.9)
        xs += bw
        i += 1
    b.rect(0, hz, w, h * 0.06, fill="#2FC4D6" if not night else "#24507A")
    b.rect(0, hz + h * 0.06, w, h, fill="#5DBB63" if not night else "#2E6B4A")
    if drive:
        b.path(f"M {w * 0.3:.0f} {h} L {w * 0.46:.0f} {hz + h * 0.06:.0f} L {w * 0.54:.0f} {hz + h * 0.06:.0f} L {w * 0.7:.0f} {h} Z", fill="#3D4452")
        for t in range(5):
            y0 = hz + h * 0.08 + t * h * 0.09
            b.line(w * 0.5, y0, w * 0.5, y0 + h * 0.04, "#F4F1E6", max(2, w * 0.003 * (1 + t * 0.5)), cap="butt")
    else:
        b.rect(0, h * 0.8, w, h * 0.2, fill="#3D4452")
        b.rect(0, h * 0.77, w, h * 0.035, fill="#D9D4C7")
        for t in range(9):
            b.rect(w * (0.03 + t * 0.115), h * 0.895, w * 0.05, h * 0.012, fill="#F4F1E6")
        for hx, colr in [(0.12, "#FFC9B5"), (0.6, "#BFE3D0")]:
            x0 = w * hx
            b.rect(x0, h * 0.5, w * 0.2, h * 0.22, 6, fill=colr)
            b.path(f"M {x0 - w * 0.012:.0f} {h * 0.5:.0f} L {x0 + w * 0.1:.0f} {h * 0.4:.0f} L {x0 + w * 0.212:.0f} {h * 0.5:.0f} Z", fill="#E8836B" if hx < 0.5 else "#5E8FA8")
            b.rect(x0 + w * 0.03, h * 0.58, w * 0.045, h * 0.08, 3, fill="#9FD8F2" if not night else "#FFE2A0")
            b.rect(x0 + w * 0.12, h * 0.6, w * 0.04, h * 0.12, 3, fill="#B98557")
        for tx in (0.06, 0.4, 0.52, 0.9):
            b.rect(w * tx, h * 0.6, w * 0.008, h * 0.17, fill="#B08A5E")
            b.circle(w * tx + w * 0.004, h * 0.6, h * 0.06, fill="#3F9E5A")


def wallet(b, x, y, cash="$48.2K", income="+$312/s", gems="1,240", goal="Next: Bronze Belt $300", goal_frac=0.7):
    u = b.u
    b.pill(x, y, u(250), u(66))
    b.circle(x + u(33), y + u(33), u(22), fill=COL["Sun"], stroke=COL["Ink"], sw=u(3))
    b.glyph("coin", x + u(33), y + u(33), u(30), COL["Ink"])
    b.text(x + u(66), y + u(32), cash, u(T["TextSize"]["Title"]), 800)
    b.text(x + u(67), y + u(53), income, u(T["TextSize"]["Caption"]) * 1.1, 700, COL["TextGood"])
    b.circle(x + u(222), y + u(33), u(15), fill=COL["Mint"], stroke=COL["Ink"], sw=u(2))
    b.glyph("plus", x + u(222), y + u(33), u(16), COL["Ink"])
    gy = y + u(78)
    b.pill(x, gy, u(168), u(48))
    b.circle(x + u(25), gy + u(24), u(16), fill=COL["Violet"], stroke=COL["Ink"], sw=u(3))
    b.glyph("gem", x + u(25), gy + u(24), u(20), COL["TextOnDark"])
    b.text(x + u(52), gy + u(32), gems, u(T["TextSize"]["Label"]), 800)
    cy = gy + u(62)
    b.shadow(x, cy, u(290), u(58), u(14))
    b.rect(x, cy, u(290), u(58), u(14), fill=COL["Paper"], stroke=COL["Ink"], sw=u(3))
    b.glyph("flag", x + u(24), cy + u(22), u(22), COL["TealDeep"])
    b.text(x + u(44), cy + u(28), goal, u(T["TextSize"]["Caption"]) * 1.15, 700)
    b.bar(x + u(14), cy + u(38), u(262), u(12), goal_frac, COL["Teal"])


def minimap(b, cx, cy, d, night_frac=0.3):
    u = b.u
    b.circle(cx, cy + u(5), d / 2 + u(8), fill=COL["Shade"], op=0.28)
    b.circle(cx, cy, d / 2 + u(8), fill=COL["Paper"], stroke=COL["Ink"], sw=u(3))
    b.arc(cx, cy, d / 2 + u(1), 0, 240, COL["Sun"], u(7))
    b.arc(cx, cy, d / 2 + u(1), 240, 359.9, COL["VioletDeep"], u(7))
    b.circle(cx, cy, d / 2 - u(6), fill="#BFE6C3", stroke=COL["Ink"], sw=u(2))
    b.circle(cx, cy, d * 0.2, fill="none", stroke=COL["InkSoft"], sw=u(6), op=0.55)
    for a in (0, 90, 180, 270):
        rad = math.radians(a)
        b.line(cx + d * 0.2 * math.cos(rad), cy + d * 0.2 * math.sin(rad), cx + (d / 2 - u(8)) * math.cos(rad), cy + (d / 2 - u(8)) * math.sin(rad), COL["InkSoft"], u(6), op=0.55, cap="butt")
    b.circle(cx, cy, d * 0.09, fill="#7FD0E8")
    b.circle(cx + d * 0.26, cy - d * 0.17, u(7), fill=COL["Teal"], stroke=COL["Ink"], sw=u(2))
    b.circle(cx - d * 0.2, cy + d * 0.24, u(6), fill=COL["Coral"], stroke=COL["Ink"], sw=u(2))
    b.circle(cx - d * 0.3, cy - d * 0.12, u(6), fill=COL["Sun"], stroke=COL["Ink"], sw=u(2))
    b.path(f"M {cx:.1f} {cy - u(9):.1f} L {cx + u(7):.1f} {cy + u(7):.1f} L {cx:.1f} {cy + u(3):.1f} L {cx - u(7):.1f} {cy + u(7):.1f} Z", fill=COL["Paper"], stroke=COL["Ink"], sw=u(2))
    b.text(cx, cy - d / 2 + u(24), "N", u(13), 800, COL["Ink"], "middle")


def rail(b, right, top, badges=(None, 2, None, 3, None)):
    """A row of five round buttons whose right edge is at `right`. Returns the y of its bottom edge."""
    u = b.u
    d = u(T["Layout"]["TouchTargetMin"])
    gap = u(T["Space"]["M"])
    names = ["grid", "paw", "car", "scroll", "cart"]
    for i, (g, bd) in enumerate(zip(names, badges)):
        cx = right - d / 2 - (len(names) - 1 - i) * (d + gap)
        fill = COL["Sun"] if g == "cart" else COL["Paper"]
        b.round_button(cx, top + d / 2, d, g, fill=fill, badge=bd)
    return top + d


def event_strip(b, cx, y, chip_label="Egg Rush in 0:42", lines=("A Golden Tide Egg is at the Tide Pools", "Mika hatched a Legendary Golden Goose")):
    u = b.u
    w = u(250)
    b.chip(cx - w / 2, y, w, u(40), chip_label, fill=COL["VioletDeep"], glyph="clock", size=u(18))
    for i, ln in enumerate(lines):
        ww = u(len(ln) * 9.4 + 36)
        yy = y + u(50) + i * u(34)
        b.rect(cx - ww / 2, yy, ww, u(28), u(14), fill=COL["Shade"], op=1 - T["TextStripTransparency"])
        b.text(cx, yy + u(20), ln, u(16), 600, COL["TextOnDark"], "middle")


def prompt(b, cx, y, key="E", verb="Grab egg", ring=0.6, touch=False):
    u = b.u
    w, h = u(228), u(64)
    b.pill(cx - w / 2, y, w, h)
    kx = cx - w / 2 + u(34)
    b.circle(kx, y + h / 2, u(22), fill=COL["Ink"])
    if touch:
        b.circle(kx, y + h / 2, u(9), fill=COL["TextOnDark"])
    else:
        b.text(kx, y + h / 2 + u(8), key, u(22), 800, COL["TextOnDark"], "middle")
    b.arc(kx, y + h / 2, u(27), 0, 360 * ring, COL["Teal"], u(5))
    b.text(kx + u(38), y + h / 2 + u(9), verb, u(T["TextSize"]["Title"]), 800)


def carry_strip(b, cx, y, eggs=2, cap=3, trunk="3/6"):
    u = b.u
    w = u(250)
    b.rect(cx - w / 2, y, w, u(44), u(22), fill=COL["Shade"], op=1 - T["TextStripTransparency"])
    for i in range(cap):
        ex = cx - w / 2 + u(30) + i * u(34)
        b.glyph("egg", ex, y + u(22), u(26), COL["Sun"] if i < eggs else COL["Mist"])
    b.glyph("trunk", cx + u(52), y + u(22), u(24), COL["TextOnDark"])
    b.text(cx + u(72), y + u(29), trunk, u(18), 800, COL["TextOnDark"])


def boost_chips(b, x_right, y, stacked=False):
    u = b.u
    for i, (g, t, c) in enumerate([("bolt", "12:40", "Sun"), ("star", "04:15", "VioletDeep")]):
        w = u(104)
        if stacked:
            x, yy = x_right - w, y + i * u(42)
        else:
            x, yy = x_right - (i + 1) * (w + u(8)) + u(8), y
        b.chip(x, yy, w, u(34), t, fill=COL[c], ink=text_on(c), glyph=g, size=u(16))


def label(b, x, y, s):
    b.text(x, y, s.upper(), 13, 700, COL["TextMuted"], spacing=1.2)


# ---------- board 1: tokens and components ----------
def board_tokens():
    b = Board(1920, 1500, 1.0)
    b.rect(0, 0, b.w, b.h, fill=COL["Mist"])
    b.text(60, 84, "Sticker UI · tokens and components", 44, 800)
    b.text(60, 122, "Drawn from Config/Theme. Stand in font here; in game use Theme.Font.Family. Sizes are for a 1080 pixel tall view. Names and numbers are samples.", 20, 500, COL["TextMuted"])

    label(b, 60, 176, "Color roles")
    names = ["Paper", "Sand", "Mist", "Ink", "InkSoft", "Shade", "Teal", "TealDeep", "Coral", "CoralDeep", "Sun", "SunDeep", "Violet", "VioletDeep", "Mint", "MintDeep", "Sky", "Warn", "Danger", "TextMuted"]
    for i, n in enumerate(names):
        x = 60 + (i % 10) * 180
        y = 194 + (i // 10) * 112
        b.rect(x, y, 160, 64, 14, fill=COL[n], stroke=COL["Ink"], sw=3)
        b.text(x, y + 88, n, 17, 700)
        b.text(x + 160, y + 88, COL[n], 13, 500, COL["TextMuted"], "end")

    label(b, 60, 446, "Rarity colors (always shown with the rarity name)")
    for i, (n, c) in enumerate(RAR.items()):
        x = 60 + i * 180
        b.rect(x, 464, 160, 40, 20, fill=c, stroke=COL["Ink"], sw=3)
        b.text(x + 80, 491, n, 17, 800, on_rarity(n), "middle")

    label(b, 60, 566, "Type scale")
    y = 600
    for n in ["Mega", "Display", "Headline", "Title", "Label", "Body", "Caption"]:
        sz = T["TextSize"][n]
        y += sz * 0.9
        b.text(60, y, {"Mega": "$1.23M", "Display": "Golden Goose", "Headline": "Bayline Motors", "Title": "Grab egg", "Label": "Set active", "Body": "Your egg is hatching.", "Caption": "Earns more once you reach Harbor Docks"}[n], sz, 800 if sz >= 26 else (700 if sz >= 20 else 500))
        b.text(560, y, f"{n} {sz}", 15, 600, COL["TextMuted"])
        y += 18

    label(b, 760, 566, "Buttons: idle, pressed, disabled")
    kinds = [("Teal", "Place"), ("Mint", "$2K"), ("Violet", "600"), ("Sun", "View"), ("Coral", "Release")]
    notes = ["primary", "buy with cash", "buy with gems", "premium", "danger, hold to confirm"]
    for i, ((c, lb), note) in enumerate(zip(kinds, notes)):
        y = 590 + i * 84
        gl = {"Mint": "coin", "Violet": "gem"}.get(c)
        b.button(760, y, 190, 60, lb, c, glyph=gl)
        b.button(970, y, 190, 60, lb, c, "pressed", glyph=gl)
        b.button(1180, y, 190, 60, lb, c, "disabled")
        b.text(1392, y + 38, note, 17, 600, COL["TextMuted"])
    b.button(760, 590 + 5 * 84, 190, 60, "Cancel", state="ghost")
    b.text(970, 590 + 5 * 84 + 38, "ghost", 17, 600, COL["TextMuted"])
    b.button(1180, 590 + 5 * 84, 190, 60, "Coming soon", state="disabled")
    b.text(1392, 590 + 5 * 84 + 38, "a purchase that is not on sale yet", 17, 600, COL["TextMuted"])

    label(b, 60, 1120, "Panel, tabs, card, price tag, progress")
    b.panel(60, 1140, 760, 320)
    b.header(60, 1140, 760, 72)
    b.glyph("paw", 100, 1176, 34, COL["Ink"])
    b.text(130, 1187, "Pets", 30, 800)
    b.circle(778, 1176, 22, fill=COL["Coral"], stroke=COL["Ink"], sw=3)
    b.glyph("close", 778, 1176, 20, text_on("Coral"))
    for i, (t, on) in enumerate([("Home", True), ("Storage", False), ("Followers", False)]):
        x = 90 + i * 150
        b.text(x, 1250, t, 20, 800 if on else 600, COL["Ink"] if on else COL["TextMuted"])
        if on:
            b.rect(x - 4, 1260, 68, 6, 3, fill=COL["Teal"])
    for i, (nm, rr, inc, st) in enumerate([("Duckling", "Common", "$1/s", None), ("Painted Turtle", "Rare", "$4/s", "New"), ("Golden Goose", "Legendary", "$30/s", "Locked")]):
        x = 90 + i * 236
        b.shadow(x, 1284, 216, 150, 14)
        b.rect(x, 1284, 216, 150, 14, fill=COL["Paper"], stroke=COL["Ink"], sw=3)
        b.rect(x + 10, 1294, 196, 76, 10, fill=COL["Sand"])
        b.circle(x + 108, 1336, 26, fill=RAR[rr], op=0.9)
        b.circle(x + 98, 1330, 5, fill=COL["Shade"])
        b.circle(x + 118, 1330, 5, fill=COL["Shade"])
        b.rect(x + 10, 1376, 196, 8, 4, fill=RAR[rr])
        b.text(x + 12, 1408, nm, 18, 800)
        b.text(x + 12, 1426, rr, 13, 600, COL["TextMuted"])
        b.text(x + 204, 1408, inc, 16, 800, COL["TextGood"], "end")
        if st:
            b.rect(x + 138, 1300, 62, 24, 12, fill=COL["Coral"] if st == "New" else COL["Ink"])
            b.text(x + 169, 1317, st, 13, 800, text_on("Coral") if st == "New" else text_on("Ink"), "middle")

    b.pill(880, 1150, 170, 52, shadow=False)
    b.glyph("coin", 908, 1176, 26, COL["SunDeep"])
    b.text(930, 1184, "$30K", 22, 800)
    b.pill(1070, 1150, 250, 52, shadow=False)
    b.glyph("coin", 1098, 1176, 26, COL["TextBad"])
    b.text(1120, 1184, "Need $1.2K more", 20, 800, COL["TextBad"])
    b.bar(880, 1228, 440, 22, 0.62)
    b.text(1334, 1246, "Sprint 12", 16, 600, COL["TextMuted"])
    b.circle(912, 1310, 30, fill=COL["Sand"], stroke=COL["Ink"], sw=3)
    b.arc(912, 1310, 30, 0, 250, COL["Teal"], 7)
    b.text(912, 1316, "0:42", 15, 800, COL["Ink"], "middle")
    b.text(960, 1316, "Ring: timers, holds, cooldowns", 16, 600, COL["TextMuted"])
    label(b, 880, 1384, "Toast, banner")
    b.rect(880, 1400, 420, 48, 24, fill=COL["Ink"])
    b.glyph("check", 910, 1424, 22, COL["Mint"])
    b.text(934, 1431, "Egg delivered. Hatching now.", 18, 700, COL["TextOnDark"])
    b.rect(1330, 1400, 530, 48, 24, fill=COL["Coral"], stroke=COL["Ink"], sw=3)
    b.glyph("arrow_right", 1362, 1424, 22, text_on("Coral"))
    b.text(1386, 1431, "Otis is carrying your Mallard. Bonk them.", 18, 800, text_on("Coral"))

    label(b, 1420, 1120, "Glyphs: one weight, one color")
    gl = ["coin", "gem", "paw", "egg", "car", "home", "scroll", "cart", "grid", "lock", "star", "bolt", "mallet", "pin", "clock", "shield", "trunk", "info", "key", "flag", "check", "plus", "close", "exit"]
    for i, g in enumerate(gl):
        x = 1420 + (i % 8) * 58
        y = 1150 + (i // 8) * 70
        b.rect(x, y, 48, 48, 12, fill=COL["Paper"], stroke=COL["Ink"], sw=2)
        b.glyph(g, x + 24, y + 24, 28, COL["Ink"])
    b.save("01-tokens-components")


# ---------- board 2: HUD on a phone ----------
def board_hud_phone():
    W, H = 844, 390
    s = max(T["Layout"]["MinScale"], min(T["Layout"]["MaxScale"], H / T["Layout"]["ReferenceHeight"]))
    b = Board(W, H, s, density=2.0)
    backdrop(b)
    u = b.u
    notch = 47
    m = notch + u(T["Layout"]["HudMargin"])
    top = u(T["Layout"]["HudMargin"])
    # the engine's own controls, shown as ghosts so the HUD keeps clear of them
    b.rect(m - u(6), top - u(4), 96, 34, 17, fill=COL["Shade"], stroke=COL["Paper"], sw=u(3), op=0.3)
    b.text(m + 42, top + 18, "Roblox", 11, 700, COL["Paper"], "middle", op=0.8)
    b.circle(m + u(120), H - 92, 58, fill=COL["Shade"], stroke=COL["Paper"], sw=u(3), op=0.25, dash="6 6")
    b.circle(m + u(120), H - 92, 24, fill=COL["Paper"], op=0.35)
    jx, jy = W - m - 44, H - 70
    b.circle(jx, jy, 35, fill=COL["Shade"], stroke=COL["Paper"], sw=u(3), op=0.3, dash="6 6")
    b.glyph("arrow_up", jx, jy, 30, COL["Paper"])

    wallet(b, m, 62)
    event_strip(b, W / 2, top, lines=("Golden Tide Egg at the Tide Pools",))
    bottom = rail(b, W - m, top)
    md = u(150)
    minimap(b, W - m - md / 2 - u(8), bottom + u(20) + md / 2, md)
    boost_chips(b, W - m - md - u(30), bottom + u(26), stacked=True)
    d = u(T["Layout"]["TouchTargetMin"])
    for (ang, g, fill, ink, size) in [(192, "mallet", COL["Coral"], text_on("Coral"), d), (238, "car", COL["Paper"], COL["Ink"], d), (284, "home", COL["Paper"], COL["Ink"], d)]:
        rad = math.radians(ang)
        b.round_button(jx + 88 * math.cos(rad), jy + 88 * math.sin(rad), size, g, fill=fill, ink=ink)
    carry_strip(b, W / 2, H - u(150))
    prompt(b, W / 2, H - u(92), verb="Grab egg", touch=True)
    b.save("02-hud-phone-on-foot")


# ---------- board 3: HUD on desktop, driving ----------
def board_hud_drive():
    W, H = 1920, 1080
    b = Board(W, H, 1.0)
    backdrop(b, drive=True)
    u = b.u
    m = T["Layout"]["HudMargin"] + 8
    b.rect(m, 14, 150, 48, 24, fill=COL["Shade"], stroke=COL["Paper"], sw=3, op=0.3)
    b.text(m + 75, 44, "Roblox", 15, 700, COL["Paper"], "middle", op=0.8)
    wallet(b, m, 400, cash="$3.71M", income="+$18.4K/s", gems="2,905", goal="Next: Harbor Hauler $2.5M", goal_frac=0.86)
    event_strip(b, W / 2, 22, chip_label="Grand Prix in 0:31", lines=("Downtown Circuit. Drive into the start grid to join.",))
    bottom = rail(b, W - m, 22)
    minimap(b, W - m - 118, bottom + 30 + 110, 220)
    boost_chips(b, W - m, bottom + 30 + 220 + 26)
    # tracker for a job
    b.panel(W / 2 - 230, H - 330, 460, 92)
    b.glyph("pin", W / 2 - 196, H - 284, 34, COL["TealDeep"])
    b.text(W / 2 - 168, H - 290, "ZipDrop · Deliver to Bay Museum", 21, 800)
    b.text(W / 2 - 168, H - 262, "0:18 left for the speed bonus · streak 3", 16, 600, COL["TextMuted"])
    b.bar(W / 2 - 212, H - 256, 424, 10, 0.55, COL["Sun"])
    # speedometer
    cx, cy, r = W / 2, H - 118, 108
    b.circle(cx, cy + 5, r + 14, fill=COL["Shade"], op=0.28)
    b.circle(cx, cy, r + 14, fill=COL["Paper"], stroke=COL["Ink"], sw=3)
    b.arc(cx, cy, r, 225, 495, COL["Sand"], 16)
    b.arc(cx, cy, r, 225, 225 + 270 * 0.74, COL["Teal"], 16)
    b.arc(cx, cy, r, 225 + 270 * 0.86, 225 + 270 * 0.875, COL["Coral"], 22)
    b.text(cx, cy + 14, "88", 64, 800, COL["Ink"], "middle")
    b.text(cx, cy + 44, "MPH", 17, 700, COL["TextMuted"], "middle")
    b.rect(cx - 22, cy + 58, 44, 28, 14, fill=COL["Ink"])
    b.text(cx, cy + 78, "C", 17, 800, COL["TextOnDark"], "middle")
    # nitro, trunk, exit
    b.pill(cx + 150, cy + 24, 250, 44)
    b.glyph("bolt", cx + 176, cy + 46, 24, COL["SunDeep"])
    b.bar(cx + 196, cy + 37, 190, 18, 0.64, COL["Sun"])
    b.pill(cx + 150, cy - 34, 128, 44)
    b.glyph("trunk", cx + 178, cy - 12, 24, COL["Ink"])
    b.text(cx + 200, cy - 4, "1/2", 20, 800)
    b.pill(cx - 290, cy + 24, 132, 44)
    b.rect(cx - 282, cy + 32, 28, 28, 7, fill=COL["Ink"])
    b.text(cx - 268, cy + 53, "F", 17, 800, COL["TextOnDark"], "middle")
    b.text(cx - 244, cy + 54, "Exit", 20, 800)
    b.save("03-hud-desktop-driving")


# ---------- board 4: Pets screen ----------
def board_pets():
    W, H = 1920, 1080
    b = Board(W, H, 1.0)
    backdrop(b)
    b.rect(0, 0, W, H, fill=COL["Scrim"], op=1 - T["ScrimTransparency"])
    pw, ph = T["Layout"]["PanelMaxWidth"], T["Layout"]["PanelMaxHeight"]
    x, y = (W - pw) / 2, (H - ph) / 2
    b.panel(x, y, pw, ph)
    b.header(x, y, pw, 76)
    b.glyph("paw", x + 44, y + 38, 36, COL["Ink"])
    b.text(x + 76, y + 50, "Pets", 34, 800)
    b.circle(x + pw - 42, y + 38, 24, fill=COL["Coral"], stroke=COL["Ink"], sw=3)
    b.glyph("close", x + pw - 42, y + 38, 22, text_on("Coral"))
    for i, (t, on) in enumerate([("Home", True), ("Storage  24/60", False), ("Followers  3/3", False)]):
        tx = x + 36 + [0, 120, 320][i]
        b.text(tx, y + 116, t, 21, 800 if on else 600, COL["Ink"] if on else COL["TextMuted"])
        if on:
            b.rect(tx - 4, y + 128, 72, 6, 3, fill=COL["Teal"])
    b.pill(x + pw - 330, y + 92, 300, 44, fill=COL["Sand"], shadow=False)
    b.glyph("coin", x + pw - 304, y + 114, 24, COL["SunDeep"])
    b.text(x + pw - 284, y + 122, "$71/s · 8 of 8 slots", 18, 800)

    b.text(x + 36, y + 176, "Showcase", 20, 800)
    b.rect(x + 152, y + 158, 232, 26, 13, fill=COL["Coral"])
    b.text(x + 268, y + 176, "Earns more · can be snatched", 14, 800, text_on("Coral"), "middle")
    pets = [("Golden Goose", "Legendary", "$45/s", True), ("Mallard", "Rare", "$6/s", False)]
    for i in range(2):
        nm, rr, inc, safe = pets[i]
        cx = x + 36 + i * 250
        b.shadow(cx, y + 196, 230, 150, 14)
        b.rect(cx, y + 196, 230, 150, 14, fill=COL["Paper"], stroke=COL["Ink"], sw=3)
        b.rect(cx + 10, y + 206, 210, 76, 10, fill=COL["Sand"])
        b.circle(cx + 115, y + 248, 28, fill=RAR[rr])
        b.circle(cx + 104, y + 242, 5, fill=COL["Shade"])
        b.circle(cx + 126, y + 242, 5, fill=COL["Shade"])
        b.rect(cx + 10, y + 288, 210, 8, 4, fill=RAR[rr])
        b.text(cx + 12, y + 320, nm, 18, 800)
        b.text(cx + 12, y + 338, rr, 13, 600, COL["TextMuted"])
        b.text(cx + 218, y + 320, inc, 16, 800, COL["TextGood"], "end")
        if safe:
            b.circle(cx + 204, y + 222, 15, fill=COL["Teal"], stroke=COL["Ink"], sw=2)
            b.glyph("shield", cx + 204, y + 222, 17, text_on("Teal"))
    b.rect(x + 36 + 2 * 250, y + 196, 230, 150, 14, fill=COL["Sand"], stroke=COL["TextMuted"], sw=2)
    b.glyph("plus", x + 36 + 2 * 250 + 115, y + 258, 34, COL["TextMuted"])
    b.text(x + 36 + 2 * 250 + 115, y + 316, "Add a stand", 16, 700, COL["TextMuted"], "middle")

    b.text(x + 36, y + 392, "Inside", 20, 800)
    b.rect(x + 108, y + 374, 60, 26, 13, fill=COL["Teal"])
    b.text(x + 138, y + 392, "Safe", 14, 800, text_on("Teal"), "middle")
    inside = [("Duckling", "Common"), ("Pond Frog", "Common"), ("Koi", "Uncommon"), ("Park Squirrel", "Uncommon"), ("Painted Turtle", "Rare"), ("Silver Swan", "Epic")]
    for i, (nm, rr) in enumerate(inside):
        cx = x + 36 + i * 162
        b.rect(cx, y + 412, 148, 132, 14, fill=COL["Paper"], stroke=COL["Ink"], sw=3)
        b.rect(cx + 8, y + 420, 132, 60, 10, fill=COL["Sand"])
        b.circle(cx + 74, y + 452, 22, fill=RAR[rr])
        b.circle(cx + 66, y + 447, 4, fill=COL["Shade"])
        b.circle(cx + 82, y + 447, 4, fill=COL["Shade"])
        b.rect(cx + 8, y + 486, 132, 7, 3.5, fill=RAR[rr])
        b.text(cx + 10, y + 516, nm, 16, 800)
        b.text(cx + 10, y + 533, rr, 12, 600, COL["TextMuted"])
    b.line(x + 30, y + ph - 96, x + pw - 30, y + ph - 96, COL["Sand"], 3, cap="butt")
    b.text(x + 36, y + ph - 44, "Tap a slot to place, swap or remove.", 18, 500, COL["TextMuted"])
    b.button(x + pw - 468, y + ph - 78, 200, 56, "More storage", state="ghost", size=18)
    b.button(x + pw - 248, y + ph - 78, 212, 56, "Open storage", "Teal", size=20)
    b.save("04-screen-pets")


# ---------- board 5: Shop and Details ----------
def board_shop():
    W, H = 1920, 1080
    b = Board(W, H, 1.0)
    backdrop(b, night=True)
    b.rect(0, 0, W, H, fill=COL["Scrim"], op=1 - T["ScrimTransparency"])
    pw, ph = T["Layout"]["PanelMaxWidth"], T["Layout"]["PanelMaxHeight"]
    x, y = (W - pw) / 2 - 190, (H - ph) / 2
    b.panel(x, y, pw, ph)
    b.header(x, y, pw, 76)
    b.glyph("cart", x + 44, y + 38, 36, COL["Ink"])
    b.text(x + 76, y + 50, "Shop", 34, 800)
    b.circle(x + pw - 42, y + 38, 24, fill=COL["Coral"], stroke=COL["Ink"], sw=3)
    b.glyph("close", x + pw - 42, y + 38, 22, text_on("Coral"))
    tabs = ["Featured", "Passes", "Boosts", "Eggs", "Cash", "Membership"]
    tx = x + 36
    for t in tabs:
        on = t == "Eggs"
        b.text(tx, y + 116, t, 21, 800 if on else 600, COL["Ink"] if on else COL["TextMuted"])
        if on:
            b.rect(tx - 4, y + 128, 52, 6, 3, fill=COL["Teal"])
        tx += len(t) * 12.4 + 44
    cards = [("Royal Egg", "Royal pets earn at your furthest district.", "#7B2CBF", "99"), ("Royal Egg x3", "Royal pets earn at your furthest district.", "#7B2CBF", "249"), ("Festival Egg", "Also earned with Festival Tokens.", "#FF6B6B", "79")]
    for i, (nm, ds, c, price) in enumerate(cards):
        cx = x + 36 + i * 326
        b.shadow(cx, y + 160, 306, 400, 14)
        b.rect(cx, y + 160, 306, 400, 14, fill=COL["Paper"], stroke=COL["Ink"], sw=3)
        b.rect(cx + 12, y + 172, 282, 170, 10, fill=COL["Sand"])
        b.path(f"M {cx + 153:.0f} {y + 196:.0f} C {cx + 205:.0f} {y + 196:.0f} {cx + 208:.0f} {y + 318:.0f} {cx + 153:.0f} {y + 318:.0f} C {cx + 98:.0f} {y + 318:.0f} {cx + 101:.0f} {y + 196:.0f} {cx + 153:.0f} {y + 196:.0f} Z", fill=c, stroke=COL["Ink"], sw=3)
        b.rect(cx + 108, y + 250, 90, 14, 7, fill=COL["Sun"], stroke=COL["Ink"], sw=2)
        b.text(cx + 16, y + 378, nm, 24, 800)
        b.text(cx + 16, y + 404, ds, 14, 500, COL["TextMuted"])
        b.button(cx + 16, y + 424, 274, 50, "Details", state="ghost", size=18)
        b.button(cx + 16, y + 486, 274, 58, "Coming soon" if i == 2 else price + " Robux", "Sun", "disabled" if i == 2 else "idle", size=20)
    b.text(x + 36, y + ph - 40, "Every paid egg shows its chances before you buy. Chances update when luck is active.", 17, 500, COL["TextMuted"])

    # Details overlay
    dx, dy, dw, dh = x + pw - 210, y - 10, 560, 700
    b.panel(dx, dy, dw, dh)
    b.glyph("info", dx + 40, dy + 44, 30, COL["Ink"])
    b.text(dx + 66, dy + 54, "Royal Egg · Details", 26, 800)
    b.rect(dx + 28, dy + 78, 220, 30, 15, fill=COL["VioletDeep"])
    b.text(dx + 138, dy + 99, "Luck now: x1.25", 15, 800, text_on("VioletDeep"), "middle")
    rows = [("Royal Corgi", "Rare", "35%"), ("Velvet Cat", "Rare", "35%"), ("Crown Swan", "Epic", "14%"), ("Gem Tortoise", "Epic", "14%"), ("King Lion", "Legendary", "1.8%"), ("Diamond Dragon", "Mythic", "0.2%")]
    for i, (nm, rr, pc) in enumerate(rows):
        ry = dy + 128 + i * 58
        b.rect(dx + 28, ry, dw - 56, 50, 12, fill=COL["Sand"] if i % 2 == 0 else COL["Paper"])
        b.rect(dx + 36, ry + 9, 10, 32, 5, fill=RAR[rr])
        b.text(dx + 60, ry + 24, nm, 19, 800)
        b.text(dx + 60, ry + 42, rr, 13, 600, COL["TextMuted"])
        b.text(dx + dw - 44, ry + 32, pc, 21, 800, COL["Ink"], "end")
    fy = dy + 128 + 6 * 58 + 14
    b.text(dx + 28, fy + 10, "Finish", 16, 800)
    b.text(dx + 28, fy + 36, "Gold 2.5%   Diamond 0.25%   Rainbow 0.025%", 16, 600, COL["InkSoft"])
    b.text(dx + 28, fy + 72, "Size", 16, 800)
    b.text(dx + 28, fy + 98, "Big 5%   Huge 0.375%", 16, 600, COL["InkSoft"])
    b.text(dx + 28, fy + 138, "Every pet in this egg is Rare or better, so luck", 15, 500, COL["TextMuted"])
    b.text(dx + 28, fy + 158, "raises finish and size chances only.", 15, 500, COL["TextMuted"])
    b.text(dx + 28, dy + dh - 34, "Chances are rounded.", 15, 500, COL["TextMuted"])
    b.button(dx + dw - 190, dy + dh - 70, 162, 50, "Close", state="ghost", size=18)
    b.save("05-screen-shop-details")


# ---------- board 6: hatch reveal ----------
def board_reveal():
    W, H = 1920, 1080
    b = Board(W, H, 1.0)
    backdrop(b)
    wallet(b, 24, 400)
    bottom = rail(b, W - 24, 22)
    minimap(b, W - 24 - 118, bottom + 30 + 110, 220)
    for i, (g, k) in enumerate([("mallet", "Q"), ("car", "V"), ("home", "H"), ("lock", "L")]):
        b.round_button(24 + 40 + i * 92, H - 76, 72, g, key=k, fill=COL["Coral"] if g == "mallet" else COL["Paper"], ink=text_on("Coral") if g == "mallet" else COL["Ink"])
    cw, ch = 640, 520
    x, y = (W - cw) / 2, H - ch - 70
    c = RAR["Legendary"]
    for i, rr in enumerate([330, 250, 170]):
        b.circle(W / 2, y + 190, rr, fill=c, op=0.10 + i * 0.05)
    for a in range(0, 360, 30):
        rad = math.radians(a)
        b.line(W / 2 + 150 * math.cos(rad), y + 190 + 150 * math.sin(rad), W / 2 + 300 * math.cos(rad), y + 190 + 300 * math.sin(rad), COL["Sun"], 10, op=0.55)
    b.panel(x, y + 230, cw, ch - 230)
    # the pet: a Toybox goose head and body
    b.circle(W / 2, y + 200, 112, fill="#FFD23F", stroke=COL["Ink"], sw=4)
    b.circle(W / 2, y + 96, 86, fill="#FFD23F", stroke=COL["Ink"], sw=4)
    b.circle(W / 2 - 34, y + 104, 15, fill=COL["Shade"])
    b.circle(W / 2 + 34, y + 104, 15, fill=COL["Shade"])
    b.circle(W / 2 - 29, y + 98, 5, fill=COL["Paper"])
    b.circle(W / 2 + 39, y + 98, 5, fill=COL["Paper"])
    b.path(f"M {W / 2 - 22:.0f} {y + 128:.0f} L {W / 2 + 22:.0f} {y + 128:.0f} L {W / 2:.0f} {y + 152:.0f} Z", fill=COL["Warn"], stroke=COL["Ink"], sw=4)
    b.rect(x + 150, y + 262, cw - 300, 44, 22, fill=c, stroke=COL["Ink"], sw=3)
    b.text(W / 2, y + 293, "LEGENDARY", 22, 800, COL["Ink"], "middle", spacing=2)
    b.rect(x + 40, y + 248, 76, 32, 16, fill=COL["Coral"], stroke=COL["Ink"], sw=3)
    b.text(x + 78, y + 271, "New", 17, 800, text_on("Coral"), "middle")
    b.text(W / 2, y + 372, "Golden Goose", T["TextSize"]["Display"], 800, COL["Ink"], "middle")
    for i, (t, fc) in enumerate([("Gold", COL["Sun"]), ("Big", COL["Sky"])]):
        b.rect(W / 2 - 118 + i * 124, y + 392, 112, 34, 17, fill=fc, stroke=COL["Ink"], sw=2)
        b.text(W / 2 - 62 + i * 124, y + 416, t, 17, 800, COL["Ink"], "middle")
    b.glyph("coin", W / 2 - 62, y + 462, 30, COL["SunDeep"])
    b.text(W / 2 - 40, y + 472, "$90/s", 28, 800, COL["TextGood"])
    b.text(W / 2, y + ch - 14, "Tap to continue", 16, 600, COL["TextMuted"], "middle")
    b.save("06-hatch-reveal")


if __name__ == "__main__":
    board_tokens()
    board_hud_phone()
    board_hud_drive()
    board_pets()
    board_shop()
    board_reveal()
    print("boards written to", OUT)
