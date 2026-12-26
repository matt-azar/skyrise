#!/usr/bin/env python3
"""The sky of the Fixed Stars, level 94, all in ecliptic coordinates.

  tools/finale/p94_sky.py FOLDER

FOLDER keeps what it downloads:
  - Albrecht Dürer's two maps of the sky, 1515, from the National Gallery of Art (CC0). They are
    stereographic, seen from outside like a globe, and their stars still lie within a degree or two of
    the real ones, once turned for the 485 years that the equinox has moved since.
  - The Yale Bright Star Catalogue, 5th edition (public domain).

It writes art/textures/finale_stars/:
  figures.png     the whole sphere, 0 to 360 degrees across and north at the top. Red is the line of
                  the figures, green their glow, blue the ecliptic and the edges of the signs
  names.png       which figure a place belongs to, as a number (data/finale/p94_sky.json has them)
  milky_way.png   the Milky Way, painted here along the real one
  signs.png       the twelve signs of the zodiac, 4 by 3, as distances to their lines, for the ring
and data/finale/p94_stars.bin: for each star x, y, z, magnitude, and red, green, blue and a random number,
as half floats, brightest first.
"""
import gzip
import json
import math
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/finale_stars"
MAPS = {"north": "https://api.nga.gov/iiif/c16d9a94-8017-4408-8590-818d0ef799a9/full/max/0/default.jpg",
        "south": "https://api.nga.gov/iiif/e1b1d93f-57e5-4820-81d7-3f3ca9ca37b8/full/max/0/default.jpg"}
STARS = "http://tdc-www.harvard.edu/catalogs/bsc5.dat.gz"
W, H = 6144, 3072
TILT = math.radians(23.4393)
# Places below are in pictures 1400 high: center, radius of the ecliptic, and where longitude 0 lies.
NORTH = {"center": (607.0, 776.0), "radius": 525.0, "zero": 45.5, "way": 1, "lines": 22.5, "band": (510, 541)}
SOUTH = {"center": (676.0, 739.0), "radius": 535.0, "zero": 143.0, "way": -1, "lines": 16.5, "band": (508, 566)}

