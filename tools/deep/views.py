#!/usr/bin/env python3
"""Renders what the chamber under the footings looks out on: Manhattan from one spot in six years.

  ~/.cache/skyrise-tools/blender/bin/python tools/deep/views.py 1609 [--size=.25] [--layers=near,far]
  python3 tools/deep/views_grade.py 1609      then makes the game's pictures of it

Each year is three round pictures: what stands within 70 m, what stands within 320 m, and the rest
with the sky. The windows' shader sets them at their distances, so they shift as the player walks.
Skies, trees and rocks are from Poly Haven (CC0) and views_fetch.py
gets them. See view_kit.py for the setting up of Blender, and view_town.py for what is built.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from view_kit import *
import view_town as town

DEEP = -4.5  # The ground outside, below the chamber's floor.
RIVER = DEEP - 1.1


# --- Ground and water

def water(p, dark, wave=1.0, clear=.04):
    at = p.place; x, y, z = p.xyz(at)
    far = ((x * x + y * y) ** .5)
    swell = p.noise(at, .35, 3) * .5 + p.noise(p.join(x * .5, y, z), 1.6, 3) * .22 + p.noise(at, .05, 2) * 1.2
    return p.end(dark, rough=(far / 9000).low(.12) + clear, bump=swell, bump_by=.16 * wave)


PAINTS["water"] = lambda p: water(p, (.010, .020, .022))
PAINTS["water_calm"] = lambda p: water(p, (.006, .012, .014), .35, .015)


def soil(p, grass, dry, earth, wet="#3a3427", bare=.5):
    at = p.place; x, y, z = p.xyz(at)
    big, mid, fine = p.noise(at, .035, 4), p.noise(at, .35, 4), p.noise(at, 5, 4)
    c = p.mix(grass, dry, (big * .6 + mid * .5).step(.42, .68))
    c = p.mix(c, earth, (mid * .7 + big * .5 + fine * .12).step(bare + .1, bare + .22))
    c = p.mix(wet, c, z.step(DEEP - 1.15, DEEP - .55))
    c = p.tint(c, bright=fine * .9 + .55)
    return p.end(c, .95, bump=fine + mid * 2, bump_by=.12)


PAINTS["meadow"] = lambda p: soil(p, "#56602f", "#8b8350", "#6a5a41", bare=.62)
PAINTS["yard"] = lambda p: soil(p, "#4c5a2a", "#6d6c3c", "#6e5b41", bare=.68)


def hills(p, low, high):
    at = p.place; x, y, z = p.xyz(at)
    c = p.mix(low, high, (p.noise(at, .012, 5)).step(.35, .65))
    return p.end(p.tint(c, bright=p.noise(at, .08, 3) * .9 + .5), .95)


PAINTS["woods"] = lambda p: hills(p, "#2f3a20", "#5a6034")


def ridge(name, start, end, r, deep, rise, what="woods", seed=1.0, lump=7.0):
    """A far shore with wooded hills, from one compass angle to another (0 is east, counting to the north)."""
    def high(x, y):
        d = (math.hypot(x, y) - r) / deep; a = math.degrees(math.atan2(y, x)) % 360
        end_ = min(1, max(0, min((a - start) % 360, (end - a) % 360) / 6))
        body = max(0, d) ** .6 * rise * (.55 + .9 * (height(x, y, 900, seed) + .5)) * end_
        return RIVER - 2 + min(1, max(0, d) * 30) * end_ * (3 + abs(height(x, y, 26, seed)) * lump * 2 + abs(height(x, y, 11, seed)) * lump) + body
    ring(name, r, r + deep, .008 if r > 1000 else .012, high, what, "far", int((end - start) % 360 * 9), (start, start + (end - start) % 360))


def shore(west, south, lean=.12):
    """How far inside the land a point is. West is the Hudson, south the harbor, and the land runs on to the north and east."""
    def inside(x, y):
        w = x + west + 9 * height(x, y, 45, 3) + 4 * height(x, y, 14, 4) - .10 * y
        s = y + south + 9 * height(x, y, 45, 5) + 4 * height(x, y, 14, 6) - lean * max(x, 0)
        k = 22; h = max(0, min(1, .5 + (w - s) / 2 / k)); return w + (s - w) * h - k * h * (1 - h)
    return inside


def land(inside, what, bumps=.5, slope=.16):
    def high(x, y):
        d = math.hypot(x, y); swell = bumps * (height(x, y, 30, 9) + .4 * height(x, y, 9, 8)) + max(0, min(d - 200, 3000)) * .004
        i = inside(x, y); return DEEP + (swell if i > 0 else 0) * min(1, i / 12) - 1.6 + min(1.6, max(-1, i * slope))
    rings("land", high, what); return high


def common_rock(high=5.0):
    """The outcrop to the southwest, there in every year."""
    m = model("namaqualand_boulder_02", "namaqualand_boulder_02_LOD0", bright=.62, full=.45)
    stand(m, -36, -40, DEEP - .8, 200, 6.6, "near"); stand(m, -30.5, -43.5, DEEP - .7, 70, 3.6, "near"); stand(m, -41, -36, DEEP - .6, 320, 3.0, "near")


def common_shores():
    ridge("jersey", 143, 236, 1500, 1500, 62, seed=2.2); ridge("staten", 236, 262, 7000, 2500, 110, seed=4.4, lump=9); ridge("island", 268, 288, 1150, 330, 9, seed=6.1); ridge("brooklyn", 296, 352, 1300, 1800, 36, seed=8.8)


# --- The years

def y1609():
    """Dawn. Woods, a marsh, a brook and nobody's canoe."""
    begin("kloppenheim_06_puresky", town.sun_to(18, "kloppenheim_06_puresky"), 1.0, {"clear": 1300, "color": (.40, .36, .36), "sun_color": (1.7, 1.08, .62), "sun": (.95, .31, .09)}, shine=(18, 7, 3.0, (1, .62, .32)))
    PAINTS["shoal"] = lambda p: soil(p, "#4c4f2b", "#7f7444", "#6d5638", "#4a4030", .44)
    inside = shore(62, 72)
    def wet(x, y):  # A brook comes down to a marsh in the southeast.
        c = 26 + 20 * math.sin(y * .035) + 7 * math.sin(y * .11); brook = 3.2 + max(0, -y - 25) * .22
        return min(inside(x, y), abs(x - c) - brook if y < 20 else 99)
    high = land(wet, "shoal", .7); rings("water", lambda x, y: RIVER, "water_calm", 12)
    common_shores(); common_rock()
    oak = [model("jacaranda_tree", "jacaranda_tree_LOD1", b, f, h, .03) for b, f, h in ((.95, .85, .485), (1.05, .9, .45), (.8, .8, .50))]
    fir = [model("fir_sapling_medium", f"fir_sapling_medium_{k}_LOD0", .8, .8, .5, .02) for k in "ab"]
    small = model("tree_small_02", "tree_small_02_LOD1", .75, .8, .48, .05); bush = [model("searsia_lucida", f"searsia_lucida_{k}_LOD1", .8, .9, .48, .04) for k in "abcd"]
    grass = [model("grass_medium_02", f"grass_medium_02_{k}", 1.0, 1.0, .53, .05) for k in "cde"]
    town.scatter(520, 24, 330, lambda x, y: wet(x, y) - 3 > 0 and not (-150 < math.degrees(math.atan2(y, x)) < -20 and math.hypot(x, y) < 62) and math.hypot(x, y) > 34 + 12 * height(x, y, 20, 1), 8.0,
                 lambda x, y: stand(dice.choice(oak if dice.random() < .72 else fir), x, y, high(x, y) - .3, dice.uniform(0, 360), dice.uniform(.72, 1.15)) if True else None, fix=lambda o: o.data.name.startswith("fir") and o.scale.__imul__(2.1))
    town.scatter(420, 330, 1100, lambda x, y: inside(x, y) > 4 and (y > -60), 16, lambda x, y: stand(dice.choice(oak), x, y, high(x, y) - .4, dice.uniform(0, 360), dice.uniform(.9, 1.4)))
    town.scatter(70, 24, 90, lambda x, y: wet(x, y) > 2, 5, lambda x, y: stand(small, x, y, high(x, y) - .1, dice.uniform(0, 360), dice.uniform(.8, 1.5)))
    town.scatter(420, 21, 110, lambda x, y: wet(x, y) > 1, 2, lambda x, y: stand(dice.choice(bush), x, y, high(x, y) - .1, dice.uniform(0, 360), dice.uniform(.5, 1.1)))
    town.scatter(26000, 20, 105, lambda x, y: -7 < wet(x, y) and (wet(x, y) < 3 or dice.random() < .5), .35, lambda x, y: stand(dice.choice(grass), x, y, max(high(x, y), RIVER - .3) - .02, dice.uniform(0, 360), dice.uniform(1.8, 4.2) * (1.4 if wet(x, y) < 2 else .8)))
    log = model("dead_tree_trunk_02", "dead_tree_trunk_02_LOD1", .8, .7); stand(log, 34, -34, high(34, -34) + .2, 30, 2.2); stand(log, -52, -16, high(-52, -16) + .1, 110, 1.8)
    moss = [model("rock_moss_set_01", f"rock_moss_set_01_rock0{k}", .55, .5) for k in (1, 2, 4, 5)]
    town.scatter(60, 26, 110, lambda x, y: -4 < inside(x, y) < 14, 3, lambda x, y: stand(dice.choice(moss), x, y, high(x, y) - .3, dice.uniform(0, 360), dice.uniform(.5, 1.6)))
    town.canoe(3.5, -44, RIVER, high, 100)


