"""Paints posters for the museum's past exhibitions. All of them are invented.

tools/museum/prints.py calls this and packs the posters with the prints. To see one alone:
  python3 tools/museum/posters.py PROJECT_FOLDER whales out.png

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import math, sys
import numpy as np
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter
W, H, S = 800, 1200, 2 # Painted at twice the size, then made smaller.
FONTS = Path(__file__).resolve().parents[2] / "art/fonts"
MUSEUM = "WEXCOMBE MUSEUM OF NATURAL HISTORY"


class Sheet:
    def __init__(self, paper):
        self.im = Image.new("RGB", (W * S, H * S), paper); self.d = ImageDraw.Draw(self.im)

    def poly(self, points, ink): self.d.polygon([(x * S, y * S) for x, y in points], fill=ink)
    def disc(self, x, y, r, ink, ry=None): ry = ry or r; self.d.ellipse([(x - r) * S, (y - ry) * S, (x + r) * S, (y + ry) * S], fill=ink)
    def box(self, x0, y0, x1, y1, ink): self.d.rectangle([x0 * S, y0 * S, x1 * S, y1 * S], fill=ink)

    def line(self, points, wide, ink):
        self.d.line([(x * S, y * S) for x, y in points], fill=ink, width=round(wide * S), joint="curve")
        for x, y in (points[0], points[-1]): self.disc(x, y, wide / 2, ink)

    def words(self, text, y, size, font, ink, x=W / 2, wide=None, anchor="mm"):
        f = ImageFont.truetype(str(FONTS / (font + ".ttf")), size * S)
        if wide: # As large as fits this width.
            size = size * wide * S / f.getlength(text); f = ImageFont.truetype(str(FONTS / (font + ".ttf")), round(size * S))
        self.d.text((x * S, y * S), text, font=f, fill=ink, anchor=anchor)

    def finish(self, seed):
        """Smaller, with the uneven ink and soft folds of an old poster."""
        a = np.asarray(self.im.resize((W, H), Image.LANCZOS)).astype(float) / 255
        rng = np.random.default_rng(seed)
        a *= (1 + .05 * (gaussian_filter(rng.random((H, W)), .7) - .5) * 2.2 + .5 * (gaussian_filter(rng.random((H, W)), 40) - .5))[..., None]
        yy, xx = np.mgrid[0:H, 0:W]
        for at in (H / 3, 2 * H / 3): a += (.035 * np.exp(-((yy - at) / 1.2) ** 2) - .02 * np.exp(-((yy - at - 3) / 3) ** 2))[..., None]
        edge = np.minimum.reduce([xx, yy, W - 1 - xx, H - 1 - yy])
        a = a * .95 + np.array([.86, .78, .62]) * (.05 + .10 * np.exp(-edge / 14.))[..., None]
        return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


def smooth(points, closed=True, n=14):
    """A rounded line through the points."""
    p = [np.array(q, float) for q in points]; o = []; k = len(p)
    at = (lambda i: p[i % k]) if closed else (lambda i: p[min(max(i, 0), k - 1)])
    for i in range(k if closed else k - 1):
        a, b, c, d = at(i - 1), at(i), at(i + 1), at(i + 2)
        for t in np.linspace(0, 1, n, endpoint=False): o.append(tuple(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return o if closed else o + [tuple(p[-1])]


def whales():
    s = Sheet("#e9dcbd")
    for i, ink in enumerate(("#9fc0b4", "#5f9a96", "#2f6f76", "#1b4a58", "#12333f")): # The sea, darker with depth.
        top = 330 + i * 125 + (30 if i else 0)
        wave = [(x, top + 9 * math.sin(x / (46 + 9 * i) + i * 2)) for x in range(0, W + 10, 10)]
        s.poly(wave + [(W, H), (0, H)], ink)
    # A rowing boat, for scale.
    s.poly(smooth([(560, 312), (640, 312), (628, 334), (574, 334)]), "#8a2f22"); s.line([(600, 312), (600, 288)], 5, "#23201d"); s.disc(600, 280, 8, "#23201d"); s.line([(612, 300), (650, 340)], 3, "#23201d")
    body = smooth([(70, 690), (76, 596), (140, 546), (290, 520), (450, 540), (580, 590), (668, 640), (706, 640), (752, 590), (772, 600), (752, 650), (768, 716), (744, 722), (700, 676), (640, 690), (520, 730), (380, 756), (240, 752), (150, 744), (92, 742)])
    s.poly(body, "#16242b")
    s.poly(smooth([(108, 716), (190, 732), (290, 732), (300, 744), (190, 752), (110, 738)]), "#c9c0a6") # Jaw
    for i in range(15): s.line([(122 + i * 11, 727 + i * .8), (124 + i * 11, 736 + i * .7)], 3, "#16242b")
    s.poly(smooth([(330, 728), (390, 730), (420, 800), (396, 812), (350, 770)]), "#0e1a20") # Flipper
    s.disc(300, 684, 8, "#e9dcbd"); s.disc(302, 684, 4, "#16242b")
    for i in range(9): s.line([(420 + i * 17, 604 + i * 6), (450 + i * 17, 622 + i * 6)], 3, "#2c414a")
    s.words("WHALES", 150, 100, "deco", "#8a2f22", wide=640)
    s.words("Shown at full size, where possible", 252, 34, "serif", "#23201d")
    s.words("April 2 to June 30, 1936", 1010, 42, "serif_bold", "#e9dcbd"); s.words(MUSEUM, 1090, 26, "deco", "#e9dcbd", wide=640); s.words("Levels 6 and 7", 1136, 26, "serif", "#9fc0b4")
    return s.finish(1)


def ferns():
    s = Sheet("#10231d")
    s.disc(400, 470, 262, "#e8d9a4"); s.disc(400, 470, 246, "#f0e5bd")
    for x, y, r in ((330, 400, 46), (450, 360, 28), (480, 520, 60), (350, 560, 34), (300, 480, 20)): s.disc(x, y, r, "#e5d7a5")
    def frond(x, y, lean, tall, ink, curl=1.0):
        spine = []; a = math.radians(-90 + lean * .3); px, py = x, y; n = 46
        for i in range(n):
            spine.append((px, py, a)); px += math.cos(a) * tall / n; py += math.sin(a) * tall / n; a += math.radians(lean * curl) / n * (i / n) * 2.2
        s.line([q[:2] for q in spine], 6, ink)
        for i, (px, py, a) in enumerate(spine):
            if i < 5: continue
            t = (i - 5) / (n - 5); long = tall * .2 * (1 - t) ** .8 * min(1, .35 + t * 5)
            for side in (-1, 1):
                b = a + side * math.radians(62); ex, ey = px + math.cos(b) * long, py + math.sin(b) * long + long * .12
                nx, ny = math.cos(a) * tall * .0066, math.sin(a) * tall * .0066
                s.poly([(px - nx, py - ny), ((px + ex) / 2 - nx * 1.1, (py + ey) / 2 - ny * 1.1), (ex, ey), ((px + ex) / 2 + nx, (py + ey) / 2 + ny), (px + nx, py + ny)], ink)
    frond(150, 960, 58, 760, "#24513f"); frond(660, 960, -54, 740, "#24513f"); frond(400, 980, 14, 690, "#1b4234")
    frond(60, 985, 30, 470, "#3d7d5c"); frond(745, 985, -34, 480, "#3d7d5c"); frond(300, 990, -24, 430, "#2f6a4d"); frond(520, 990, 26, 400, "#2f6a4d")
    s.box(0, 940, W, H, "#10231d")
    s.words("FERNS BY NIGHT", 110, 80, "deco", "#f0e5bd", wide=680)
    s.words("An evening exhibition. Bring a lantern.", 192, 32, "serif", "#a9c4a2")
    s.words("April 1 to April 31, 1938", 1005, 42, "serif_bold", "#f0e5bd"); s.words(MUSEUM, 1086, 26, "deco", "#e8d9a4", wide=640); s.words("Open 7 p.m. to midnight", 1134, 26, "serif", "#a9c4a2")
    return s.finish(2)


def ice():
    s = Sheet("#dfe7e4")
    for i in range(16): # A low sun behind bands of cold air.
        s.box(0, 300 + i * 30, W, 331 + i * 30, tuple(int(a + (b - a) * i / 15) for a, b in zip((186, 208, 212), (240, 212, 178))))
    s.box(0, 0, W, 301, "#bad0d4"); s.disc(590, 560, 92, "#e2653a")
    s.poly([(0, 720), (90, 640), (170, 700), (290, 600), (400, 700), (520, 640), (640, 710), (740, 650), (800, 690), (800, 800), (0, 800)], "#8fb0b8")
    s.poly([(290, 600), (330, 636), (300, 660), (262, 640), (232, 652)], "#f4f3ea"); s.poly([(90, 640), (126, 668), (92, 682), (56, 668)], "#f4f3ea"); s.poly([(520, 640), (560, 664), (520, 682), (480, 662)], "#f4f3ea")
    s.poly(smooth([(-20, 800), (200, 772), (430, 800), (640, 770), (830, 790), (830, 1300), (-20, 1300)]), "#f1f0e6")
    k = lambda pts: [(x * 1.12 - 40, y * 1.12 - 90) for x, y in pts]
    ink = "#33241d"
    s.poly(smooth(k([(208, 560), (262, 470), (300, 446), (350, 476), (392, 460), (470, 500), (560, 560), (586, 640), (590, 760), (574, 860), (520, 862), (516, 770), (480, 752), (400, 760), (384, 866), (326, 866), (318, 760), (270, 700), (226, 640)])), ink)
    s.poly(smooth(k([(300, 740), (330, 800), (300, 868), (356, 868), (372, 780)])), ink); s.poly(smooth(k([(470, 740), (500, 790), (480, 864), (534, 864), (540, 760)])), "#291c16")
    s.poly(smooth(k([(236, 560), (206, 640), (196, 740), (176, 800), (152, 806), (150, 826), (190, 828), (222, 770), (240, 690), (268, 640)])), ink) # Trunk
    for shift, c in ((16, "#c9bb98"), (0, "#f6efd9")): s.line(smooth(k([(246 + shift, 660), (220 + shift, 760), (150 + shift, 800), (96 + shift, 750), (104 + shift, 690)]), False), 17, c)
    s.disc(*k([(262, 566)])[0], 6, "#f1f0e6"); s.poly(smooth(k([(300, 540), (336, 560), (330, 626), (300, 610)])), "#291c16")
    for i in range(26): # Long hair along the belly.
        x = 330 + i * 9.4; s.poly(k([(x - 6, 740), (x + 8, 740), (x - 3, 792 + 14 * math.sin(i * 2.1))]), ink)
    s.words("ICE", 140, 100, "sign", "#1f3a44", wide=250)
    s.words("The last twenty thousand winters", 262, 36, "sign", "#1f3a44")
    s.words("NOVEMBER 1954 TO MARCH 1955", 1024, 36, "sign", "#e2653a"); s.words(MUSEUM, 1086, 26, "sign", "#1f3a44", wide=640); s.words("Coats may be kept on.", 1132, 26, "sign_light", "#1f3a44")
    return s.finish(3)


def beetles():
    s = Sheet("#eab43c"); inks = ["#1e2a2b", "#b5361f", "#1f6b62", "#6a3a1a"]; rng = np.random.default_rng(1961)
    def beetle(x, y, k, ink, kind):
        dark = "#1e2a2b" if ink != "#1e2a2b" else "#eab43c"; q = lambda a, c: (x + a * k, y + c * k)
        for side in (-1, 1):
            for a, b, c in ((-22, -46, -52), (0, -2, 6), (22, 44, 62)): s.line([q(side * 20, a), q(side * 46, b), q(side * 58, c)], 4.5 * k, "#1e2a2b")
            if kind == 1: s.line(smooth([q(side * 8, -52), q(side * 30, -72), q(side * 24, -96), q(side * 8, -98)], False), 8 * k, "#1e2a2b") # Stag
            elif kind == 3: s.line(smooth([q(side * 6, -52), q(side * 40, -92), q(side * 84, -60), q(side * 96, -10)], False), 3 * k, "#1e2a2b") # Longhorn
            else: s.line([q(side * 6, -52), q(side * 20, -70), q(side * 32, -72)], 3.5 * k, "#1e2a2b"); s.disc(*q(side * 33, -72), 5 * k, "#1e2a2b")
        s.disc(*q(0, -46), 15 * k, "#1e2a2b", 12 * k); s.disc(*q(0, -28), 27 * k, dark if kind == 2 else "#1e2a2b", 17 * k)
        s.disc(*q(0, 18), (33 if kind != 3 else 25) * k, ink, (46 if kind != 2 else 38) * k)
        s.line([q(0, -24), q(0, 62)], 2.5 * k, "#eab43c")
        for side in (-1, 1):
            if kind == 0: [s.disc(*q(side * 15, c), 6 * k, dark) for c in (-2, 18, 38)]
            elif kind == 1: s.line(smooth([q(side * 12, -14), q(side * 17, 20), q(side * 8, 52)], False), 2.5 * k, "#eab43c")
            elif kind == 2: s.line([q(side * 4, 14), q(side * 28, 6)], 6 * k, dark); s.line([q(side * 4, 34), q(side * 26, 28)], 6 * k, dark)
            else: [s.disc(*q(side * 11, c), 4 * k, "#eab43c") for c in (-8, 10, 28, 46)]
    for r in range(4):
        for c in range(4): beetle(136 + c * 176, 372 + r * 176, .86, inks[(r * 3 + c * 5 + r * c) % 4], (r + c * 3 + r // 2) % 4)
    s.words("BEETLES", 126, 100, "bold", "#1e2a2b", wide=520)
    s.words("There are more than you think.", 232, 36, "sign", "#b5361f")
    s.words("MAY 6 TO SEPTEMBER 30, 1961", 1040, 38, "sign", "#1e2a2b"); s.words(MUSEUM, 1096, 26, "sign", "#1e2a2b", wide=640); s.words("Levels 6 and 7", 1138, 26, "sign_light", "#1e2a2b")
    return s.finish(4)


def comet():
    s = Sheet("#171432"); rng = np.random.default_rng(1986)
    for i in range(20): s.box(0, 480 + i * 24, W, 505 + i * 24, tuple(int(a + (b - a) * (i / 19) ** 1.4) for a, b in zip((23, 20, 50), (206, 84, 92))))
    s.box(0, 960, W, H, "#171432")
    for _ in range(150): s.disc(rng.uniform(0, W), rng.uniform(0, 760), rng.uniform(.8, 2.6), "#cfd0ee")
    hx, hy = 236, 640 # The head, with bands of tail behind it.
    for i, ink in enumerate(("#3b3a8a", "#4f67b8", "#5fa3cf", "#a6d9df", "#f6efd2")):
        w = 74 - i * 14; far = 980 - i * 150; a = math.radians(-34); ex, ey = hx + math.cos(a) * far, hy + math.sin(a) * far; nx, ny = -math.sin(a), math.cos(a)
        s.poly([(hx + nx * w, hy + ny * w), (hx - nx * w, hy - ny * w), (ex - nx * w * 1.9, ey - ny * w * 1.9), (ex + nx * w * 1.2, ey + ny * w * 1.2)], ink); s.disc(hx, hy, w, ink)
    x = 0
    while x < W: # The city, from the river.
        w = rng.integers(34, 74); t = rng.integers(70, 210); s.box(x, 960 - t, x + w, 961, "#171432")
        if rng.random() < .3: s.box(x + w / 2 - 2, 930 - t, x + w / 2 + 2, 961 - t, "#171432")
        for wx in range(int(x) + 7, int(x + w) - 8, 11):
            for wy in range(960 - t + 10, 950, 15):
                if rng.random() < .28: s.box(wx, wy, wx + 5, wy + 7, "#f2c76a")
        x += w
    s.words("HALLEY'S COMET", 120, 80, "bold", "#f6efd2", wide=680)
    s.words("Once every 76 years. This is the year.", 206, 34, "sign_light", "#a6d9df")
    s.words("NOVEMBER 1985 TO APRIL 1986", 1032, 36, "sign", "#f2c76a"); s.words(MUSEUM, 1090, 26, "sign", "#f6efd2", wide=640); s.words("Telescopes on the balcony, weather permitting", 1134, 25, "sign_light", "#a6d9df")
    return s.finish(5)


ALL = {"whales": whales, "ferns": ferns, "ice": ice, "beetles": beetles, "comet": comet}
if __name__ == "__main__":
    FONTS = Path(sys.argv[1]) / "art/fonts"; ALL[sys.argv[2]]().save(sys.argv[3])