# Lettering and the pictures in the corners, which are left out.
OUT_NORTH = [
    [(0, 0), (310, 0), (305, 230), (262, 285), (222, 330), (215, 385), (100, 412), (60, 440), (60, 500), (0, 560)],
    [(885, 0), (1400, 0), (1400, 490), (1215, 470), (1165, 420), (1150, 385), (1110, 380), (1075, 380), (900, 300)],
    [(0, 1040), (115, 1055), (150, 1160), (240, 1200), (262, 1240), (300, 1290), (350, 1340), (700, 1340), (700, 1400), (0, 1400)],
    [(1058, 1400), (1054, 1255), (1060, 1205), (1180, 1180), (1226, 1110), (1222, 1074), (1400, 1060), (1400, 1400)],
    [(0, 0), (1400, 0), (1400, 106), (0, 106)], [(0, 0), (22, 0), (22, 1400), (0, 1400)], [(1290, 0), (1400, 0), (1400, 1400), (1290, 1400)], [(0, 1382), (1400, 1382), (1400, 1400), (0, 1400)],
    [(352, 158), (425, 128), (432, 148), (360, 178)], [(688, 188), (742, 196), (738, 214), (688, 206)], [(538, 362), (552, 352), (606, 432), (592, 444)],
    [(606, 424), (672, 390), (684, 404), (614, 438)], [(806, 388), (862, 350), (874, 362), (822, 404)], [(508, 522), (518, 510), (562, 554), (550, 568)],
    [(386, 586), (474, 540), (484, 556), (396, 602)], [(712, 590), (758, 534), (772, 546), (726, 606)], [(562, 612), (638, 606), (640, 630), (566, 636)],
    [(250, 566), (290, 560), (304, 640), (262, 650)], [(239, 608), (262, 598), (268, 642), (243, 644)], [(214, 678), (236, 676), (242, 740), (216, 742)], [(212, 786), (234, 786), (236, 830), (214, 830)],
    [(376, 642), (392, 630), (464, 682), (452, 698)], [(478, 778), (526, 704), (540, 714), (498, 788)], [(676, 678), (692, 676), (702, 732), (684, 736)],
    [(804, 756), (816, 714), (838, 720), (824, 762)], [(826, 778), (832, 728), (846, 730), (842, 780)], [(684, 816), (716, 798), (724, 814), (694, 832)],
    [(544, 884), (580, 852), (592, 866), (556, 896)], [(738, 878), (756, 878), (774, 944), (752, 950)], [(778, 968), (800, 886), (814, 892), (796, 976)],
    [(878, 618), (940, 612), (944, 640), (880, 644)], [(956, 760), (990, 734), (1002, 746), (972, 774)], [(866, 796), (944, 800), (942, 820), (866, 818)],
    [(836, 896), (896, 898), (894, 918), (836, 916)], [(1008, 792), (1030, 710), (1048, 714), (1028, 800)], [(1074, 806), (1108, 720), (1124, 726), (1094, 818)],
    [(1000, 1016), (1000, 916), (1020, 916), (1022, 1016)], [(914, 1246), (928, 1234), (978, 1280), (964, 1294)], [(610, 1198), (650, 1168), (666, 1186), (628, 1218)],
    [(324, 1010), (338, 1000), (376, 1040), (362, 1054)], [(468, 1012), (490, 962), (508, 970), (486, 1022)], [(640, 980), (656, 976), (668, 1036), (648, 1042)], [(596, 1046), (612, 1040), (618, 1094), (602, 1098)],
]
OUT_SOUTH = [
    [(390, 324), (440, 290), (452, 308), (402, 342)], [(662, 392), (748, 380), (752, 402), (666, 412)], [(882, 338), (894, 326), (934, 362), (922, 376)],
    [(1062, 476), (1080, 466), (1130, 556), (1112, 568)], [(856, 552), (922, 482), (938, 496), (874, 568)], [(750, 566), (762, 552), (804, 588), (792, 604)],
    [(1144, 712), (1174, 710), (1176, 774), (1150, 776)], [(896, 884), (944, 804), (964, 814), (916, 898)], [(1012, 1014), (1054, 980), (1066, 996), (1028, 1032)],
    [(970, 1124), (1012, 1080), (1028, 1094), (986, 1138)], [(696, 1148), (782, 1130), (788, 1156), (702, 1170)], [(590, 1190), (638, 1198), (636, 1220), (588, 1216)],
    [(530, 918), (546, 906), (570, 932), (556, 944)], [(242, 886), (260, 874), (346, 1010), (330, 1024)], [(388, 682), (410, 680), (418, 782), (394, 782)],
]
# Every figure, with a few places on it. What lies nearest to them is its line.
NORTH_FIGURES = {
    "Taurus": [(380, 260), (340, 170), (430, 160), (330, 300), (450, 230), (500, 180), (560, 175), (270, 330), (400, 320), (600, 180)], "Aries": [(690, 320), (600, 280), (620, 215), (720, 240), (550, 240), (540, 290), (740, 330)],
    "Pisces": [(780, 200), (840, 270), (720, 400), (940, 430), (980, 500), (900, 380), (750, 300), (870, 340)], "Aquarius": [(1040, 640), (1100, 600), (1190, 580), (1130, 400), (1230, 520), (1070, 760), (1000, 690), (1060, 520)],
    "Capricornus": [(1140, 720), (1190, 800), (1100, 850), (1020, 880), (1140, 900), (1180, 690)], "Sagittarius": [(1090, 1060), (1190, 940), (1260, 1010), (1200, 880), (1150, 1110), (1000, 1080), (1050, 930), (1100, 1150)],
    "Scorpio": [(840, 1280), (770, 1240), (940, 1310), (1030, 1280), (780, 1350), (920, 1220), (880, 1340)], "Libra": [(640, 1230), (710, 1245), (640, 1290), (600, 1250)], "Virgo": [(280, 1110), (400, 1200), (500, 1230), (600, 1160), (360, 1080), (550, 1240), (500, 1290), (350, 1240)],
    "Leo": [(170, 860), (200, 960), (60, 850), (80, 930), (150, 1000), (220, 1020), (180, 1100), (150, 780), (260, 1000)], "Cancer": [(90, 680), (50, 600), (180, 700), (40, 760), (170, 650), (120, 730)], "Gemini": [(140, 520), (190, 600), (110, 450), (200, 430), (260, 555), (190, 640), (170, 580)],
    "Ursa Major": [(390, 780), (400, 690), (310, 730), (300, 810), (320, 890), (470, 870)], "Ursa Minor": [(530, 700), (520, 790), (550, 760), (500, 830), (545, 845)], "Auriga": [(340, 480), (290, 420), (385, 550), (370, 390), (430, 510), (420, 480)],
    "Perseus": [(500, 460), (540, 420), (470, 370), (450, 480), (520, 370), (540, 520), (490, 340)], "Andromeda": [(720, 480), (620, 480), (670, 430), (760, 500), (700, 570), (790, 420), (600, 500)], "Triangulum": [(635, 395), (610, 385), (660, 380)],
    "Pegasus": [(900, 560), (850, 500), (780, 640), (840, 650), (950, 660), (880, 480), (820, 560), (980, 610)], "Cassiopeia": [(610, 580), (550, 580), (670, 590), (640, 540)], "Cepheus": [(620, 680), (570, 660), (680, 660), (650, 720)], "Equuleus": [(930, 690), (900, 690), (960, 720)],
    "Delphinus": [(910, 760), (890, 740), (900, 780)], "Sagitta": [(855, 760), (852, 830)], "Aquila": [(900, 850), (860, 880), (930, 840)], "Cygnus": [(740, 750), (700, 770), (790, 740), (780, 800), (710, 700)], "Lyra": [(780, 840), (740, 830), (800, 850)],
    "Draco": [(600, 760), (640, 800), (570, 780), (600, 830), (660, 830), (570, 720), (600, 700)], "Hercules": [(660, 920), (640, 880), (720, 880), (690, 1030), (730, 990), (620, 960), (600, 890)], "Boötes": [(530, 1000), (510, 890), (480, 1080), (550, 1080), (570, 1000), (540, 940)], "Corona Borealis": [(607, 980)],
    "Ophiuchus": [(790, 1060), (780, 990), (740, 1100), (870, 1150), (790, 1180), (830, 1130), (900, 1180)], "Serpens": [(650, 1080), (690, 1150), (880, 1090), (890, 990), (900, 930), (870, 1100), (620, 1020)],
}
SOUTH_FIGURES = {
    "Cetus": [(480, 420), (550, 300), (350, 520), (600, 300), (440, 340), (400, 540), (320, 470)], "Eridanus": [(660, 440), (640, 510), (700, 560), (620, 590), (740, 410), (600, 420)], "Orion": [(840, 430), (850, 330), (960, 370), (920, 410), (800, 390), (800, 480), (840, 500), (780, 400)],
    "Lepus": [(800, 530), (760, 545), (830, 560)], "Canis Major": [(850, 610), (890, 580), (820, 640), (870, 650)], "Canis Minor": [(1040, 560), (1020, 490), (1000, 580), (1110, 600)], "Argo": [(830, 740), (750, 680), (900, 740), (970, 750), (800, 830), (860, 850), (900, 690), (830, 800)],
    "Hydra": [(1080, 670), (1110, 740), (1010, 780), (1000, 870), (880, 930), (890, 1030), (820, 1110), (1050, 740)], "Crater": [(1000, 960), (980, 910), (1040, 970)], "Corvus": [(940, 1050), (970, 1080), (920, 1010)], "Centaurus": [(750, 960), (700, 900), (640, 960), (770, 1080), (720, 1100), (780, 1030), (770, 880), (700, 990)],
    "Lupus": [(640, 1050), (610, 1140), (660, 1130), (640, 1020), (680, 1170)], "Ara": [(510, 1020), (560, 980)], "Corona Australis": [(400, 990), (450, 990)], "Piscis Austrinus": [(300, 730), (320, 700), (300, 800), (340, 750)],
}
# The signs on the ring: the middle of each, how wide a square around it, and which way is up in the map, in degrees.
SIGNS = [("Aries", (640, 265), 270, -92), ("Taurus", (400, 250), 330, -75), ("Gemini", (172, 520), 270, -48), ("Cancer", (112, 685), 250, -70), ("Leo", (150, 960), 420, 8), ("Virgo", (420, 1175), 470, 160),
         ("Libra", (660, 1245), 220, 125), ("Scorpio", (905, 1270), 330, 95), ("Sagittarius", (1140, 1020), 350, 155), ("Capricornus", (1120, 790), 300, 175), ("Aquarius", (1130, 610), 400, 190), ("Pisces", (850, 370), 420, -100)]


