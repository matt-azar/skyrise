#!/usr/bin/env python3
"""Makes the cathedral's windows in art/pictures/cathedral_glass, one picture for each opening in the stone.

  python3 tools/cathedral/glass_windows.py              Makes all of them (about 6 minutes on 4 cores)
  python3 tools/cathedral/glass_windows.py aisle_4 rose Makes these

The people are real stained glass from old churches (glass_sources.json, fetched by glass_photos.py). The frames,
canopies and signs round them are drawn here. The holes in the tracery come from the same sizes as the stone, so the
pictures stand behind them exactly. Afterwards run `glass_workshop.py light`.
"""
import sys
from concurrent.futures import ProcessPoolExecutor

HERE = __import__("pathlib").Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "floors")]
from glass_figures import *
from glass_photos import glass_of
from glass_signs import *

OUT = ROOT / "art/pictures/cathedral_glass"
PPM = {"aisle": 540, "tri": 480, "high": 250, "east": 270, "north": 250, "rose": 300}
QUALITY = {"aisle": 70, "tri": 70, "high": 78, "east": 74, "north": 76, "rose": 80}
EDGES = {"red": (("ruby", "gold", "blue", "gold"), ("blue", "gold", "ruby", "gold")), "green": (("green", "gold", "ruby", "gold"), ("ruby", "gold", "green", "gold")), "pale": (("blue", "milk", "ruby", "milk"), ("ruby", "milk", "blue", "milk"))}


def widened(q, by=0.012):
    return q.buffer(by, join_style=2)


def set_glass(g, x0, y0, x1, y1, source, part, shape=None, **k):
    """Old glass in a box, or in a shape inside it."""
    size = (max(8, round((x1 - x0) * g.k)), max(8, round((y1 - y0) * g.k)))
    g.photo(shape if shape is not None else rect(x0, y0, x1, y1), glass_of(source, part, size, **k), x0, y0, x1, y1)


# --- The aisles and chapels: two lights with one scene behind both, or one in each, under canopies

def round_foil(g, q, x, y, emblem, colors=("blue", "ruby"), rim=0.03):
    """A foil over the lights: a colored rim, a painted ground, a medallion and what is in it."""
    r = min(x - q.bounds[0], y - q.bounds[1])
    g.shape(widened(q), "gold", 0.1)
    g.brush(q.difference(q.buffer(-rim * 0.35)), 0.5)
    g.shape(q.buffer(-rim), colors[1], 0.09, diaper=rinceau(0.06))
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        leaves(g, At(x + r * 0.62 * math.cos(a), y + r * 0.62 * math.sin(a), r * 0.36, turn=45 + 90 * i), 5, "leaf")
    g.shape(ring(x, y, r * 0.6, r * 0.06), "milk", fine=True)
    n = 26
    for i in range(n):
        g.brush(ellipse(x + r * 0.57 * math.cos(2 * math.pi * i / n), y + r * 0.57 * math.sin(2 * math.pi * i / n), r * 0.012), 0.8)
    disc = g.shape(ellipse(x, y, r * 0.54), colors[0], 0.08, diaper=stars(0.05))
    if emblem:
        whole, g.clip = g.clip, disc.buffer(0.004)
        emblem(g, At(x, y, r))
        g.clip = whole



def paired(seed, lights, text, backs=("blue", "ruby"), sign="cross", edge="red", mark=small_cross, top=1.6, low=0.27, pillared=False):
    """`lights` is what stands in each light, (source, part)."""
    w, h = size_of("aisle")
    g = Glass(w, h, PPM["aisle"], seed=seed)
    holes, foils = openings("aisle")
    for i, light in enumerate(holes):
        g.clip = widened(light)
        field = border(g, light, 0.042, EDGES[edge][i], sign=mark)
        g.clip = field
        x = light.centroid.x
        x0, _, x1, _ = field.bounds
        g.shape(field, backs[i], 0.1, diaper=rinceau(0.075))
        part = 0.075 * (x1 - x0) if pillared else 0
        set_glass(g, x0 + part, low, x1 - part, top + 0.015, *lights[i])
        if pillared:
            pillars(g, x, low, top, x1 - x0, 0.4625, 0.075)
        canopy(g, x, top, x1 - x0, 0.54, backs[i], backs[1 - i])
        scroll(g, x, 0.165, x1 - x0 + 0.02, 0.105, text[i])
    q = foils[0]
    g.clip = widened(q)
    round_foil(g, q, q.centroid.x, q.centroid.y, SIGNS[sign], backs)
    return g


AISLES = __import__("json").loads((HERE / "glass_program.json").read_text())