def put_row(meshes, x, y, turn, gap, high, layer=None):
    """Houses side by side along a street. `meshes` are (mesh, width); they face the way `turn` says (0 is south)."""
    a = math.radians(turn); at = 0
    for m, w in meshes:
        at += w / 2; px, py = x + math.cos(a) * at, y + math.sin(a) * at; stand(m, px, py, high(px, py) + .05, turn, 1, layer); at += w / 2 + gap


def common_tree(size, x=-22, y=-33, high=None):
    """The oak by the rock. It grows from one year to the next."""
    stand(model("jacaranda_tree", "jacaranda_tree_LOD1", .95, .85, .485), x, y, (high(x, y) if high else DEEP) - .2, 75, size, "near")


def shrubs(count, fits, high, near=27, far=90):
    kinds = [model("searsia_lucida", f"searsia_lucida_{k}_LOD1", .8, .9, .48, .04) for k in "abcd"]
    town.scatter(count, near, far, fits, 1.2, lambda x, y: stand(dice.choice(kinds), x, y, high(x, y) - .1, dice.uniform(0, 360), dice.uniform(.35, .9)))


def tufts(count, fits, high, near=20, far=95, size=(1.2, 2.6), full=1.0):
    grass = [model("grass_medium_02", f"grass_medium_02_{k}", 1.0, full, .53, .05) for k in "cde"]
    town.scatter(count, near, far, fits, .3, lambda x, y: stand(dice.choice(grass), x, y, high(x, y) - .02, dice.uniform(0, 360), dice.uniform(*size)))