def get(url, folder, name):
    path = folder / name
    if not path.exists():
        ask = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (compatible; asset-fetch/1.0)"})
        path.write_bytes(urllib.request.urlopen(ask, timeout=300).read())
    return path


def smooth(low, high, x):
    x = np.clip((x - low) / (high - low), 0, 1)
    return x * x * (3 - 2 * x)


def ink_of(path, left_out, faint=0.30, full=0.62):
    """The black lines of a print from 0 to 1, without numbers, lettering and what lies in the polygons. Ink
    darker than `full` counts wholly, and what is lighter than `faint` not at all."""
    gray = Image.open(path).convert("L")
    scale = gray.size[1] / 1400
    a = np.asarray(gray, np.float32)
    paper = ndimage.gaussian_filter(ndimage.maximum_filter(a[::8, ::8], 5), 6)
    paper = ndimage.zoom(paper, (a.shape[0] / paper.shape[0], a.shape[1] / paper.shape[1]), order=1)[:a.shape[0], :a.shape[1]]
    ink = smooth(faint, full, 1 - a / paper)
    mask = Image.new("L", gray.size, 0)
    draw = ImageDraw.Draw(mask)
    for polygon in left_out:
        draw.polygon([(x * scale, y * scale) for x, y in polygon], fill=255)
    ink[np.asarray(mask) > 0] = 0
    # Numbers and the small rings that stand for stars: compact, and alone.
    label, count = ndimage.label(ink > 0.35, np.ones((3, 3)))
    boxes = ndimage.find_objects(label)
    for i, box in enumerate(boxes):
        high, wide = box[0].stop - box[0].start, box[1].stop - box[1].start
        if max(high, wide) > 15 * scale:
            continue
        ys, xs = np.nonzero(label[box] == i + 1)
        if len(ys) < 12:
            continue
        spread = np.linalg.eigvalsh(np.cov(np.stack([ys, xs]) + 0.0))
        if math.sqrt(max(spread[0], 0)) * 4 > 4.2 * scale or max(high, wide) < 8 * scale: # Hatching is thin and long.
            region = tuple(slice(max(s.start - 2, 0), s.stop + 2) for s in box)
            ink[region] *= ndimage.binary_dilation(label[region] == i + 1, iterations=2) == 0
    return ink, scale