def aisle(name):
    k = dict(AISLES[name])
    k.pop("what", None)
    k["lights"] = [tuple(q) for q in k["lights"]]
    k["mark"] = {m.__name__[6:]: m for m in MARKS}[k.get("mark", "cross")]
    return paired(sum(map(ord, name)) * 7, **k)


# --- The galleries: quarries of thin white glass, each with something small painted on it, and roundels in color

def quarries(g, field, size=0.125, seed=1, plain=False, tint=("white", "milk", "ice", "white")):
    dice = np.random.default_rng(seed)
    x0, y0, x1, y1 = field.bounds
    a, b = size / 2, size * 0.66
    motifs = (small_cross, small_fleur, small_star, small_grapes, small_fleur, small_wheat, small_cross, small_dove, small_quatrefoil)
    for j in range(int((y1 - y0) / b) + 3):
        for i in range(int((x1 - x0) / size) + 3):
            x, y = x0 + (i - 0.5 + (j % 2) * 0.5) * size, y0 + (j - 0.5) * b
            q = Polygon([(x, y - b), (x + a, y), (x, y + b), (x - a, y)])
            if not q.intersects(field):
                continue
            p = g.shape(q, tint[dice.integers(len(tint))])
            if plain:
                continue
            # The bands along the upper edges make a lattice when the quarries stand together.
            band = q.difference(q.buffer(-0.009)).difference(rect(x - 1, y - 1, x + 1, y - 0.004))
            g.brush(band, 0.0, p, stain=1)
            g.line([(x - a + 0.012, y), (x, y + b - 0.016), (x + a - 0.012, y)], 0.0022, 0.8, p, False, False)
            m = At(x, y - 0.004, size * 0.42, bool(dice.random() > 0.5))
            motifs[(i * 3 + j * 5 + seed) % len(motifs)](g, m, p)
            g.brush(m(ellipse(0.05, 0.02, 0.2)), 0.0, p, 0.004, stain=0.9)


ROUNDELS = ("ihs", "lamb", "keys", "dove", "chi_rho", "chalice", "lily", "pelican", "anchor", "bush", "thorns", "alpha_omega")


def gallery(name, plain=False):
    n = 11 if name == "east_gallery" else int(name.split("_")[1]) if name[-1].isdigit() else 0
    w, h = size_of("tri")
    g = Glass(w, h, PPM["tri"], lead=0.0065, seed=n + 50)
    lights, foils = openings("tri")
    color = (("ruby", "gold"), ("blue", "gold"), ("green", "gold"))[n % 3]
    for i, light in enumerate(lights):
        g.clip = widened(light, 0.008)
        if plain:
            quarries(g, g.clip, 0.14, n + i, True, ("ice", "white", "pale", "ice"))
            continue
        field = border(g, light, 0.03, (*color, "milk"), 0.05, sign=(small_cross, small_fleur, small_quatrefoil)[(n + i) % 3], pearl=0.0)
        g.clip = field
        quarries(g, field, 0.125, n * 2 + i)
        x = light.centroid.x
        for j, y in enumerate((0.5, 1.12)):
            roundel(g, x, y, 0.185, ROUNDELS[(n * 5 + i * 2 + j) % len(ROUNDELS)], ("deep", "ruby", "green", "plum")[(n + i + j) % 4])
    q = foils[0]
    g.clip = widened(q, 0.008)
    if plain:
        quarries(g, g.clip, 0.14, 3, True, ("ice", "white", "pale", "ice"))
    else:
        round_foil(g, q, q.centroid.x, q.centroid.y, cross, (("blue", "ruby"), ("ruby", "blue"), ("deep", "green"))[n % 3], 0.02)
    return g


def roundel(g, x, y, r, what, color):
    g.shape(ellipse(x, y, r), "gold", cuts=[((x - 1, y - 0.6), (x + 1, y + 0.6)), ((x - 1, y + 0.6), (x + 1, y - 0.6))])
    for i in range(24):
        a = 2 * math.pi * i / 24
        g.brush(ellipse(x + r * 0.9 * math.cos(a), y + r * 0.9 * math.sin(a), 0.006), 0.8)
    disc = g.shape(ellipse(x, y, r * 0.8), color, 0.08, diaper=rinceau(0.045))
    old, g.clip = g.clip, disc.buffer(0.002)
    SIGNS[what](g, At(x, y, r * 1.45))
    g.clip = old



# --- The high windows: an apostle in the middle light, and his signs on each side