def y1664():
    """A bright morning. A small Dutch town, its mill, its fort and ships in the bay."""
    begin("kloofendal_48d_partly_cloudy_puresky", town.sun_to(232, "kloofendal_48d_partly_cloudy_puresky"), 1.0, {"clear": 3500, "color": (.42, .55, .72), "sun_color": (.8, .8, .8), "sun": (-.55, -.6, .6)})
    inside = shore(74, 92); high = land(inside, "yard", .35); rings("water", lambda x, y: RIVER, "water", 12); common_shores(); common_rock(); common_tree(.36, high=high)
    red, green, blue = "#6b2f22", "#2f4a37", "#33475c"
    kinds = [(town.dutch(w, d, fl, wall, roof, st, sh), w) for w, d, fl, wall, roof, st, sh in (
        (7, 11, 2, "brick_dutch", "tile_red", True, red), (6, 10, 1, "brick_red", "tile_red", True, green), (8, 12, 2, "brick_red", "tile_red", True, green), (6.5, 9, 1, "clap_bare", "thatch", False, red), (7, 10, 1, "brick_dutch", "tile_red", True, blue), (6, 9, 2, "clap_ochre", "shingle", False, green), (7.5, 12, 2, "brick_dutch", "slate", True, red))]
    pick = lambda n: [dice.choice(kinds) for _ in range(n)]
    lane = Form(); path = [(10, 6), (60, 10), (110, 4), (170, 8), (240, 0)]
    for a, b in zip(path, path[1:]):
        n = 14
        for i in range(n):
            q = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for t in (i / n, (i + 1) / n)]
            for k in range(4): e = [(q[0][0], q[0][1] - 3.4 + k * 1.7), (q[1][0], q[1][1] - 3.4 + k * 1.7), (q[1][0], q[1][1] - 1.7 + k * 1.7), (q[0][0], q[0][1] - 1.7 + k * 1.7)]; lane.face([(*v, high(*v) + .06) for v in e], "dirt")
    m = lane.made("lane", True); [stand(m, 0, 0, 0, layer=l) for l in ("near", "middle")]
    put_row(pick(9), 36, 20, 2, 1.6, high); put_row(pick(8), 122, -6, 180, 1.4, high); put_row(pick(5), 178, -8, 180, 1.4, high)
    put_row(pick(5), 40, -42, 0, 2.2, high); put_row(pick(9), 84, -44, 2, 2, high); put_row(pick(9), 70, 52, 0, 2, high); put_row(pick(12), 60, 88, 3, 3, high); put_row(pick(12), 100, 125, 3, 4, high)
    town.scatter(60, 150, 420, lambda x, y: x > 40 and inside(x, y) > 15 and y > -80 and not abs(y - 2) < 16, 13, lambda x, y: stand(dice.choice(kinds)[0], x, y, high(x, y), dice.choice((0, 90, 180, 270)) + dice.uniform(-8, 8)))
    stand(town.windmill(), -50, 12, high(-50, 12), 300, 1.12); stand(town.windmill(), 150, 190, high(150, 190), 330, 1)
    town.fort(6, -78, high, inside)
    pales = town.fence([(-78, 66), (-40, 70), (10, 72), (60, 74), (130, 78)], 3.4, "fence", .3, .24, high, True, .1); [stand(pales, 0, 0, 0, layer=l) for l in ("near", "middle")]
    for pts in ([(24, 17), (34, 17.5), (34, 34), (24, 34)], [(-34, 4), (-34, -14), (-60, -14)], [(28, -14), (62, -13), (62, -30)], [(28, -14), (28, -38)]): stand(town.fence(pts, 1.1, "fence", .17, .1, high), 0, 0, 0, layer="near")
    town.beds(44, -22, high); town.beds(29, 26, high, 3)
    town.barrels([(31, 14.5), (32, 14.9), (31.5, 15.4), (46, 14.8), (-44, 1), (-43.2, .2), (12, -46), (13, -46.4)], high); town.cart(28.5, -4, high, 30); town.hay(-32, 20, high); town.hay(-38, 26, high)
    town.pier((-12, -84), (-22, -128), 3.2, high); town.pier((62, -84), (64, -118), 3, high)
    stand(town.fluyt(False), -34, -124, RIVER, 65, .9, "middle"); stand(town.fluyt(False), -120, -170, RIVER, 200, 1, "middle"); stand(town.fluyt(False), 60, -240, RIVER, 160, 1, "middle"); stand(town.sloop(), -150, -60, RIVER, 100, 1, "middle")
    trees = [model("jacaranda_tree", "jacaranda_tree_LOD1", .95, .85, .47, .03), model("tree_small_02", "tree_small_02_LOD1", .8, .8, .48, .04)]
    for x, y, k, q in ((33, 40, 0, .5), (-30, 45, 0, .7), (-55, 48, 0, .6), (66, 32, 0, .5), (76, -26, 0, .45), (25, 30, 1, 1.2), (52, -27, 1, 1.3), (-28, -6, 1, 1.2), (22, -58, 1, 1.4), (118, 36, 0, .6), (130, -70, 0, .6)): stand(trees[k], x, y, high(x, y) - .1, dice.uniform(0, 360), q)
    town.scatter(260, 260, 900, lambda x, y: inside(x, y) > 12 and (y > 90 or x > 330), 14, lambda x, y: stand(trees[0], x, y, high(x, y) - .2, dice.uniform(0, 360), dice.uniform(.6, .95)))
    tufts(17000, lambda x, y: inside(x, y) > -1 and not (abs(y - 8) < 5 and x > 20), high, size=(1.0, 2.4)); shrubs(90, lambda x, y: x < 18 and inside(x, y) > 2 and math.hypot(x + 50, y - 12) > 11, high)


def cobbled(path, wide, high, what="cobble", walk="stone"):
    """A street with raised walks on both sides, in both of the nearer layers."""
    f = Form()
    for a, b in zip(path, path[1:]):
        a, b = Vector((*a, 0)), Vector((*b, 0)); d = (b - a); n = max(1, int(d.length / 4)); s = Vector((-d.y, d.x, 0)).normalized()
        for i in range(n):
            p, q = a + d * (i / n), a + d * ((i + 1) / n)
            for lo, hi, up, m in ((-wide / 2, wide / 2, .05, what), (-wide / 2 - 2.2, -wide / 2, .2, walk), (wide / 2, wide / 2 + 2.2, .2, walk)):
                c = [p + s * lo, q + s * lo, q + s * hi, p + s * hi]; f.face([(v.x, v.y, high(v.x, v.y) + up) for v in c], m)
    m = f.made("street"); [stand(m, 0, 0, 0, layer=l) for l in ("near", "middle")]