def on_map(sheet, lon, lat, scale):
    """Where a place in the sky is on one of the maps, in its own pixels, and how far it is from the middle."""
    away = 90 - lat if sheet is NORTH else 90 + lat
    r = sheet["radius"] * np.tan(np.radians(np.minimum(away, 150) / 2))
    a = np.radians(sheet["way"] * lon + sheet["zero"])
    return (sheet["center"][0] + np.cos(a) * r) * scale, (sheet["center"][1] - np.sin(a) * r) * scale, r


def split(sheet, ink, scale):
    """The figures apart from the ecliptic and the straight lines between the signs."""
    ys, xs = np.mgrid[0:ink.shape[0], 0:ink.shape[1]].astype(np.float32) / scale
    dx, dy = xs - sheet["center"][0], sheet["center"][1] - ys
    r = np.hypot(dx, dy)
    a = np.degrees(np.arctan2(dy, dx)) - sheet["lines"]
    off = np.abs((a + 15) % 30 - 15)
    # The paper has stretched a little, so a line may lie beside its place. It still runs straight out.
    soft = ndimage.gaussian_filter(ink, 1.5)
    gy, gx = ndimage.sobel(soft, 0), ndimage.sobel(soft, 1)
    xx, yy, xy = (ndimage.gaussian_filter(q, 6.0) for q in (gx * gx, gy * gy, gx * gy))
    along = 0.5 * np.arctan2(2 * xy, xx - yy) + np.pi / 2 # The way the ink runs, with y down.
    outward = np.arctan2(-dy, dx)
    straight = np.abs(np.sin(along - outward)) < 0.16
    line = (((np.radians(off) * r < 7) & straight) | (np.radians(off) * r < 1.0)) & (r < sheet["band"][1])
    band = (r > sheet["band"][0]) & (r < sheet["band"][1])
    grid = line | band
    return np.where(grid, 0, ink), np.where(grid, ink, 0)