HIGH = (("peter", "SAINT PETER", "keys"), ("andrew", "SAINT ANDREW", "saltire"), ("james", "SAINT JAMES", "shell"), ("john", "SAINT JOHN", "chalice"), ("philip", "SAINT PHILIP", "loaves"),
    ("thomas", "SAINT THOMAS", "spear"), ("matthew", "SAINT MATTHEW", "purse"), ("simon", "SAINT SIMON", "saw"), ("jude", "SAINT JUDE", "anchor"), ("paul", "SAINT PAUL", "sword_book"))


def medallion(g, x, y, r, what, color, back=None):
    """A sign in a round of its own, with a pearled rim."""
    g.shape(ellipse(x, y, r), "gold", 0.14)
    for i in range(20):
        a = 2 * math.pi * i / 20
        g.brush(ellipse(x + r * 0.9 * math.cos(a), y + r * 0.9 * math.sin(a), r * 0.035), 0.8)
    disc = g.shape(ellipse(x, y, r * 0.81), color, 0.12, diaper=back or rinceau(0.07))
    old, g.clip = g.clip, disc.buffer(0.004)
    SIGNS[what](g, At(x, y, r * 1.45))
    g.clip = old


def high(name):
    n = int(name.split("_")[1]) - 1
    who, words, sign = HIGH[n]
    w, h = size_of("high")
    g = Glass(w, h, PPM["high"], lead=0.014, seed=n + 90)
    lights, foils = openings("high")
    back, other = (("ruby", "deep"), ("blue", "wine"))[n % 2]
    for i, light in enumerate(lights):
        g.clip = widened(light)
        field = border(g, light, 0.05, (other, "gold", back, "gold"), 0.11, pearl=0.016)
        g.clip = field
        x = light.centroid.x
        x0, y0, x1, y1 = field.bounds
        g.shape(field, back if i == 1 else other, 0.15, diaper=lozenge(0.1))
        if i == 1:
            half = (x1 - x0) / 2 - 0.055
            set_glass(g, x - half, 0.29, x + half, 1.75, who, "figure")
            pillars(g, x, 0.29, 1.735, x1 - x0, 0.462, 0.075)
            canopy(g, x, 1.735, x1 - x0, y1 - 1.735, back, simple=True)
            scroll(g, x, 0.14, x1 - x0 + 0.02, 0.14, words)
        else:
            medallion(g, x, 0.97, 0.29, sign, back)
            medallion(g, x, 0.42, 0.2, ("alpha_omega", "chi_rho", "ihs")[n % 3] if i == 0 else ("lily", "cross", "crown")[n % 3], back)
            canopy(g, x, 1.32, x1 - x0, y1 - 1.32, other, simple=True)
    for i, q in enumerate(foils):
        g.clip = widened(q)
        round_foil(g, q, q.centroid.x, q.centroid.y, cross, (back, other), 0.03)
    return g


# --- The east window: Christ in glory over the cross, with four apostles below and the four Evangelists above