def y1791():
    """Late in an afternoon. Brick and timber houses, a spire, and masts along the wharves."""
    begin("evening_road_01_puresky", town.sun_to(208, "evening_road_01_puresky"), 1.0, {"clear": 2600, "color": (.40, .42, .46), "sun_color": (.95, .74, .52), "sun": (-.85, -.45, .15)}, shine=(208, 13, 4.5, (1, .72, .42)))
    town.LIT["glass"] = .05; inside = shore(94, 112); high = land(inside, "yard", .2); rings("water", lambda x, y: RIVER, "water", 12); common_shores(); common_rock(); common_tree(.62, high=high)
    C = town.colonial; kinds = [(C(11, 9, 2, "brick_red", "shingle", True, dormers=2), 11), (C(9, 9, 3, "brick_red", "slate", False, dormers=2), 9), (C(10, 8.5, 2, "clap_white", "shingle", True, "#22372b"), 10), (C(8, 8, 2, "clap_ochre", "shingle", False, "#5a2a20", dormers=1), 8), (C(12, 10, 3, "brick_dark", "slate", False, dormers=3), 12), (C(9, 8, 2, "clap_gray", "shingle", True, "#3b2620"), 9), (C(8.5, 8, 2, "clap_red", "shingle", True, "#20302a", dormers=1), 8.5), (C(10, 9, 3, "brick_buff", "slate", False), 10)]
    pick = lambda n: [dice.choice(kinds) for _ in range(n)]
    cobbled([(30, 4), (120, 6), (260, 2)], 7, high); cobbled([(34, 70), (31, 4), (30, -60), (32, -96)], 6.5, high); cobbled([(32, -92), (120, -96), (230, -90)], 7, high)
    put_row(pick(6), 41, 17, 1, .4, high); put_row(pick(9), 112, 18, 1, .4, high); put_row(pick(7), 118, -9, 181, .3, high); put_row(pick(9), 230, -11, 181, .3, high)
    put_row(pick(4), 43, -28, 270, .3, high); put_row(pick(8), 58, -54, 360, .5, high); put_row(pick(7), 60, -80, 0, .4, high); put_row(pick(12), 60, 46, 2, .5, high); put_row(pick(12), 50, 80, 2, .8, high); put_row(pick(14), 60, 120, 2, 1, high)
    town.scatter(150, 150, 520, lambda x, y: x > 40 and inside(x, y) > 25 and not abs(y - 4) < 22, 12.5, lambda x, y: stand(dice.choice(kinds)[0], x, y, high(x, y), dice.choice((0, 90, 180, 270)) + dice.uniform(-3, 3)))
    stand(town.chapel(), 128, 52, high(128, 52), 262, 1.0); stand(town.chapel(), 330, -70, high(330, -70), 250, .8)
    town.wharf(-70, 60, -112, high)
    for i, (x, y, t) in enumerate(((-58, -134, 82), (-34, -136, 95), (-10, -134, 86), (16, -137, 92), (44, -136, 88), (74, -138, 94), (104, -137, 85), (-95, -152, 60), (140, -140, 90))): stand(town.merchantman(i in (7,)), x, y, RIVER, t + (180 if i % 3 == 0 else 0), dice.uniform(.82, 1.02), "middle", (dice.uniform(-1, 1), 0))
    stand(town.sloop(), -160, -20, RIVER, 75, 1.1, "middle"); stand(town.merchantman(True), -330, -260, RIVER, 40, 1, "far"); stand(town.merchantman(True), 90, -520, RIVER, 170, 1, "far")
    town.barrels([(20 + i % 3 * .8, -42 - i * .6) for i in range(7)] + [(-14, -98), (-13, -98.4), (-12.2, -97.7), (27, 16), (27.4, 16.9)] + [(dice.uniform(-60, 50), dice.uniform(-108, -100)) for _ in range(30)], high); town.cart(24, -14, high, 80); town.cart(27, 34, high, 260)
    for pts in ([(25.5, 62), (25.5, 12)], [(-26, 8), (-52, 8), (-52, -22), (-26, -22), (-26, 8)], [(-8, -52), (25, -52)], [(-8, -52), (-8, -78)]): stand(town.fence(pts, 1.15, "trim", .19, .1, high), 0, 0, 0, layer="near")
    town.beds(-38, -6, high, 4); poplar = model("fir_sapling_medium", "fir_sapling_medium_a_LOD0", 1.5, 1.0, .46, .02); trees = [model("jacaranda_tree", "jacaranda_tree_LOD1", .95, .85, .47, .04), model("tree_small_02", "tree_small_02_LOD1", .8, .8, .46, .05)]
    for x, y, k, q in ((-32, 38, 0, .75), (-60, 26, 0, .8), (-66, -30, 0, .6), (54, 33, 0, .55), (26, 26, 1, 1.5), (26, -26, 1, 1.4), (26, -44, 1, 1.5), (-20, -68, 1, 1.5), (4, -62, 1, 1.6), (100, 38, 0, .7), (146, 60, 0, .7), (80, -34, 0, .55), (150, -36, 0, .6), (200, 60, 0, .7)): stand(trees[k], x, y, high(x, y) - .1, dice.uniform(0, 360), q)
    town.scatter(200, 420, 1000, lambda x, y: inside(x, y) > 12 and x > -40, 15, lambda x, y: stand(trees[0], x, y, high(x, y) - .2, dice.uniform(0, 360), dice.uniform(.6, .95)))
    tufts(15000, lambda x, y: inside(x, y) > -1 and x < 25 and y > -92, high, size=(1.0, 2.2), full=.95); shrubs(70, lambda x, y: x < 14 and y > 12 and inside(x, y) > 2, high)