def owners(shape, figures, first, scale):
    """For each pixel of a map (made four times smaller) the number of the figure whose places are nearest."""
    seeds = np.array([(x, y) for places in figures.values() for x, y in places], float) * scale / 4
    ids = np.array([first + i for i, places in enumerate(figures.values()) for _ in places])
    from scipy.spatial import cKDTree
    ys, xs = np.mgrid[0:shape[0] // 4 + 1, 0:shape[1] // 4 + 1]
    _, nearest = cKDTree(seeds).query(np.stack([xs.ravel(), ys.ravel()], 1))
    return ids[nearest].reshape(xs.shape)


def figures(folder):
    lon, lat = np.meshgrid((np.arange(W, dtype=np.float32) + 0.5) / W * 360, 90 - (np.arange(H, dtype=np.float32) + 0.5) / H * 180)
    lines, grid = np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
    owner = np.zeros((H, W), np.uint8)
    kept = {}
    for name, sheet, left_out, who, first in (("north", NORTH, OUT_NORTH, NORTH_FIGURES, 1), ("south", SOUTH, OUT_SOUTH, SOUTH_FIGURES, 1 + len(NORTH_FIGURES))):
        ink, scale = ink_of(get(MAPS[name], folder, f"nga_{name}.jpg"), left_out)
        kept[name] = ink, scale
        body, rule = split(sheet, ink, scale)
        x, y, r = on_map(sheet, lon, lat, scale)
        good = (r < (900 if sheet is NORTH else 500)) & (x > 2) & (y > 2) & (x < ink.shape[1] - 3) & (y < ink.shape[0] - 3)
        at = np.stack([y[good], x[good]])
        here = np.zeros((H, W), np.float32)
        here[good] = ndimage.map_coordinates(body, at, order=1)
        mine = np.zeros((H, W), np.uint8)
        mine[good] = owners(ink.shape, who, first, scale)[(at[0] / 4).astype(int), (at[1] / 4).astype(int)]
        owner = np.where(here > np.maximum(lines, 0.2), mine, owner)
        lines = np.maximum(lines, here)
        rule_here = np.zeros((H, W), np.float32)
        rule_here[good] = ndimage.map_coordinates(rule, at, order=1)
        grid = np.maximum(grid, rule_here)
        print(name, ink.shape, f"{scale:.4f}")
    # Glow: the lines blurred by the same angle everywhere, near and far.
    small = lines.reshape(H // 4, 4, W // 4, 4).mean((1, 3))
    wide = 1 / np.maximum(np.cos(np.radians(90 - (np.arange(H // 4) + 0.5) / (H // 4) * 180)), 0.12)
    glow = np.zeros_like(small)
    for degrees, share in ((0.7, 0.45), (2.2, 0.55)):
        s = degrees / 180 * (H // 4)
        soft = ndimage.gaussian_filter1d(small, s, axis=0, mode="nearest")
        rows = np.empty_like(soft)
        for i in range(len(soft)):
            rows[i] = ndimage.gaussian_filter1d(soft[i], s * wide[i], mode="wrap")
        glow += rows / np.percentile(rows, 99.5) * share
    glow = np.clip(ndimage.zoom(glow, 4, order=1), 0, 1)
    Image.fromarray((np.stack([lines, glow, grid], -1) * 255).clip(0, 255).astype(np.uint8)).save(OUT / "figures.png", optimize=True)
    # Whose a place is: that of the nearest line, up to a few degrees away.
    step = 4
    near = owner[::step, ::step]
    far, back = ndimage.distance_transform_edt(near == 0, return_indices=True)
    names = np.where(far < 2.2 / 180 * (H / step), near[back[0], back[1]], 0).astype(np.uint8)
    Image.fromarray(names).save(OUT / "names.png", optimize=True)
    everyone = list(NORTH_FIGURES) + list(SOUTH_FIGURES)
    middles = {}
    la, lo = np.radians(lat[::step, ::step]), np.radians(lon[::step, ::step])
    for i, name in enumerate(everyone):
        w = (near == i + 1) * np.cos(la)
        v = np.array([(np.cos(la) * np.cos(lo) * w).sum(), (np.cos(la) * np.sin(lo) * w).sum(), (np.sin(la) * w).sum()])
        v /= max(np.linalg.norm(v), 1e-9)
        middles[name] = [round(math.degrees(math.atan2(v[1], v[0])) % 360, 1), round(math.degrees(math.asin(v[2])), 1)]
    (ROOT / "data/finale/p94_sky.json").write_text(json.dumps({"about": "Written by tools/finale/p94_sky.py: the figures by number, from 1, with the longitude and latitude of their middles",
        "figures": [{"name": n, "at": middles[n]} for n in everyone]}, indent="\t") + "\n")
    signs(folder)


# What belongs to each sign, in five hundredths of its square, or the feet of its neighbors would lie in the floor.
SIGN_PARTS = {
    "Aries": [[(75, 178), (110, 152), (160, 138), (250, 142), (262, 85), (330, 65), (400, 85), (410, 130), (425, 235), (472, 240), (472, 278), (440, 305), (330, 362), (280, 400), (225, 368), (125, 328), (75, 290)]],
    "Taurus": [[(0, 140), (40, 160), (110, 188), (112, 152), (50, 90), (58, 62), (92, 78), (190, 102), (228, 78), (280, 70), (388, 104), (388, 200), (425, 215), (425, 280), (455, 300), (430, 330), (412, 410), (330, 388), (270, 352), (225, 332), (206, 402), (170, 442), (152, 425), (158, 350), (200, 302), (110, 306), (94, 250), (40, 204), (0, 184)]],
    "Gemini": [[(75, 90), (83, 32), (140, 32), (146, 82), (185, 58), (257, 72), (262, 130), (290, 110), (292, 68), (342, 58), (332, 160), (292, 190), (272, 240), (380, 288), (402, 328), (480, 345), (474, 374), (405, 405), (350, 405), (270, 372), (278, 485), (240, 485), (205, 377), (108, 374), (108, 240), (138, 210), (82, 160)]],
    "Cancer": [[(38, 108), (90, 88), (118, 98), (107, 193), (140, 213), (188, 203), (208, 163), (268, 130), (285, 138), (395, 75), (428, 108), (420, 190), (386, 225), (390, 280), (352, 330), (285, 317), (227, 402), (238, 497), (152, 497), (152, 420), (158, 372), (76, 358), (72, 270), (52, 210)]],
    "Leo": [[(110, 78), (150, 72), (172, 122), (215, 118), (290, 158), (370, 152), (472, 178), (477, 240), (437, 262), (442, 355), (410, 378), (270, 352), (242, 302), (168, 290), (164, 322), (100, 302), (14, 298), (38, 218), (100, 213), (124, 184), (98, 158), (130, 138)]],
    "Virgo": [[(138, 35), (200, 10), (247, 14), (275, 58), (290, 18), (322, 48), (332, 150), (347, 250), (367, 350), (347, 447), (300, 442), (230, 462), (148, 457), (143, 400), (184, 330), (178, 230), (148, 190), (143, 110)]],
    "Libra": [[(290, 88), (347, 73), (347, 180), (427, 203), (432, 330), (422, 378), (360, 378), (250, 348), (240, 312), (180, 378), (88, 363), (88, 300), (128, 250), (205, 250), (183, 180), (215, 163), (290, 180)]],
    "Scorpio": [[(23, 240), (70, 222), (127, 275), (132, 312), (112, 312), (122, 348), (170, 363), (208, 310), (233, 235), (280, 193), (310, 190), (310, 108), (402, 108), (412, 180), (470, 198), (467, 310), (500, 370), (500, 404), (430, 408), (290, 388), (288, 327), (252, 312), (212, 388), (140, 398), (38, 340)]],
    "Sagittarius": [[(0, 213), (60, 188), (120, 188), (230, 193), (245, 152), (148, 112), (148, 48), (210, 53), (290, 98), (358, 103), (363, 53), (397, 58), (482, 118), (500, 148), (500, 260), (482, 352), (415, 398), (388, 372), (367, 424), (318, 418), (318, 340), (230, 348), (172, 332), (177, 380), (208, 420), (208, 462), (163, 463), (138, 432), (83, 424), (73, 332), (40, 352), (0, 332)]],
    "Capricornus": [[(33, 138), (117, 148), (117, 245), (225, 268), (308, 205), (328, 190), (318, 140), (302, 70), (325, 58), (375, 178), (403, 73), (432, 73), (428, 185), (457, 205), (452, 237), (407, 242), (399, 295), (354, 342), (352, 430), (285, 458), (225, 450), (150, 388), (73, 388), (58, 300)]],
    "Aquarius": [[(178, 185), (228, 108), (275, 93), (288, 48), (347, 43), (357, 110), (352, 128), (438, 138), (438, 108), (470, 88), (500, 88), (500, 165), (430, 182), (337, 162), (322, 230), (307, 300), (282, 320), (297, 367), (265, 378), (233, 337), (170, 327), (167, 345), (228, 430), (222, 458), (175, 452), (125, 354), (0, 345), (0, 250), (20, 245), (5, 180), (110, 168), (150, 163)]],
    "Pisces": [[(445, 58), (467, 68), (464, 115), (455, 172), (410, 238), (338, 262), (225, 332), (198, 330), (188, 310), (300, 230), (315, 185), (368, 100)],
               [(60, 140), (75, 116), (135, 122), (165, 175), (196, 230), (196, 278), (160, 292), (116, 264), (104, 215), (66, 186)],
               [(108, 262), (152, 262), (142, 325), (200, 312), (302, 338), (292, 402), (237, 402), (162, 462), (98, 457), (102, 380), (133, 368), (112, 318)]],
}


def signs(folder):
    """The zodiac for the ring underfoot: 1024 for each sign, as the distance to the nearest edge of a line.
    Red alone and `channel_pack` 1 in its .import, or the card keeps it so coarsely that the lines get teeth."""
    size, fine = 1024, 2048
    # Dürer's thin lines are gray in the scan. Without them every fold and hoof breaks up into crumbs.
    ink, scale = ink_of(get(MAPS["north"], folder, "nga_north.jpg"), OUT_NORTH, 0.20, 0.50)
    # The ecliptic runs through all of them and stays, but not the straight lines between the signs.
    away = np.hypot(np.arange(ink.shape[1]) / scale - NORTH["center"][0], np.arange(ink.shape[0])[:, None] / scale - NORTH["center"][1])
    ink = np.where((away > NORTH["band"][0]) & (away < NORTH["band"][1]), ink, split(NORTH, ink, scale)[0])
    ink = ndimage.gaussian_filter(ink, 0.9)
    sheet = np.zeros((size * 3, size * 4, 3), np.uint8)
    for i, (name, middle, wide, up) in enumerate(SIGNS):
        v, u = np.mgrid[0:fine, 0:fine] / fine - 0.5
        # Seen from inside, like the sky: left and right change places.
        a = math.radians(up)
        right, top = np.array([math.sin(a), math.cos(a)]), np.array([math.cos(a), -math.sin(a)])
        x = middle[0] + wide * (-u * right[0] - v * top[0])
        y = middle[1] + wide * (-u * right[1] - v * top[1])
        here = ndimage.map_coordinates(ink, [y * scale, x * scale], order=3, cval=0)
        part = Image.new("L", (fine, fine), 0)
        for polygon in SIGN_PARTS[name]:
            ImageDraw.Draw(part).polygon([(px * fine / 500, py * fine / 500) for px, py in polygon], fill=255)
        here = (ndimage.gaussian_filter(here, 2.0) > 0.38) & (np.asarray(part) > 0)
        label, count = ndimage.label(here, np.ones((3, 3)))
        sizes = ndimage.sum(here, label, range(1, count + 1))
        here = np.isin(label, 1 + np.nonzero(sizes > 300)[0])
        far = ndimage.gaussian_filter(ndimage.distance_transform_edt(here) - ndimage.distance_transform_edt(~here), 1.6)
        far = np.clip(128 + far * 5.0, 0, 255).reshape(size, 2, size, 2).mean((1, 3))
        sheet[i // 4 * size:(i // 4 + 1) * size, i % 4 * size:(i % 4 + 1) * size, 0] = far
    Image.fromarray(sheet).save(OUT / "signs.png", optimize=True)


def grain(p, seed):
    """Smooth noise on points, from -1 to 1."""
    i = np.floor(p).astype(np.int64)
    f = (p - i).astype(np.float32)
    f = f * f * f * (f * (f * 6 - 15) + 10)
    total = np.zeros(p.shape[:-1], np.float32)
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                h = ((i[..., 0] + dx) * 374761393 + (i[..., 1] + dy) * 668265263 + (i[..., 2] + dz) * 2147483647 + seed * 1274126177) & 0xFFFFFFFF
                h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
                w = (f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1]) * (f[..., 2] if dz else 1 - f[..., 2])
                total += w * (((h ^ (h >> 16)) & 0xFFFF) / 32767.5 - 1)
    return total


def clouds(p, seed, octaves=6, ridged=False, fade=0.55):
    total, share, whole = 0.0, 1.0, 0.0
    for o in range(octaves):
        g = grain(p * 2.03 ** o + o * 7.7, seed + o)
        total = total + ((1 - np.abs(g) * 2) if ridged else g) * share
        whole += share
        share *= fade
    return total / whole


def milky_way():
    """Painted along the real one: brightest at Sagittarius, split by dark dust from Cygnus on, faint at Auriga."""
    w, h = 2048, 1024
    lon, lat = np.meshgrid((np.arange(w) + 0.5) / w * 2 * np.pi, np.pi / 2 - (np.arange(h) + 0.5) / h * np.pi)
    e = np.stack([np.cos(lat) * np.cos(lon), np.cos(lat) * np.sin(lon), np.sin(lat)], -1)
    # From ecliptic to equatorial to galactic.
    q = np.stack([e[..., 0], e[..., 1] * math.cos(TILT) - e[..., 2] * math.sin(TILT), e[..., 1] * math.sin(TILT) + e[..., 2] * math.cos(TILT)], -1)
    turn = np.array([[-0.0548755604, -0.8734370902, -0.4838350155], [0.4941094279, -0.4448296300, 0.7469822445], [-0.8676661490, -0.1980763734, 0.4559837762]])
    g = q @ turn.T
    l, b = np.degrees(np.arctan2(g[..., 1], g[..., 0])), np.degrees(np.arcsin(np.clip(g[..., 2], -1, 1)))
    p = g.astype(np.float64)
    bend = np.stack([clouds(p * 3.1 + k * 11, 40 + k, 4) for k in range(3)], -1)
    b2 = b + bend[..., 0] * 5.0 + clouds(p * 9, 50, 5) * 2.2
    toward = np.exp(-(l / 62) ** 2)
    broad = 5.0 + 7.5 * np.exp(-(l / 24) ** 2) + 2.0 * np.exp(-((l - 78) / 22) ** 2)
    strong = 0.26 + 0.86 * toward + 0.34 * np.exp(-((l - 76) / 16) ** 2) + 0.30 * np.exp(-((l + 72) / 18) ** 2) + 0.30 * np.exp(-((np.abs(l) - 165) / 45) ** 2)
    disc = strong * (0.72 * np.exp(-np.abs(b2) / broad) + 0.36 * np.exp(-(b2 / (broad * 2.4)) ** 2))
    bulge = 0.85 * np.exp(-(l / 13) ** 2 - ((b + 2.0) / 7.5) ** 2)
    light = disc + bulge
    light = light * (0.62 + 0.75 * smooth(-0.35, 0.55, clouds(p * 12 + bend * 0.9, 60, 7)))
    # Dust: long torn lanes near the middle line, and the Great Rift above it from Aquila to Cygnus.
    b2 = b2 + clouds(p * 14 + bend * 2.0, 75, 6) * 5.0
    lane = (0.30 + 0.35 * toward) * np.exp(-(b2 / 2.6) ** 2) + 0.9 * np.exp(-((b2 - 3.4 * smooth(-12, 26, l) * smooth(98, 60, l)) / 3.0) ** 2) * smooth(-28, 6, l) * smooth(96, 74, l)
    lane += 0.55 * np.exp(-((b2 - 9 + 0.25 * l) / 4.5) ** 2) * np.exp(-((l - 2) / 12) ** 2) # Toward Ophiuchus.
    torn = clouds(p * 7.0 + bend * 1.2, 70, 7, fade=0.62) * 1.7 + 0.16
    dust = np.clip(lane * smooth(-0.28, 0.42, torn) * 1.25 + 0.55 * np.exp(-np.abs(b2) / 11) * smooth(0.1, 0.8, torn), 0, 1)
    sack = np.exp(-(((l + 57) / 3.6) ** 2 + ((b + 0.5) / 2.8) ** 2)) # The Coalsack.
    dust = np.clip(dust + sack * 0.95, 0, 0.86)
    seen = np.clip(light * (1 - dust), 0, None)
    for at_l, at_b, wide, much in ((-79.5, -32.9, 3.6, 0.46), (-57.2, -44.3, 2.1, 0.32), (121.2, -21.6, 1.3, 0.30)): # Magellan's clouds, and Andromeda.
        far = np.hypot((np.mod(l - at_l + 180, 360) - 180) * math.cos(math.radians(at_b)), b - at_b)
        seen += much * np.exp(-(far / wide) ** 2 * 1.4) * (0.7 + 0.6 * clouds(p * 22, 80, 4))
    seen = np.clip(seen, 0, 1.9)
    t = smooth(0.0, 1.25, seen)[..., None]
    cold, middle, warm = np.array([0.20, 0.30, 0.72]), np.array([0.62, 0.62, 0.86]), np.array([1.0, 0.84, 0.60])
    color = cold * (1 - t) ** 2 + middle * 2 * t * (1 - t) + warm * t * t
    rosy = smooth(0.35, 0.75, clouds(p * 16 + 5, 90, 5)) * np.exp(-(b2 / 3.0) ** 2) * strong # Glowing gas.
    color = color + np.array([0.5, 0.02, 0.18]) * rosy[..., None] * 0.5
    edge = (dust * light)[..., None] # Dust is brown where light comes through.
    picture = seen[..., None] * color * 0.62 + edge * np.array([0.07, 0.045, 0.06]) * 0.4
    Image.fromarray((np.sqrt(np.clip(picture, 0, 1)) * 255 + 0.5).astype(np.uint8)).save(OUT / "milky_way.png", optimize=True)
    return seen, e


def tint(bv):
    """The color of a star from its B-V, a little stronger than it is."""
    stops = np.array([[-0.35, 0.60, 0.72, 1.0], [0.0, 0.78, 0.86, 1.0], [0.35, 1.0, 0.98, 0.94], [0.65, 1.0, 0.92, 0.74], [1.0, 1.0, 0.80, 0.52], [1.5, 1.0, 0.64, 0.36], [2.0, 1.0, 0.50, 0.26]])
    return np.stack([np.interp(bv, stops[:, 0], stops[:, k]) for k in (1, 2, 3)], -1)


def stars(folder, seen, e):
    rows = []
    for line in gzip.decompress(get(STARS, folder, "bsc5.dat.gz").read_bytes()).decode("latin-1").splitlines():
        if not line[75:77].strip() or not line[102:107].strip():
            continue
        ra = math.radians(15 * (int(line[75:77]) + int(line[77:79]) / 60 + float(line[79:83]) / 3600))
        dec = math.radians((int(line[84:86]) + int(line[86:88]) / 60 + int(line[88:90]) / 3600) * (-1 if line[83] == "-" else 1))
        rows.append((ra, dec, float(line[102:107]), float(line[109:114]) if line[109:114].strip() else 0.4))
    s = np.array(rows)
    s = s[np.argsort(s[:, 2])]
    x, y, z = np.cos(s[:, 1]) * np.cos(s[:, 0]), np.cos(s[:, 1]) * np.sin(s[:, 0]), np.sin(s[:, 1])
    real = np.stack([x, y * math.cos(TILT) + z * math.sin(TILT), -y * math.sin(TILT) + z * math.cos(TILT)], -1)
    # Fainter than the catalogue goes, strewn as thickly as the Milky Way is bright.
    dice = np.random.default_rng(1300)
    many = 42000
    h, w = seen.shape
    share = (seen ** 1.25 + 0.035) * np.sqrt(np.clip(1 - e[..., 2] ** 2, 0, 1))
    pick = dice.choice(h * w, many, p=(share / share.sum()).ravel())
    place = e.reshape(-1, 3)[pick] + dice.normal(size=(many, 3)) * 0.0022
    place /= np.linalg.norm(place, axis=1, keepdims=True)
    faint = np.sort(6.3 + 2.4 * dice.random(many) ** 0.55)
    where = np.vstack([real, place])
    size = np.concatenate([s[:, 2], faint])
    color = np.vstack([tint(s[:, 3]), tint(dice.normal(0.55, 0.45, many))])
    data = np.concatenate([where, size[:, None], color, dice.random((len(size), 1))], 1).astype("<f2")
    (ROOT / "data/finale/p94_stars.bin").write_bytes(data.tobytes())
    print(len(real), "stars of the catalogue and", many, "fainter ones,", data.nbytes // 1024, "KB")


if __name__ == "__main__":
    keep = Path(sys.argv[1])
    keep.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    figures(keep)
    seen, e = milky_way()
    stars(keep, seen, e)