def east(name):
    w, h = size_of("east")
    g = Glass(w, h, PPM["east"], lead=0.0125, seed=77)
    lights, foils = openings("east")
    low = (("toury_peter", "figure", "PETER"), ("three_apostles", "thomas", "THOMAS"), ("riville_cross", "all", "INRI"), ("three_apostles", "james", "JAMES"), ("dammarie_paul", "figure", "PAUL"))
    upper = (("evangelist_matthew", "figure", "MATTHEW"), ("evangelist_mark", "figure", "MARK"), ("selma_christ", "figure", "CHRIST"), ("evangelist_luke", "figure", "LUKE"), ("evangelist_john", "figure", "JOHN"))
    for i, light in enumerate(lights):
        g.clip = widened(light)
        k = min(i, 4 - i)
        field = border(g, light, 0.05, (("ruby", "gold", "blue", "gold"), ("blue", "gold", "green", "gold"), ("ruby", "milk", "blue", "milk"))[k], 0.095, sign=(small_cross, small_fleur, small_grapes)[k], pearl=0.016)
        g.clip = field
        x = light.centroid.x
        x0, y0, x1, y1 = field.bounds
        backs = (("ruby", "deep"), ("blue", "ruby"), ("deep", "ruby"))[k]
        g.shape(field, backs[0], 0.12, diaper=rinceau(0.1))
        tall = 1.46 if k == 2 else 1.68
        base = 0.33
        scroll(g, x, y0 + 0.02, x1 - x0 + 0.02, 0.14, low[i][2])
        set_glass(g, x0, base, x1, base + tall, *low[i][:2])
        spring = base + tall - 0.015
        canopy(g, x, spring, x1 - x0, 2.62 - spring, backs[1])
        scroll(g, x, 2.6, x1 - x0 + 0.02, 0.14, upper[i][2])
        tall = 1.9 if k == 2 else 2.02
        set_glass(g, x0, 2.74, x1, 2.74 + tall, *upper[i][:2])
        spring = 2.74 + tall - 0.015
        canopy(g, x, spring, x1 - x0, y1 - spring, backs[1], backs[0])
    q = foils[0]
    c = q.centroid
    r = min(c.x - q.bounds[0], c.y - q.bounds[1])
    g.clip = widened(q)
    g.shape(g.clip, "blue", 0.16, diaper=stars(0.13))
    for i in range(36): # Rays from behind him, to the edge of the stone.
        g.shape(wedge(c.x, c.y, 0.4, 1.3, 10 * i - 2.6, 10 * i + 2.6, 3).intersection(q), "gold" if i % 2 else "straw", 0.2, fine=True)
    egg = ellipse(c.x, c.y, r * 0.62, r * 0.93, steps=32)
    g.shape(egg.buffer(0.05), "ruby", 0.13)
    g.shape(egg.buffer(0.05).difference(egg.buffer(0.012)).intersection(g.clip), "ruby", 0.13)
    for i in range(44):
        p = egg.buffer(0.031).exterior.interpolate(i / 44, normalized=True)
        g.brush(ellipse(p.x, p.y, 0.008), 0.0, None, stain=1)
    x0, y0, x1, y1 = egg.bounds
    set_glass(g, x0, y0, x1, y1, "columbarium_christ", "all", egg, light=0.4)
    for i in range(6):
        a = math.radians(30 + 60 * i)
        if abs(math.sin(a)) < 0.9:
            medallion(g, c.x + r * 0.84 * math.cos(a), c.y + r * 0.8 * math.sin(a), 0.17, ("lily", "", "chalice", "alpha_omega", "", "chi_rho")[i] or "cross", "ruby")
    g.shape(q.difference(q.buffer(-0.035)), "gold", 0.14)
    for i, q in enumerate(foils[1:]):
        g.clip = widened(q)
        round_foil(g, q, q.centroid.x, q.centroid.y, (alpha, omega, dove)[i], (("ruby", "blue"), ("ruby", "blue"), ("blue", "ruby"))[i], 0.03)
    return g


def letter(text, font):
    def f(g, m):
        for q in getattr(letters(text, 0.62, font), "geoms", [letters(text, 0.62, font)]):
            g.shape(m(q), "gold")
    return f


alpha, omega = letter("A", "serif_bold"), letter("\u03a9", "garamond")


# --- The north window: Pentecost, one picture across four lights, with the dove above

def north(name):
    w, h = size_of("north")
    g = Glass(w, h, PPM["north"], lead=0.0125, seed=31)
    lights, foils = openings("north")
    for i, light in enumerate(lights):
        g.clip = widened(light)
        field = border(g, light, 0.05, ("ruby", "gold", "blue", "gold"), 0.1, sign=small_dove, pearl=0.016)
        g.clip = field
        x0, y0, x1, y1 = field.bounds
        x = light.centroid.x
        g.shape(field, ("blue", "ruby")[i % 2], 0.12, diaper=rinceau(0.1))
        set_glass(g, x0, y0 + 0.15, x1, 3.0, "bressuire_pentecost", str(i + 1))
        canopy(g, x, 2.96, x1 - x0, y1 - 2.96, ("blue", "ruby")[i % 2], ("ruby", "blue")[i % 2])
        scroll(g, x, y0 + 0.02, x1 - x0 + 0.02, 0.14, ("THE HOLY", "SPIRIT COMES", "AT PENTECOST", "ACTS 2:4")[i])
    q = foils[0]
    c = q.centroid
    g.clip = widened(q)
    r = min(c.x - q.bounds[0], c.y - q.bounds[1])
    g.shape(g.clip, "ruby", 0.15, diaper=rinceau(0.1))
    for i in range(24):
        a = 15 * i
        g.shape(wedge(c.x, c.y, 0.3, r if i % 2 else r * 0.78, a - 5, a + 5, 3), "gold" if i % 2 else "straw", fine=True)
    g.shape(ellipse(c.x, c.y, r * 0.62), "gold", 0.14)
    disc = g.shape(ellipse(c.x, c.y, r * 0.57), "deep", 0.14, diaper=stars(0.1))
    dove(g, At(c.x, c.y, r * 1.05))
    for i in range(6): # A tongue of fire in each lobe
        a = math.radians(60 * i)
        x, y = c.x + r * 0.82 * math.cos(a), c.y + r * 0.82 * math.sin(a)
        for s, color in ((1.0, "ruby"), (0.62, "gold")):
            g.shape(blob([(x, y + 0.17 * s, 1), (x + 0.07 * s, y + 0.02 * s), (x + 0.045 * s, y - 0.09 * s), (x, y - 0.11 * s), (x - 0.045 * s, y - 0.09 * s), (x - 0.07 * s, y + 0.02 * s)]), color, fine=True)
    g.shape(q.difference(q.buffer(-0.035)), "gold", 0.14)
    for i, q in enumerate(foils[1:]):
        g.clip = widened(q)
        round_foil(g, q, q.centroid.x, q.centroid.y, (SIGNS["keys"], SIGNS["chalice"], cross)[i], ("deep", "ruby"), 0.03)
    return g