def y1846():
    """Dusk. The town has closed up. Gas lamps, steamboats and a new church."""
    begin("belfast_sunset_puresky", town.sun_to(196, "belfast_sunset_puresky"), 1.0, {"clear": 1700, "color": (.30, .27, .33), "sun_color": (1.6, .75, .35), "sun": (-.95, -.28, .05)})
    town.LIT["glass"] = .3; inside = shore(112, 128); high = land(inside, "yard", .12); rings("water", lambda x, y: RIVER, "water", 12); common_shores(); common_rock(); common_tree(.9, high=high)
    B = town.block_row; kinds = [(B(8, 14, 4, "brick_red", True), 8), (B(12, 15, 5, "brick_dark", True), 12), (B(10, 14, 4, "brick_red", False, "marble"), 10), (B(9, 14, 5, "marble", True, "marble", bays=4), 9), (B(8, 13, 3, "brick_buff", False), 8), (B(14, 15, 5, "brownstone", True, "brownstone", "brownstone"), 14), (B(9, 14, 4, "brick_dark", False, "brownstone"), 9)]
    pick = lambda n: [dice.choice(kinds) for _ in range(n)]
    cobbled([(30, 4), (120, 6), (300, 2)], 8, high); cobbled([(36, 90), (31, 4), (30, -60), (32, -112)], 8, high); cobbled([(32, -108), (120, -110), (260, -104)], 8, high)
    put_row(pick(6), 42, 19, 1, .05, high); put_row(pick(12), 108, 20, 1, .05, high); put_row(pick(7), 118, -12, 181, .05, high); put_row(pick(12), 250, -14, 181, .05, high)
    put_row(pick(4), 45, -26, 270, .05, high); put_row(pick(9), 60, -58, 0, .05, high); put_row(pick(12), 48, -92, 0, .05, high); put_row(pick(14), 48, 54, 2, .1, high); put_row(pick(14), 44, 92, 2, .1, high); put_row(pick(16), 50, 135, 2, .1, high)
    town.scatter(240, 170, 560, lambda x, y: x > 40 and inside(x, y) > 30 and not abs(y - 4) < 25, 13, lambda x, y: stand(dice.choice(kinds)[0], x, y, high(x, y), dice.choice((0, 90, 180, 270)), dice.uniform(.9, 1.15)))
    stand(town.church(), 118, 62, high(118, 62), 262, 1.0); stand(town.chapel(), 300, -80, high(300, -80), 250, .9)
    town.wharf(-80, 90, -128, high); stand(town.castle(), -62, -96, high(-62, -96), 0, 1, "middle")
    stand(town.steamboat(), -150, 18, RIVER, 84, 1, "middle")
    for i, (x, y, t) in enumerate(((-18, -152, 92), (8, -154, 88), (36, -153, 94), (66, -155, 86), (96, -153, 90), (126, -154, 93), (160, -156, 88))): stand(town.merchantman(False, i % 2 == 0), x, y, RIVER, t + (180 if i % 3 == 0 else 0), dice.uniform(1.0, 1.2), "middle", (dice.uniform(-1, 1), 0))
    stand(town.steamboat(), -560, -420, RIVER, 30, 1, "far"); stand(town.sloop(), -420, -120, RIVER, 60, 1, "far"); stand(town.merchantman(True), 60, -640, RIVER, 200, 1, "far")
    lamps = [(24.5, 40 - i * 15) for i in range(10)] + [(36.8, 33 - i * 15) for i in range(9)] + [(48 + i * 16, 10.5) for i in range(12)] + [(-24, 46), (-24, 20), (-24, -8), (-44, 30), (-52, -6), (-58, -28), (-14, -58), (8, -60), (-30, -72), (-4, -84), (-64, -62), (-78, 0), (-76, 32)]; pole = town.gas_lamp()
    for x, y in lamps: stand(pole, x, y, high(x, y) + .1, 0); lamp_light(x, y, high(x, y) + 3.5, 160, (1, .62, .28))
    for pts in ([(-20, 62), (-20, -48)], [(-20, -48), (24, -50)]): stand(town.fence(pts, 1.25, "iron", .16, .03, high, True, .012), 0, 0, 0, layer="near")
    town.barrels([(dice.uniform(-60, 80), dice.uniform(-124, -116)) for _ in range(40)], high); town.cart(27.5, -20, high, 90); town.cart(33.5, 26, high, 270)
    trees = [model("jacaranda_tree", "jacaranda_tree_LOD1", .95, .75, .47, .04), model("tree_small_02", "tree_small_02_LOD1", .8, .7, .46, .05)]
    for x, y, k, q in ((-34, 40, 0, .85), (-56, 18, 0, .85), (-70, -20, 0, .8), (-30, 14, 0, .55), (-8, -72, 0, .7), (16, -76, 0, .65), (-48, -62, 0, .7), (-84, 20, 0, .8), (-80, 50, 0, .9), (26, 54, 1, 1.6), (98, 44, 0, .7)): stand(trees[k], x, y, high(x, y) - .1, dice.uniform(0, 360), q)
    tufts(6000, lambda x, y: inside(x, y) > 2 and x < 23 and y > -108, high, size=(.8, 1.6), full=.9)


def statue(x, y, z, size=1.0):
    """The statue on her island in the bay."""
    f = Form(); f.spun([(24, 0), (24, 8), (22, 8), (0, 8)], "stone", 11); f.spun([(14, 8), (10, 20), (10.5, 20), (7.5, 44), (9, 45), (9, 47), (0, 47)], "stone", 4, turn=math.pi / 4)
    f.spun([(5.6, 47), (5.0, 58), (4.2, 70), (4.6, 76), (3.6, 80), (1.4, 82), (1.7, 85), (1.8, 88), (0, 90.5)], "copper", 12); f.tube([(3.4, 0, 79), (4.8, 0, 86), (4.4, 0, 95)], [1.5, 1.1, .7], "copper", 7); f.spun([(.3, 95), (1.3, 96), (.8, 98), (0, 99.5)], "lamp" if not town.AGE["old"] else "copper", 8, (4.4, 0, 0)); f.block(-4.6, -3.6, 69, -1.6, -2.4, 76, "copper")
    for i in range(7): a = math.radians(-60 + i * 20); f.beam((0, 0, 88.5), (4 * math.sin(a), 0, 88.5 + 4 * math.cos(a)), .35, "copper")
    stand(f.made("statue"), x, y, z, 160, size, "far")


def rows_between(high, kinds, layer=None):
    """The older, lower houses that stayed among the towers."""
    pick = lambda n: [dice.choice(kinds) for _ in range(n)]
    put_row(pick(5), 62, 12, 1, .05, high); put_row(pick(4), 118, -10, 181, .05, high); put_row(pick(5), 64, -66, 0, .05, high); put_row(pick(4), 62, 34, 2, .05, high); put_row(pick(6), 70, -132, 0, .1, high)