# --- The rose: the Lamb of God, the apostles round him, and angels in the outer ring

PETALS = ("andrew", "thomas", "james_less", "peter", "paul", "john", "james", "philip", "simon", "jude", "mark", "matthew")
ANGELS = ("angel_trumpet", "angel_lily", "angel_censer")


def rose(name):
    w, h = size_of("rose")
    g = Glass(w, h, PPM["rose"], lead=0.012, seed=12)
    petals, foils = openings("rose")
    x = y = w / 2
    for i, petal in enumerate(petals):
        g.clip = widened(petal, 0.02)
        a = 30 * i
        field = border(g, petal, 0.032, ("ruby", "gold", "blue", "gold"), 0.07, pearl=0.0)
        g.clip = field
        back = ("blue", "ruby")[i % 2]
        g.shape(field, back, 0.1, diaper=rinceau(0.08))
        far = 1.395
        cx, cy = x + far * math.cos(math.radians(a)), y + far * math.sin(math.radians(a))
        for k, r in enumerate((0.72, 0.86, 1.0)):
            q = At(x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a)), 0.12 + 0.03 * k, turn=a - 90)
            g.shape(q(star(0, 0, 0.36, 4, 0.5)), "gold", fine=True)
        g.shape(ellipse(cx, cy, 0.245), "gold", 0.1)
        for k in range(24):
            b = math.pi * k / 12
            g.brush(ellipse(cx + 0.232 * math.cos(b), cy + 0.232 * math.sin(b), 0.007), 0.8)
        disc = ellipse(cx, cy, 0.216, steps=24)
        set_glass(g, cx - 0.216, cy - 0.216, cx + 0.216, cy + 0.216, PETALS[i], "head", disc, light=0.3)
    q = foils[0]
    g.clip = widened(q, 0.02)
    g.shape(g.clip, "gold", 0.1)
    g.shape(q.buffer(-0.022), "ruby", 0.1, diaper=rinceau(0.07))
    disc = g.shape(ellipse(x, y, 0.36), "deep", 0.12, diaper=stars(0.06))
    for i in range(24):
        g.shape(wedge(x, y, 0.33, 0.4 if i % 2 else 0.43, 15 * i - 4, 15 * i + 4, 3), "gold" if i % 2 else "straw", fine=True)
    lamb(g, At(x, y - 0.01, 0.62))
    for i, q in enumerate(foils[1:]):
        c = q.centroid
        g.clip = widened(q, 0.02)
        r = min(c.x - q.bounds[0], c.y - q.bounds[1])
        g.shape(g.clip, "gold", 0.1)
        g.shape(q.buffer(-0.02), ("ruby", "blue")[i % 2], 0.1, diaper=lozenge(0.05))
        g.shape(ellipse(c.x, c.y, r * 0.8), "gold", 0.1)
        d = r * 0.72
        set_glass(g, c.x - d, c.y - d, c.x + d, c.y + d, ANGELS[i % 3], "head", ellipse(c.x, c.y, d, steps=24), flip=c.x > x, light=0.3)
    return g


def paint(name):
    make = gallery if "gallery" in name else aisle if name in AISLES else {"high": high, "east": east, "north": north, "rose": rose}[name.split("_")[0]]
    kind = "tri" if make is gallery else "aisle" if make is aisle else name.split("_")[0]
    g = gallery(name, True) if name == "gallery_6" else make(name)
    picture = g.finish()
    path = OUT / f"{name}.jpg"
    picture.save(path, quality=QUALITY[kind], optimize=True, subsampling=2)
    return f"{name}: {picture.width} x {picture.height}, {path.stat().st_size // 1024} KB, {len(g.pieces)} pieces"


NAMES = [*AISLES, *[f"gallery_{i}" for i in range(1, 11)], "east_gallery", *[f"high_{i}" for i in range(1, 11)], "east", "north", "rose"]

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    wanted = sys.argv[1:] or NAMES
    with ProcessPoolExecutor(3) as pool:
        for line in pool.map(paint, wanted):
            print(line, flush=True)