def y1931():
    """Evening. Towers, one still a frame, the elevated railway and lit windows."""
    begin("qwantani_dusk_2_puresky", town.sun_to(205, "qwantani_dusk_2_puresky"), 1.0, {"clear": 1900, "color": (.115, .095, .14), "sun_color": (.42, .20, .20), "sun": (-.9, -.42, .04)})
    town.LIT["glass"] = .34; town.GLOW["by"] = 1.0; inside = shore(146, 168); high = land(inside, "park", .08); rings("water", lambda x, y: RIVER, "water", 12); common_shores(); common_rock(); common_tree(1.02, high=high)
    town.skyline(lambda m, x, y, t, h: stand(m, x, y, DEEP, t)); stand(town.frame_tower(), 208, 34 - 96, DEEP, 0)
    B = town.block_row; kinds = [(B(8, 14, 4, "brick_red", True, stairs=True), 8), (B(12, 15, 6, "brick_dark", True, stairs=True, tank=True), 12), (B(10, 14, 5, "brick_buff", True, "marble", tank=True), 10), (B(9, 14, 4, "brick_red", True, "marble", bays=4), 9), (B(14, 15, 6, "brownstone", True, "brownstone", "brownstone", tank=True), 14)]
    rows_between(high, kinds)
    cobbled([(56, 130), (50, 40), (50, -60), (46, -104)], 15, high, "asphalt", "walk"); cobbled([(58, 2), (160, 4), (420, 2)], 9, high, "asphalt", "walk"); cobbled([(46, -108), (150, -112), (330, -108)], 11, high, "asphalt", "walk")
    town.elevated(); town.station(town.EL["x"], town.EL["to"], high)
    for i in range(3): stand(town.shed(150, 28), -146 - 78, 70 - i * 78, RIVER + .5, 0, 1, "middle" if i < 2 else "far")
    stand(town.liner(), -150 - 88, 31, RIVER, 180, 1, "middle"); stand(town.castle(), -52, -128, high(-52, -128), 0, 1.05, "middle"); statue(-1500, -2100, RIVER, 1.0)
    stand(town.steamboat(), -520, -330, RIVER, 200, 1.1, "far"); stand(town.sloop(), -300, -420, RIVER, 80, 1.2, "far")
    pole = town.street_lamp(); spots = [(40.6, 84 - i * 22, 0) for i in range(9)] + [(59.4, 74 - i * 22, 180) for i in range(9)] + [(70 + i * 24, 9.5, 270) for i in range(9)] + [(-24, 40, 0), (-24, 10, 0), (-24, -18, 0), (-50, 24, 180), (-52, -8, 180), (-14, -52, 90), (10, -60, 90), (-6, -86, 90), (24, -88, 90), (-76, 6, 180), (-72, -40, 180), (-84, 44, 180), (-40, -78, 90)]
    for x, y, t in spots: stand(pole, x, y, high(x, y) + .15, t); a = math.radians(t); lamp_light(x + 1.55 * math.cos(a), y + 1.55 * math.sin(a), high(x, y) + 6.2, 260, (1, .72, .42), .2)
    cars = [town.motorcar(c) for c in ("#1a1d22 r0.2", "#3c1d1a r0.2", "#1f2d2a r0.2", "#4a4436 r0.25", "#15171a r0.15")]
    for i, y in enumerate((52, 45.5, 39, 20, 13.5, -14, -20.5, -27, -40, -47, -66)): stand(cars[i % 5], 44.0, y, high(44, y) + .06, 90 + dice.uniform(-1.5, 1.5))
    for i, y in enumerate((60, 36, 28, -10, -33, -52)): stand(cars[(i + 2) % 5], 56.2, y, high(56, y) + .06, 270 + dice.uniform(-1.5, 1.5))
    for i, x in enumerate((74, 82, 96, 103, 118, 140)): stand(cars[(i * 2) % 5], x, 6.4, high(x, 6) + .06, 180); stand(cars[(i * 3 + 1) % 5], x + 5, -.6, high(x, 0) + .06, 0)
    for pts, w in (([(34, 20), (-20, 6), (-70, 12), (-140, 4)], 3.2), ([(-22, 90), (-20, 6), (-14, -50), (-20, -100), (-44, -110)], 3.2), ([(34, -56), (-14, -50), (-66, -38), (-130, -60)], 3.0)): path(pts, w, high)
    bench = town.bench()
    for x, y, t in ((-17, 24, 270), (-17, 17, 270), (-17, -14, 270), (-17, -22, 270), (-38, 6.6, 180), (-46, 7.6, 180), (0, -57, 0), (8, -58, 0), (-34, -41, 180), (-23.4, -70, 90)): stand(bench, x, y, high(x, y) + .05, t)
    for pts in ([(35.5, 90), (35.5, 26)], [(35.5, 16), (35.5, -50)], [(-45, -30), (-28, -34), (-25, -47)], [(-45, -30), (-46, -47), (-25, -47)]): stand(town.fence(pts, 1.0, "iron", .15, .025, high, True, .012), 0, 0, 0, layer="near")
    trees = [model("jacaranda_tree", "jacaranda_tree_LOD1", .95, .75, .47, .04), model("tree_small_02", "tree_small_02_LOD1", .8, .7, .46, .05)]
    for x, y, k, q in ((-34, 34, 0, .8), (-60, 36, 0, .85), (-36, -14, 0, .6), (-64, -20, 0, .8), (-5, -72, 0, .7), (22, -70, 0, .65), (-34, -92, 0, .7), (-88, 22, 0, .8), (-92, -30, 0, .85), (-104, 60, 0, .9), (-90, -78, 0, .8), (24, 40, 1, 1.7), (30, 6, 1, 1.5), (29, -24, 1, 1.6), (26, -44, 1, 1.5), (-118, 20, 0, .8)): stand(trees[k], x, y, high(x, y) - .1, dice.uniform(0, 360), q)
    tufts(5000, lambda x, y: inside(x, y) > 2 and x < 33, high, size=(.5, 1.1), full=.9)


def path(points, wide, high, what="walk"):
    f = Form(); path.up += .03; up = path.up  # Paths that cross must lie well apart, or they shade each other black.
    dots = [Vector((*p, 0)) for p in points]; ways = [(b - a).normalized() for a, b in zip(dots, dots[1:])]; sides = []
    for i in range(len(dots)):  # At a bend both parts are cut along the line between them.
        before, after = ways[max(i - 1, 0)], ways[min(i, len(ways) - 1)]; across = Vector((-before.y - after.y, before.x + after.x, 0)).normalized(); sides.append(across * wide / 2 / max(across.dot(Vector((-after.y, after.x, 0))), .5))
    for k, (a, b) in enumerate(zip(dots, dots[1:])):
        n = max(1, int((b - a).length / 3)); long = (b - a).length
        for i in range(n):
            t, u = i / n, (i + 1) / n; p, q = a.lerp(b, t), a.lerp(b, u); s, r = sides[k].lerp(sides[k + 1], t), sides[k].lerp(sides[k + 1], u)
            f.face([(v.x, v.y, high(v.x, v.y) + up) for v in (p - s, q - r, q + r, p + s)], what, [(t * long, 0), (u * long, 0), (u * long, wide), (t * long, wide)])
    m = f.made("path"); [stand(m, 0, 0, 0, layer=l) for l in ("near", "middle")]


path.up = .05
PAINTS["park"] = lambda p: soil(p, "#4e5a2e", "#6d6a3d", "#6a5a41", bare=.72)
PAINTS["asphalt"] = lambda p: p.end(p.tint(p.mix("#3a3a3b", "#4d4a46", p.noise(p.place, .3, 5)), bright=p.noise(p.place, 20, 2) * .4 + .8), .55, bump=p.noise(p.place, 1.2, 3), bump_by=.02)
PAINTS["walk"] = lambda p: town.bricks(p, "#8f8a7f", "#807b70", "#55514a", (1.5, 1.5), .5)
PAINTS["seabed"] = lambda p: p.end("#0b1210", .9)


def y2091():
    """Before dawn, by the moon. The water has come up and stayed. Most of the towers are dark."""
    sea = -.95; clear = {"clear": 1500, "color": (.050, .085, .115), "sun_color": (.30, .38, .42), "sun": (.5, -.85, .16)}
    begin("qwantani_moonrise_puresky", town.sun_to(-62, "qwantani_moonrise_puresky"), 1.0, clear)
    town.AGE["old"] = True; town.LIT["glass"] = .012; town.GLOW["by"] = 4.0; rings("water", lambda x, y: sea, "water_calm", 6)
    flat = lambda x, y: DEEP
    common_shores(); common_rock()
    town.skyline(lambda m, x, y, t, h: (stand(m, x, y, DEEP, t + dice.uniform(-.5, .5)), overgrow(m, x, y, h)))
    B = town.block_row; kinds = [(B(8, 14, 4, "old_brick", True), 8), (B(12, 15, 6, "old_brick", True, tank=True), 12), (B(10, 14, 5, "old_brick", True, "marble", tank=True), 10), (B(14, 15, 6, "old_brick", True, "brownstone", "brownstone"), 14)]
    rows_between(flat, kinds); glassy = [town.tower(38, 38, [(170, 1, 1), (60, .8, .8)], "steel", 3.2, 4.0, wide=".9", tall=".8", ribs=.1), town.tower(44, 30, [(130, 1, 1), (12, .8, .5)], "steel", 3.6, 4.0, wide=".92", tall=".82", ribs=.08)]
    for m, x, y in ((glassy[0], 290, -84), (glassy[1], 214, 176), (glassy[0], 520, -120), (glassy[1], 96, 176), (glassy[0], 420, 120)): stand(m, x, y, DEEP, 6)
    town.elevated(); pole = town.street_lamp(); bright = 0
    for i, (x, y, t) in enumerate([(40.6, 84 - i * 22, 0) for i in range(9)] + [(-24, 10, 0), (-50, 24, 180), (-14, -52, 90), (24, -88, 90), (-72, -40, 180), (-84, 44, 180)]):
        o = stand(pole if i in (3, 11) else dark_lamp(), x, y, DEEP + .1, t, 1, None, (dice.uniform(-5, 5), dice.uniform(-5, 5)) if i not in (3, 11) else (0, 0))
        if i in (3, 11): a = math.radians(t); lamp_light(x + 1.55 * math.cos(a), y + 1.55 * math.sin(a), DEEP + 6.3, 60, (1, .72, .42), .2)
    stand(town.castle(), -52, -128, DEEP, 0, 1.05, "middle"); statue(-1500, -2100, DEEP, 1.0)
    for i in range(3): stand(town.shed(150, 28), -146 - 78, 70 - i * 78, RIVER + .5, 0, (1, 1, .85), "middle" if i < 2 else "far")
    trees = [model("jacaranda_tree", "jacaranda_tree_LOD1", .95, .85, .47, .04), model("tree_small_02", "tree_small_02_LOD1", .9, .8, .46, .05)]; bush = [model("searsia_lucida", f"searsia_lucida_{k}_LOD1", .8, .9, .48, .04) for k in "abcd"]
    for x, y, q in ((-37, -39, 1.0), (-34, -42, .7)): stand(trees[1], x, y, .1, dice.uniform(0, 360), q)
    for i in range(26): stand(dice.choice(bush), 50 + dice.uniform(-4, 4), dice.uniform(-90, 90), DEEP + 6.5, dice.uniform(0, 360), dice.uniform(.6, 1.2))
    grass = [model("grass_medium_02", f"grass_medium_02_{k}", 1.0, 1.0, .53, .05) for k in "cde"]
    for cx, cy, r, n in ((-38, -38, 9, 260), (-70, 30, 9, 500), (30, -66, 6, 260), (-30, 60, 7, 260)):
        for _ in range(n): a, d = dice.uniform(0, 6.3), r * dice.random() ** .6; stand(dice.choice(grass), cx + d * math.cos(a), cy + d * math.sin(a), sea - .25, dice.uniform(0, 360), dice.uniform(3, 6))


def dark_lamp():
    if "dark_lamp" not in KEPT: town.PAINTS["lamp_out"] = lambda p: p.end("#20241f", .4); KEPT["dark_lamp"] = 1; old = KEPT.get("lamp"); KEPT["lamp"] = paint("lamp_out"); dark_lamp.mesh = town.street_lamp(); KEPT.pop("lamp"); KEPT.update({"lamp": old} if old else {})
    return dark_lamp.mesh


def overgrow(m, x, y, tall):
    """Trees and bushes on the ledges of a tower."""
    if math.hypot(x, y) > 420: return
    tree = model("jacaranda_tree", "jacaranda_tree_LOD1", .95, .85, .47, .04) if "overtree" not in KEPT else KEPT["overtree"]; KEPT["overtree"] = tree
    levels = sorted({round(v.co.z, 1) for v in m.vertices if v.co.z > 20}); flats = [p for p in m.polygons if p.normal.z > .95 and p.area > 60 and p.center.z > 20]
    for p in flats:
        pts = [m.vertices[i].co for i in p.vertices]; x0, x1 = min(q.x for q in pts), max(q.x for q in pts); y0, y1 = min(q.y for q in pts), max(q.y for q in pts)
        for _ in range(dice.randrange(2, 7)):
            e = dice.choice(((x0 + 1.5, None), (None, y0 + 1.5), (None, y1 - 1.5))); px = e[0] if e[0] is not None else dice.uniform(x0 + 1, x1 - 1); py = e[1] if e[1] is not None else dice.uniform(y0 + 1, y1 - 1); stand(tree, x + px, y + py, DEEP + p.center.z - .2, dice.uniform(0, 360), dice.uniform(.18, .42), layer_of(x, y))


PAINTS["old_brick"] = lambda p: old_wall(p)
def old_wall(p):
    n = p.noise(p.place, .1, 6); z = p.xyz(p.place)[2]; c = p.mix("#5c3a2f", "#4a4038", p.noise(p.place, .6, 5).step(.4, .7)); c = p.mix(c, "#38462a", (n + (1 - z.step(0, 18)) * .15).step(.5, .66)); return p.end(p.mix(c, "#1b201a", 1 - z.step(-1, 1.6)), .9, bump=p.noise(p.place, 3, 3), bump_by=.05)


def lamp_light(x, y, z, watts, tone, radius=.12):
    l = bpy.data.lights.new("lamp", "POINT"); l.energy = watts; l.color = tone; l.shadow_soft_size = radius; o = bpy.data.objects.new("lamp", l); bpy.context.scene.collection.objects.link(o); o.location = (x, y, z); o.visible_camera = False


# What passes by in each year: how to make it, its length and height in the picture, the way it heads
# and the way the chamber is from it (0 east, 90 north), and how high its waterline is. years.gd has the same sizes.
MOVERS = {"1609": (lambda: town.fluyt(True), 48, 34, 0, 90), "1664": (town.sloop, 28, 22, 90, 0), "1791": (lambda: town.merchantman(True), 52, 38, 180, 90), "1846": (town.steamboat, 66, 24, 270, 0), "1931": (town.train, 78, 4.6, 270, 180), "2091": (town.sloop, 22, 19, 0, 90)}


def mover(year, wide=1024):
    """The passing thing, seen from the side by the chamber."""
    make, long, tall, heads, seen = MOVERS[year]; scene = bpy.context.scene
    for o in list(scene.objects):
        if o.type == "MESH": bpy.data.objects.remove(o)
    if year == "2091":
        old = town.sloop; o = stand(old(), 0, 0, 0, heads, .95)
        for x, z in ((.8, 3.6), (-7.2, 2.6)): lamp_light(x, .3, z, 60, (1, .68, .36), .1); f = Form(); f.spun([(0, -.12), (.12, -.1), (.12, .12), (0, .16)], "lamp", 8); stand(f.made("lantern"), x, 0, z)
    else: o = stand(make(), 0, 0, 0, heads + {"1609": 24, "1791": -24}.get(year, 0))  # A little toward us, so the sails show.
    if year == "1931":
        for v in o.data.vertices: v.co.x -= 38
    a = math.radians(seen); side = Vector((math.cos(a), math.sin(a), 0)); eye = scene.camera; eye.data.type = "ORTHO"; eye.data.ortho_scale = long
    eye.location = side * 200 + Vector((0, 0, tall / 2)); eye.rotation_euler = (-side).to_track_quat("-Z", "Y").to_euler(); AIR["thick"] = 0
    haze_ = bpy.data.node_groups["Haze"]
    for n in haze_.nodes:
        if n.type == "MATH" and n.operation == "MULTIPLY" and abs(n.inputs[1].default_value - .95) < 1e-4: n.inputs[1].default_value = {"1609": .25, "1791": .15, "1846": .2}.get(year, .06) / .3
    if year not in ("1931", "2091"): AIR["clear"] = 1e6
    scene.render.film_transparent = True; scene.render.resolution_x = wide; scene.render.resolution_y = round(wide * tall / long / 4) * 4; scene.cycles.samples = 128; o.visible_camera = True
    for x in scene.objects: x.visible_camera = x.type == "MESH"
    scene.render.filepath = str(CACHE / f"out/{year}_mover.exr"); bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    import time
    options = dict(a[2:].split("=") for a in sys.argv[1:] if a.startswith("--")); year = sys.argv[1]
    began = time.time(); dice.seed(int(year)); globals()["y" + year]()
    print("BUILT", round(time.time() - began), "s", len(bpy.context.scene.objects), "objects", flush=True)
    edges(year)
    if options.get("layers") == "edges": sys.exit()
    if options.get("layers") == "mover": mover(year); sys.exit()
    render(year, float(options.get("size", 1)), options.get("layers", ",".join(LAYERS)).split(",")); print("DONE", round(time.time() - began), "s")
