"""What stands in the waterworks and the footings: furniture, signs, papers and the
places of everything that does something. define() makes the props, fill() places them."""
from basement_kit import *

IRON = "#2b3131 r0.5 m0.35"


def define(g):
    add, scripted, b, s, cyl, sph, lathe, tube, model, hit = (g[n] for n in ("add", "scripted", "b", "s", "cyl", "sph", "lathe", "tube", "model", "hit"))
    WOOD, STONE, VAULT, ROCK = "deep_wood_own", "deep_ashlar", "deep_vault", "deep_rock"
    for name in ("waters", "boat", "sluice", "mooring", "matches", "lantern", "engine", "pebbles", "echo", "thing", "bell", "sounding", "fishing", "chalk", "bottle", "patch", "coin_well", "dig", "kit", "table", "cornerstone", "map", "sign"):
        scripted(name, name)
    seat = lambda x, y, z, yaw=0, w=.6: {"at": [x, y, z], "yaw": yaw, "size": [w, 1.0, .6]}
    add("deep_bench", [s(1.7, .06, .36, 0, .4, 0, WOOD), s(.09, .4, .32, -.7, 0, 0, STONE), s(.09, .4, .32, .7, 0, 0, STONE)], merge=True, seats=[seat(-.42, .46, 0, w=.8), seat(.42, .46, 0, w=.8)])
    add("deep_stool", models=[model("wooden_stool_01")], seats=[seat(0, .44, 0)])
    add("deep_barrel", [hit(.62, .87, .62, 0, 0, 0)], [model("wine_barrel_01")])
    add("deep_crate", [hit(.8, .34, .4, 0, 0, 0)], [model("wooden_crate_01")])
    add("deep_bucket", models=[model("wooden_bucket_01")])
    add("deep_shelf", [hit(1.38, 2.06, .5, 0, 0, 0)], [model("wooden_bookshelf_worn")])
    add("deep_rocker", [hit(.6, .4, .6, 0, 0, 0)], [model("Rockingchair_01", 0, -.1, 0)], seats=[seat(0, .45, .02)])
    add("deep_stove", [hit(.6, .86, .6, 0, 0, 0), cyl(.13, 2.2, 0, .8, -.18, IRON), b(.8, .05, .8, 0, 0, 0, STONE)], [model("barrel_stove", 0, .04)])
    add("deep_desk", [s(1.5, .05, .7, 0, .72, 0, WOOD), s(.06, .72, .6, -.68, 0, 0, WOOD), s(.06, .72, .6, .68, 0, 0, WOOD), b(1.3, .14, .03, 0, .58, .3, WOOD), b(.4, .02, .02, 0, .64, .32, "#7d6a45 r0.38 m0.7"),
        lathe([[0, 0], [.03, 0], [.035, .04], [.015, .05], [.015, .06]], .55, .77, -.15, "#1a2430 r0.2", 12), b(.2, .03, .27, -.52, .77, -.1, "#5a2a22 r0.7"), b(.19, .025, .26, -.51, .8, -.1, "#2f4a3c r0.7", turn=[0, 12, 0])], merge=True)
    add("deep_bed", [s(.95, .34, 2.0, 0, 0, 0, WOOD), b(.9, .12, 1.94, 0, .34, 0, "#8d8570 r0.98", .04), b(.92, .05, 1.3, 0, .45, .3, "#4a2f2a r0.98", .02), b(.6, .1, .36, 0, .45, -.74, "#b9b09a r0.98", .045), s(.95, .8, .06, 0, 0, -1.0, WOOD)], merge=True, seats=[seat(.1, .5, .2, 90, 1.6)])
    add("deep_rug", [b(2.0, .012, 1.4, 0, 0, 0, "#5a2c26 r1"), b(1.7, .014, 1.1, 0, 0, 0, "#79523a r1"), b(1.4, .016, .8, 0, 0, 0, "#3a3f3a r1")], merge=True)
    add("deep_oilskins", [b(1.2, .1, .03, 0, 0, .015, WOOD), *[tube([[x, .04, .03], [x, .02, .1], [x, .06, .12]], .008, IRON, sides=5) for x in (-.45, -.15, .15, .45)],
        lathe([[.2, 0], [.17, .5], [.13, .85], [.04, .98]], -.45, -1.0, .14, "#5b4a22 r0.45", 10), lathe([[.18, 0], [.15, .5], [.12, .8], [.04, .92]], .15, -.94, .14, "#23282a r0.5", 10), lathe([[.17, 0], [.09, .07], [.08, .13], [0, .14]], .45, -.12, .13, "#5b4a22 r0.45", 12)], merge=True)
    add("deep_rope", [tube([[math.cos(math.tau * i / 14) * (.26 - (i // 14) * .02), .025 + (i // 14) * .045, math.sin(math.tau * i / 14) * (.26 - (i // 14) * .02)] for i in range(71)], .022, "#7d6a48 r0.95", sides=6)], merge=True)
    add("deep_oars", [b(2.6, .06, .05, 0, .5, .03, WOOD), b(2.6, .06, .05, 0, 0, .03, WOOD), *[tube([[-1.4, .2 + i * .14, .1], [1.0, .24 + i * .14, .1]], .02, WOOD, sides=8) for i in range(3)], *[b(.55, .13, .015, 1.25, .18 + i * .14, .1, WOOD) for i in range(3)]], merge=True)
    add("deep_workbench", [s(2.2, .09, .75, 0, .78, 0, WOOD), *[s(.1, .78, .1, x, 0, z, WOOD) for x in (-1, 1) for z in (-.3, .3)], b(1.9, .04, .6, 0, .22, 0, WOOD), b(.5, .06, .09, -.6, .87, .1, "#5a4028 r0.7", turn=[0, 20, 0]), cyl(.05, .3, .2, .87, -.1, "#8a6a40 r0.8", turn=[0, 0, 90]), b(.1, .12, .12, .36, .84, -.1, "#6a4a2c r0.8"),
        sph(.24, .1, .2, .75, .87, .05, "#a08a5c r1", 9), b(.35, .28, .3, -.4, .26, 0, "#5a4028 r0.8")], [model("bench_vice_01", .95, .87, .2)], merge=True)
    add("deep_truss", [b(17, .22, .2, 0, 3.7, 0, WOOD), b(.2, 1.0, .2, 0, 3.7, 0, WOOD), b(6.2, .16, .16, -4.2, 4.0, 0, WOOD, turn=[0, 0, 12]), b(6.2, .16, .16, 4.2, 4.0, 0, WOOD, turn=[0, 0, -12])], merge=True)
    add("deep_oil_shelf", [*[s(2.4, .04, .42, 0, .35 + i * .55, 0, WOOD) for i in range(4)], *[b(.06, 2.1, .42, x, 0, 0, WOOD) for x in (-1.2, 0, 1.2)],
        *[lathe([[0, 0], [.07, 0], [.09, .05], [.07, .1], [.04, .12], [.055, .2], [.035, .32], [.03, .32]], -1.0 + i * .27, .39 + r * .55, 0, "#7d6a45 r0.38 m0.7" if (i + r) % 3 else "#3a4a44 r0.4 m0.5", 10) for r in range(3) for i in range(8) if (i * 5 + r * 3) % 7 != 0 and i != 4]], merge=True)
    add("deep_cask", [cyl(.5, 1.0, 0, .3, 0, WOOD, turn=[90, 0, 0]), *[cyl(.52, .05, 0, .775, z, IRON, turn=[90, 0, 0]) for z in (-.38, -.15, .15, .38)], s(.6, .3, .12, 0, 0, -.3, WOOD), s(.6, .3, .12, 0, 0, .3, WOOD), tube([[0, .42, .5], [0, .42, .6], [0, .36, .6]], .016, "#7d6a45 r0.38 m0.7"), hit(.55, .8, 1.0, 0, 0, 0)], merge=True)
    # Fallen vault: broken stone and brick from wall to wall.
    chunk = lambda i, w, d, h: (((i * 73) % 100 / 100 - .5) * w, ((i * 37) % 100 / 100 - .5) * d, h)
    rubble = []
    for i in range(64):
        x, z, _ = chunk(i, 4.6, 3.2, 0); top = 2.0 * math.exp(-(z + .6) ** 2 * .5) * (1 - (x / 3.4) ** 2 * .5); r = .42 + (i * 29 % 10) * .05
        rubble.append({**b(r * 1.5, r * .8, r, x, max(0, top * ((i * 17) % 10 / 10) - .15), z, "deep_brick" if i % 3 else STONE), "turn": [i * 31 % 60 - 30, i * 67 % 360, i * 43 % 60 - 30]})
    rubble += [{**b(.24, .11, .36, *(lambda c: (c[0], .02 + (i % 4) * .05, c[1] + .4))(chunk(i + 90, 5.4, 4.2, 0)), "deep_brick"), "turn": [0, i * 53 % 180, i * 7 % 20]} for i in range(44)]
    add("deep_rubble", rubble + [hit(4.6, 1.9, 1.8, 0, 0, -.6), hit(4.0, .8, 1.0, 0, 0, .8), b(.22, .22, 3.0, .6, 1.1, .2, WOOD, turn=[35, 20, 0]), b(.2, .2, 2.6, -1.2, .8, .3, WOOD, turn=[-28, -30, 10])], merge=True)
    add("deep_boulders", [{**sph(1.3, .8, 1.0, 0, -.1, 0, ROCK, 7), "turn": [5, 20, 8]}, {**sph(.8, .6, .9, .8, -.1, .3, ROCK, 6), "turn": [0, 80, 14]}, {**sph(.5, .35, .5, -.7, -.05, .5, ROCK, 6)}, hit(1.2, .6, .9, 0, 0, 0)], merge=True)
    # Lying on the bed of the canals
    add("deep_sunk_wheel", [tube([[math.cos(a) * .55, .05 + .04 * math.sin(a), math.sin(a) * .55] for a in [math.tau * i / 24 for i in range(25)]], .035, WOOD), *[b(1.05, .04, .05, 0, .04, 0, WOOD, turn=[0, i * 30, 0]) for i in range(6)], cyl(.18, .14, 0, 0, 0, WOOD)], merge=True)
    add("deep_sunk_anchor", [b(.09, .09, 1.5, 0, .1, 0, IRON), tube([[-.5, .1, .45], [-.32, .1, .7], [0, .1, .78], [.32, .1, .7], [.5, .1, .45]], .05, IRON), b(.8, .07, .07, 0, .12, -.55, IRON), tube([[math.cos(a) * .12, .1, -.85 + math.sin(a) * .12] for a in [math.tau * i / 12 for i in range(13)]], .02, IRON)], merge=True)
    add("deep_sunk_clock", [cyl(1.1, .07, 0, .03, 0, "#cfc8b2 r0.5", turn=[6, 0, 4]), *[b(.03, .02, .14, math.sin(a) * .42, .095 + .042 * math.cos(a) * -.42 * 2.4 * .1, math.cos(a) * .42, "#1c1a18 r0.6", turn=[0, math.degrees(a), 0]) for a in [math.tau * i / 12 for i in range(12)]], b(.04, .025, .34, .06, .1, .14, IRON, turn=[0, 24, 0]), b(.03, .025, .42, -.1, .1, .14, IRON, turn=[0, -35, 0])], merge=True)
    add("deep_sunk_plates", [lathe([[0, 0], [.07, .005], [.13, .025], [.13, .03], [.07, .012], [0, .008]], x, .01, z, "#cdc8ba r0.25", 14, turn=[x * 40, 0, z * 50]) for x, z in ((0, 0), (.3, .2), (-.25, .3), (.1, -.35), (-.4, -.1), (.5, -.2))], merge=True)
    add("deep_chains", [tube([[0, 1.6, .05], [0, .1, .07]], .02, IRON), tube([[.18, 1.6, .05], [.18, .5, .07]], .02, IRON), b(.5, .08, .06, .08, 1.6, .03, IRON), tube([[-.12, 1.6, .06], [-.05, .7, .1], [.05, .45, .12], [.18, .5, .07]], .016, "#54493c r0.6 m0.6")], merge=True)
    # Streets on top of streets, in the side of the dig
    layers = [("#2a2a2b r0.9", .22), ("deep_flags", .3), ("#5d4a34 r1", .28), ("deep_wood", .16), ("#3f3022 r1", .34), ("#b0a68f r0.95", .2), ("#4b3a2a r1", .4), ("#6b5a40 r1", .22), ("#241d17 r1", .58)]
    parts, y = [], 2.75
    for mat, h in layers:
        y -= h; parts.append(b(5.6, h + .004, .16 + (int(h * 100) % 5) * .012, 0, y, .02, mat))
    parts += [sph(.1, .03, .07, -2.6 + i * .24, 1.31 + (i % 3) * .05, .11, "#d5cfbf r0.5", 7) for i in range(22)] + [hit(5.6, 2.7, .2, 0, 0, 0)]
    add("deep_strata", parts, merge=True)
    add("deep_finds_bench", [s(2.0, .05, .8, 0, .78, 0, WOOD), *[s(.08, .78, .08, x, 0, z, WOOD) for x in (-.9, .9) for z in (-.32, .32)], b(1.8, .04, .7, 0, .3, 0, WOOD), b(.4, .2, .3, -.5, .34, 0, "#7d6a48 r0.95"), b(.3, .16, .3, .3, .34, .05, "#6d5a40 r0.95")], merge=True)
    add("deep_barrow", [b(.6, .05, .8, 0, .34, 0, WOOD), *[b(.04, .28, .8, x, .36, 0, WOOD, turn=[0, 0, a]) for x, a in ((-.33, 12), (.33, -12))], b(.6, .28, .04, 0, .36, -.4, WOOD), *[b(.05, .05, 1.7, x, .3, .25, WOOD) for x in (-.24, .24)], tube([[0, .2 + .2 * math.cos(a), -.62 + .2 * math.sin(a)] for a in [math.tau * i / 16 for i in range(17)]], .025, IRON), *[b(.05, .34, .05, x, 0, .45, WOOD) for x in (-.24, .24)], {**sph(.5, .3, .6, 0, .36, 0, "deep_earth", 9)}, hit(.6, .6, 1.4, 0, 0, .1)], [model("rusted_spade_01", .5, .55, .3, 0, turn=[12, 0, 0])], merge=True)
    add("deep_lintel_stone", [s(1.6, .45, .5, 0, 0, 0, STONE), s(.5, .45, .5, 1.3, 0, .2, STONE), b(1.1, .4, .5, .2, .45, .02, STONE)], merge=True)


    plate = lambda x, z, c="#cdc8ba r0.3": lathe([[0, 0], [.07, .005], [.12, .022], [.12, .028], [.07, .012], [0, .008]], x, .77, z, c, 16)
    cup = lambda x, z: lathe([[0, 0], [.03, 0], [.042, .07], [.037, .07], [.027, .008], [0, .008]], x, .77, z, "#b9b7a6 r0.3", 14)
    add("deep_table_laid", [s(1.7, .05, .95, 0, .72, 0, WOOD), *[s(.08, .72, .08, x, 0, z, WOOD) for x in (-.75, .75) for z in (-.38, .38)], b(1.5, .1, .03, 0, .62, .4, WOOD), plate(-.4, .2), plate(.4, -.2), cup(-.15, .28), cup(.15, -.28), cup(.62, .25), lathe([[0, 0], [.09, 0], [.1, .08], [.06, .15], [.02, .17], [.02, .19]], 0, .77, 0, "#2f4550 r0.25", 16),
        b(.26, .1, .13, -.62, .77, -.2, "#8a5a34 r0.95", .04), b(.4, .02, .2, -.62, .765, -.2, WOOD)], merge=True)
    add("deep_dresser", [s(1.6, .85, .48, 0, 0, 0, WOOD), b(1.66, .04, .52, 0, .85, 0, WOOD), s(1.6, 1.15, .04, 0, .89, -.2, WOOD), *[b(1.56, .03, .24, 0, .89 + h, -.08, WOOD) for h in (.38, .74, 1.1)], *[b(.04, 1.15, .26, x, .89, -.08, WOOD) for x in (-.78, .78)],
        *[b(.48, .7, .02, x, .08, .245, "deep_wood") for x in (-.52, 0, .52)], *[sph(.02, .02, .02, x + .18, .45, .27, IRON, 8) for x in (-.52, 0, .52)],
        *[lathe([[0, 0], [.07, .004], [.12, .02], [.12, .026], [0, .008]], -.6 + i * .24, 1.42 + r * .36, -.13, "#cdc8ba r0.3" if i != 3 or r else "#4a6a78 r0.3", 16, turn=[76, 0, 0]) for r in range(2) for i in range(6)], *[lathe([[0, 0], [.03, 0], [.042, .07], [.037, .07], [0, .01]], -.5 + i * .2, .89, .05, "#b9b7a6 r0.3", 12) for i in range(3)],
        lathe([[0, 0], [.1, 0], [.12, .12], [.07, .2], [.05, .22]], .45, .89, .02, "#5a4632 r0.4", 14)], merge=True)
    ring_ = lambda n, r, y, z=0: [[math.cos(math.tau * i / n) * r, y, z + math.sin(math.tau * i / n) * r] for i in range(n + 1)]
    pipe = [cyl(.42, 4.0, 0, .62 - 2.0, 0, IRON, turn=[0, 0, 90]), cyl(.56, .07, -1.96, .62 - .035, 0, IRON, turn=[0, 0, 90]), cyl(.56, .07, 1.96, .62 - .035, 0, IRON, turn=[0, 0, 90]), s(.3, .42, .6, -1.2, 0, 0, STONE), s(.3, .42, .6, 1.2, 0, 0, STONE), *[{**cyl(.03, .16, x, .62 + math.sin(a) * .245 - .08, math.cos(a) * .245, "#6d6f68 r0.4 m0.7"), "turn": [0, 0, 90]} for x in (-1.96, 1.96) for a in [math.tau * i / 8 for i in range(8)]]]
    add("deep_main_pipe", pipe, merge=True)
    add("deep_pipe_bend", [cyl(.42, 3.2, 0, 0, 0, IRON), cyl(.56, .08, 0, .9, 0, IRON), cyl(.56, .08, 0, 2.4, 0, IRON), sph(.44, .44, .44, 0, .4, 0, IRON, 16), {**cyl(.42, .8, 0, .22, 0, IRON), "turn": [0, 0, 90]}, cyl(.62, .1, 0, 0, 0, STONE)], merge=True)
    add("deep_coal_heap", [s(.12, 1.0, 2.4, -1.3, 0, 0, WOOD), s(.12, 1.0, 2.4, 1.3, 0, 0, WOOD), s(2.6, 1.0, .12, 0, 0, -1.2, WOOD), *[{**b(.3 + (i * 7 % 5) * .07, .24, .3, ((i * 61) % 100 / 100 - .5) * 2.2, max(0, .8 * (1 - ((i * 37) % 100 / 100)) * ((i * 23 % 10) / 10)), ((i * 37) % 100 / 100 - .45) * 2.2, "#121314 r0.42"), "turn": [i * 41 % 60, i * 77 % 360, i * 19 % 60]} for i in range(70)], hit(2.4, .7, 1.4, 0, 0, -.5)], merge=True)
    # A boat only just begun: a keel and ribs on blocks.
    ribs = [b(3.6, .12, .09, 0, .45, 0, WOOD), *[s(.3, .45, .3, x, 0, 0, WOOD) for x in (-1.3, 0, 1.3)]]
    for i in range(9):
        w = .62 * (1 - (abs(i - 4) / 4.6) ** 2.4); x = -1.6 + i * .4
        ribs.append(tube([[x, 1.08, -w], [x, .8, -w * .92], [x, .6, -w * .55], [x, .55, 0], [x, .6, w * .55], [x, .8, w * .92], [x, 1.08, w]], .025, WOOD, sides=6))
    ribs += [tube([[-1.6, 1.08, .3 * k], [-.8, 1.08, .57 * k], [0, 1.08, .62 * k], [.8, 1.08, .57 * k], [1.6, 1.08, .3 * k], [1.95, 1.12, 0]], .028, WOOD, sides=6) for k in (-1, 1)] + [tube([[1.75, .5, 0], [1.9, .7, 0], [1.96, 1.15, 0]], .05, WOOD, sides=6), hit(3.7, 1.1, 1.0, 0, 0, 0)]
    add("deep_ribs", ribs, merge=True)
    add("deep_planks", [*[b(3.4, .05, .24, (i % 3) * .06, .1 + i // 4 * .055, -.4 + (i % 4) * .26, WOOD) for i in range(12)], *[s(.1, .1, 1.1, x, 0, 0, WOOD) for x in (-1.3, 1.3)]], merge=True)
    add("deep_sail", [tube([[-1.6, 0, .08], [1.6, .05, .08]], .035, WOOD, sides=8), *[b(3.0, .13, .16 - i * .02, 0, -.12 - i * .1, .08, "#8d8468 r0.98", .05) for i in range(3)], *[tube([[x, .06, .03], [x, .06, .16], [x, -.36, .17], [x, -.36, .02]], .01, "#7d6a48 r0.95", sides=5) for x in (-1.1, -.3, .5, 1.2)]], merge=True)


SIGNS = [("quay_a", 7.86, 6.2, -90, "LODGE  ↓  bridge\nBOATS  →\nCISTERN  ←\nPUMPS  →"), ("long_a", 38.2, 8.56, 0, "CISTERN  ←\nFAR STAIR  ←"), ("long_b", 30.4, 15.44, 180, "LOCK No. 1  →\nSUMP  ←"), ("pumps", -28.4, 8.56, 0, "PUMPS"),
         ("mid", -14.96, -7.6, -90, "PASSAGE →\nto CISTERN"), ("north", -23.8, -18.96, 180, "PUMPS"), ("well", -5.1, -11.84, 0, "OLD CELLARS\nmind the stair"), ("lodge", -8.0, 18.24, 180, "KEEPER"), ("boat", 4.0, 15.44, 180, "BOATHOUSE"),
         ("sump", 44.4, 15.44, 180, "SUMP  →"), ("cistern", 38.0, 4.24, 180, "QUAY  ←"), ("passage", 19.6, -9.36, 180, "LODGE and QUAY\nstraight on, left, left")]
DOCS = {
    "log": {"name": "keeper's log", "style": "letter", "size": [.24, .31], "pages": [
        [{"title": "Log of the Waterworks"}, {"small": "E. Hale, keeper"}, {"line": True}, {"text": "Mar. 3. Level good. Trimmed sixty lamps. Greased Sluice No. 2."}, {"text": "Mar. 9. The lights went out in the whole city, they say. Nothing changed here. Oil doesn't know about it."}, {"text": "Mar. 10. Lamps trimmed. Sixty-one."}],
        [{"text": "Apr. 2. Sounded the cistern. Nine fathoms."}, {"text": "Apr. 3. Sounded it again, to be sure. Thirty-one."}, {"text": "Apr. 4. I have stopped sounding it before supper."}, {"text": "Apr. 20. Rang the diver's bell to test the chain. Something moved over to look."}],
        [{"text": "June 1. The low arch is open again. I didn't clear it. The pool behind it is where it was."}, {"text": "June 6. A girl from upstairs came for the lamp count. Gave her tea. Signed the sheet Ivy. There is no upstairs yet."}, {"text": "June 7. Went down to the old footings with a tape. Forty by thirty. Of course it is."}]]},
    "rules": {"name": "rules for boats", "style": "plaque", "size": [.42, .5], "pages": [[{"title": "Boats", "center": True}, {"line": True}, {"text": "Ring at any landing and the boat will come. Don't watch for it."}, {"text": "Duck at the low arch."}, {"text": "One pull on the chain works the lock."}, {"text": "Leave the lamp on the bow lit. It is not for you."}]]},
    "lamps": {"name": "lamp list", "style": "note", "size": [.2, .26], "pages": [[{"hand": "Lamps still out:"}, {"hand": "quay 1, porch 1, boathouse 1"}, {"hand": "west cut 1, passage 1"}, {"hand": "cistern 2, sump 1, pool 1"}, {"hand": "cellars 3"}, {"hand": "They stay lit once they know you."}]]},
    "fallen": {"name": "chalked notice", "style": "plaque", "size": [.5, .34], "pages": [[{"title": "Fell in, 1851"}, {"text": "Nobody was in it. We counted twice, and got one more each time."}]]},
    "patch": {"name": "boat builder's note", "style": "note", "size": [.2, .24], "pages": [[{"hand": "Scrape. Oakum. Pitch, HOT. In that order."}, {"hand": "Don't paint over the name again. It comes back."}]]},
    "digger": {"name": "field notebook", "style": "letter", "size": [.2, .27], "pages": [
        [{"title": "Trench 4"}, {"text": "Street under street under street. Asphalt, cobble, plank, oyster shell, clay. Then walls."}, {"text": "Three buildings, one inside another. Each older than the one round it. That is the wrong way about."}],
        [{"text": "All of them leave a gap in the same place. 2.2 by 2.2. No stair, no ladder. A shaft, with nothing to go up it."}, {"text": "Finds: pipe, shell, shoe, comb, bottle. And a steel button from the lowest layer of all. I have written the label three times."}],
        [{"text": "Six dated stones. Tower, second ring, brick, dry wall, piles. The sixth can't be right."}, {"text": "R. says that if you clean them all, you hear it move."}]]},
    "glass": {"name": "brass plate", "style": "plaque", "size": [.4, .26], "pages": [[{"title": "Inspection Glass"}, {"text": "For looking at the footings of the columns. If it is looking back, come up and have some tea."}]]},
    "last": {"name": "last page", "style": "letter", "size": [.2, .27], "pages": [[{"text": "I measured it by candle. Forty by thirty, windows and all. The doorway is where the doorway is."}, {"text": "We didn't build down to it. I think it has been building up."}]]},
    **{f"bottle_{i + 1}": {"name": "note from a bottle", "style": "note", "size": [.16, .12], "pages": [[{"hand": t}]]} for i, t in enumerate(["If found, please return to the river. It misses this.", "Day 1. Rowed around. Back at the quay by four. Day 1. Rowed around.", "The lamps are counted at night. Not by me.", "Gone up to see about the noise. Back before you read this.", "It only wants to know what we are building."])},
}


def fill(g):
    put, lights, on, R, on = g["put"], g["lights"], g["on"], g["R"], g["on"]
    wat = -.35
    put("waters", "deep_waters", 0, 0); g["props"].insert(0, g["props"].pop())
    put("boat", "deep_boat", 4.6, 10.9, 90, wat)
    put("sluice", "deep_sluice", -18.2, -8); put("thing", "deep_thing", 36.5, -10.8)
    put("engine", "deep_engine", -30.6, -5.2)
    put("fishing", "deep_fishing", -10.4, 14.12); put("fishing_far", "deep_fishing", 26.6, 32.12, 0, -2)
    put("pebbles", "deep_pebbles", 21.2, -7.4, 90); put("pebbles_sump", "deep_pebbles", 46.9, 30.6, -90, -2)
    put("echo", "deep_echo", 20.66, -13.1, 90); put("sounding", "deep_sounding", 36.2, -24.5, 180)
    put("bell", "deep_bell", 37.75, -12.05, 0, .31)
    put("patch", "deep_patch", 15.4, 25.2); put("coin_well", "deep_coin_well", -3.2, 12.4, 0, 0, 0)
    for i, (f, x, z) in enumerate([("pipe", -37.6, -6.6), ("shell", -34.4, -6.9), ("shoe", -31.4, -6.4), ("comb", -38.8, -2.2), ("bottle", -35.4, -2.9), ("button", -31.6, -2.2)]): put(f"dig_{f}", "deep_dig", x, z, 0, 0, 0, find=f)
    put("finds_bench", "deep_finds_bench", -27.6, -7.6, 0, 0, 0); put("finds", "deep_table", -27.6, -7.6, 0, .83, 0); put("kit", "deep_kit", -26.75, -7.4, 0, .83, 0)
    put("doc_digger", "document", -28.42, -7.35, 8, .84, 0, text="basement_deep/digger")
    for y_, x, z, yaw, text, mat in [("1931", 3.6, 1.58, 0, "TOWER COMPANY", "deep_dressed"), ("1664", -8.4, 5.82, 0, "for the well\nand the way up", "deep_dressed"), ("1791", 9.6, 9.52, 0, "raised on\nwhat was here", "deep_dressed"), ("1846", 14.5, -14.43, 0, "Hale & Daughter", "deep_dressed"), ("1609", -24.2, 21.72, 180, "they were\nhere before us", "deep_wood_own"), ("2091", 19.68, 20.0, -90, "for whoever\ndigs next", "deep_dressed")]:
        put(f"stone_{y_}", "deep_cornerstone", x, z, yaw, 0, 0, year=y_, text=text, material=mat)
    for i, (x, z, yaw, st, y) in enumerate([(-14.94, -6.4, -90, 1, 1.35), (-10.3, -12.14, 180, 1, 1.35), (-39.34, -6, 90, 1, 1.35), (.84, 21, -90, 1, 1.35), (3.16, 24, 90, 1, 1.35), (20.66, -2, 90, 1, 1.35), (-26.16, .5, -90, 0, 1.35), (2.84, -17.9, -90, 0, 1.35), (47.84, 25.4, -90, 1, -.65)]): put(f"matches_{i}", "deep_matches", x, z, yaw, y, st)
    put("chalk", "deep_chalk", -10.9, -18.35, 0, .94); put("chalk_low", "deep_chalk", -35.0, 5.4, 0, .02, 0)
    for n, x, z, hung, st, y in [("quay", 6.9, 7.6, False, 1, 0), ("porch", -11.3, 16.2, False, 1, 0), ("boathouse", 4.0, 26.9, False, 1, 0), ("west", -42.4, -16.9, False, 1, 0), ("passage", 5.4, -10.6, True, 1, 0), ("cistern", 51.8, -11, False, 1, 0), ("cistern_s", 34.4, 3.9, False, 1, 0),
                                 ("sump", 23, 33.4, False, 1, -2), ("pool", -32, 32.2, False, 1, 0), ("ring", -10, -8, False, 0, 0), ("piles", -34.9, 16, False, 0, 0), ("last", 12.7, 20.4, False, 0, 0)]:
        put(f"lantern_{n}", "deep_lantern", x, z, 0, y, st, hung=hung)
    for i, (x, z, y) in enumerate([(-22.6, 13.2, wat), (14.2, -23.3, wat), (-45.9, -9.4, wat), (31, 24.6, wat - 2), (-37.8, 20.4, wat)]): put(f"bottle_{i + 1}", "deep_bottle", x, z, 0, y, note=f"bottle_{i + 1}")
    for n, x, z, yaw, text in SIGNS: put(f"sign_{n}", "deep_sign", x, z, yaw, 2.05 if n not in ("passage", "well") else 1.7, text=text)
    put("sign_old", "deep_sign", 0, 4.72, 180, 1.75, 0, text="OLD FOOTINGS\nolder the farther in", high=.13); put("sign_old_bench", "deep_bench", 0, 4.45, 180, 0, 0)
    lamp_ = g["lamp"]; lamp_("old_sign", 1.5, 4.72, 180, 1.8, .4, 6, 0)
    # Lodge
    put("map", "deep_map", -11.84, 22.6, 90, 1.55); put("lodge_desk", "deep_desk", -2.5, 19.2, 180); put("lodge_stool", "deep_stool", -2.5, 20.1, 180)
    put("doc_log", "document", -2.45, 19.22, 180, .78, text="basement_deep/log")
    put("lodge_stove", "deep_stove", .3, 23.6, -90); put("lodge_rocker", "deep_rocker", -1.6, 23.9, 70); put("lodge_rug", "deep_rug", -3.2, 23.6)
    put("lodge_bed", "deep_bed", -11.3, 25.7, 0); put("lodge_shelf", "deep_shelf", -5.4, 26.6, 180); put("lodge_coats", "deep_oilskins", -7.34, 18.56, 0, 1.75); put("lodge_barrel", "deep_barrel", .5, 26.4)
    put("lodge_table", "deep_table_laid", -7.2, 22.6, 20); put("lodge_chair_a", "deep_stool", -7.7, 23.6, 200); put("lodge_chair_b", "deep_stool", -6.7, 21.6, 20); put("lodge_dresser", "deep_dresser", .68, 20.6, -90)
    put("lodge_chest", "deep_crate", -11.4, 23.9, 90); put("lodge_lamp_oars", "deep_oars", -8.8, 26.84, 180, 1.2)
    put("lodge_crate", "deep_crate", -8.6, 26.5, 180); put("lodge_bucket", "deep_bucket", .4, 22.7)
    put("porch_bench", "deep_bench", -9.6, 18.0, 180); put("porch_stool", "deep_stool", -11.3, 14.9, 90); put("porch_bucket", "deep_bucket", -9.3, 14.9)
    put("doc_rules", "document", 2.65, 1.42, 0, 1.55, text="basement_deep/rules", standing=True, fixed=True)
    put("quay_bench", "deep_bench", 5.6, 1.75); put("quay_bench_b", "deep_bench", -7.7, 5.2, 90); put("quay_crates", "deep_crate", 7.4, 3.6, 90); put("quay_barrel", "deep_barrel", 7.5, 2.4); put("quay_rope", "deep_rope", -7.2, 7.4)
    put("torch_quay", "basement_torch", 1.6, 1.42, 0, 1.4); put("torch_far", "basement_torch", 34, -29.86, 0, 1.4); put("torch_foot", "basement_torch", -8.84, -17.9, 90, 1.4, 0)
    put("emergency_quay", "basement_emergency", -2.6, 1.42, 0, 2.5); put("emergency_far", "basement_emergency", 40.2, -29.86, 0, 2.5)
    # Boathouse
    put("bench_tools", "deep_workbench", 3.65, 19.2, 90); put("doc_patch", "document", 3.5, 19.9, 70, .875, text="basement_deep/patch"); put("oars_a", "deep_oars", 19.84, 19.4, -90, 1.1); put("oars_b", "deep_oars", 7, 27.84, 180, 1.1)
    for i, (k, x, z, yaw) in enumerate([("deep_barrel", 19.4, 27.4, 0), ("deep_barrel", 18.6, 27.5, 40), ("deep_crate", 19.3, 22.4, 80), ("deep_rope", 8.2, 24, 0), ("deep_bucket", 13.2, 23.6, 0), ("deep_stool", 13.6, 26.8, 160), ("deep_barrel", 3.6, 27.4, 0), ("deep_cask", 6.2, 27.2, 180)]): put(f"boathouse_{i}", k, x, z, yaw)
    put("frame", "deep_ribs", 6.2, 22.4, 80); put("planks", "deep_planks", 17.7, 17.6, 0); put("sail", "deep_sail", 14.8, 27.84, 180, 2.4); put("sail_b", "deep_sail", 3.16, 24.4, 90, 2.4)
    for i, z in enumerate((-12.4, -8.4, -4.4)): put(f"main_{i}", "deep_main_pipe", -38.75, z, 90)
    put("main_up", "deep_pipe_bend", -38.75, -14.45, 90)
    put("coal", "deep_coal_heap", -24.2, -12.0, -90)
    # Pump hall, lamp store, tunnels
    for i, (k, x, z, yaw) in enumerate([("deep_bench", -22.5, -9, -90), ("deep_bench", -22.5, 1.5, -90), ("deep_barrel", -37.4, -14.4, 0), ("deep_cask", -23, -14.2, 0), ("deep_workbench", -34, -14.4, 0), ("deep_crate", -31.6, -14.5, 0), ("deep_stool", -33.2, -13.5, 200), ("deep_chains", -28.6, -14.84, 0), ("deep_bucket", -37.9, -8.5, 0)]): put(f"pumps_{i}", k, x, z, yaw)
    put("store_shelf", "deep_oil_shelf", -14.45, -15.4, 90); put("store_shelf_b", "deep_oil_shelf", -11.9, -18.5, 0); put("store_cask", "deep_cask", -9.6, -17.6, -90); put("store_cask_b", "deep_cask", -9.6, -16.4, -90); put("doc_lamps", "document", -13.3, -12.16, 180, 1.5, text="basement_deep/lamps", standing=True)
    put("fallen_rubble", "deep_rubble", 10.5, -17.6, 0); put("fallen_rubble_b", "deep_rubble", 15.6, -15.6, 80); put("fallen_boulders", "deep_boulders", 6.2, -17.4, 30); put("doc_fallen", "document", 6.6, -12.16, 180, 1.5, text="basement_deep/fallen", standing=True, fixed=True)
    lights.append(on(1, Lt("light_behind", 10.4, -18.75, .9, (.1, .1), .5, 4, "#ffcb94", panel=False))[0])
    put("fallen_seat", "deep_lintel_stone", 6.0, -13.8, 10)
    # Along the water
    for i, (k, x, z, yaw) in enumerate([("deep_barrel", 13.6, 8.95, 0), ("deep_crate", 27.6, 8.8, 0), ("deep_rope", 28.6, 8.95, 0), ("deep_bench", 51.2, 12, -90), ("deep_chains", -35.9, 8.56, 0), ("deep_chains", 24.5, 8.56, 0), ("deep_barrel", -42.2, 2.4, 0), ("deep_crate", -42.1, -7.4, 90), ("deep_bench", 1.2, -19.1, 180), ("deep_rope", -12.4, -19.3, 0), ("deep_barrel", 12.8, -19.3, 0),
                                       ("deep_bench", 20.95, -17.2, 90), ("deep_bench", 52.05, -8, -90), ("deep_bench", 30.6, 4.0, 180), ("deep_crate", 51.9, 3.7, 0), ("deep_rope", 24.4, -25.4, 0), ("deep_barrel", 51.9, -25.4, 0), ("deep_bench", 32.5, -28, 90), ("deep_bench", 45.5, -28, -90), ("deep_bench", 28.5, 20.5, -90)]): put(f"bank_{i}", k, x, z, yaw)
    put("sump_bench", "deep_bench", 38.4, 33.5, 180, -2); put("sump_barrel", "deep_barrel", 47.5, 33.4, 0, -2); put("sump_crate", "deep_crate", 47.5, 32.4, 90, -2)
    for i, (x, z) in enumerate([(-26, 32), (-38.9, 29.6), (-24.8, 30)]): put(f"pool_boulders_{i}", "deep_boulders", x, z, i * 70)
    for n, x, z, yaw, y in [("wheel", -8.5, 11.6, 0, -.95), ("anchor", 17, 11.4, 60, -.95), ("clock", -34.6, 25.4, 20, -.95), ("plates", 2, 12.7, 0, -.95), ("wheel", 30, 29, 0, -2.95), ("plates", -36.5, 12.6, 0, -.95), ("anchor", -30, -22.8, 100, -.95), ("clock", -45.4, 0, 0, -.95), ("plates", -28.8, 24.6, 0, -.95)]: put(f"sunk_{n}_{int(x) % 97}", f"deep_sunk_{n}", x, z, yaw, y)
    # Footings
    put("strata", "deep_strata", -33.5, -8.75, 0, 0, 0); put("barrow", "deep_barrow", -28.8, -4.6, 150, 0, 0); put("dig_stool", "deep_stool", -28.6, -6.6, 0, 0, 0); put("dig_bench", "deep_bench", -27.3, 1.4, -90, 0, 0)
    put("doc_glass", "document", 20.62, -6.86, 0, 1.55, 0, text="basement_deep/glass", standing=True, fixed=True); put("glass_bench", "deep_bench", 20.75, 1.6, 90, 0, 0)
    for i, (k, x, z, yaw) in enumerate([("deep_lintel_stone", -17, -13.6, 0), ("deep_boulders", 17.4, 5.6, 0), ("deep_lintel_stone", 11.4, 14.0, 5), ("deep_boulders", -13.2, 7.8, 60), ("deep_lintel_stone", -13.2, -10.6, 90), ("deep_boulders", -40.2, 33, 0), ("deep_crate", -30.6, 28, 90), ("deep_barrel", -40.4, 4.9, 0), ("deep_bench", 0, 14.2, 180), ("deep_bench", 0, -6.0, 180), ("deep_bench", 16, 20.6, 180), ("deep_boulders", -18.6, 13.6, 20), ("deep_barrel", 2.4, -15.5, 0)]): put(f"old_{i}", k, x, z, yaw, 0, 0)
    put("doc_last", "document", 16.5, 20.62, 180, .47, 0, text="basement_deep/last")
    (R / "data/documents/basement_deep.json").write_text(json.dumps(DOCS, indent=1, ensure_ascii=False) + "\n")


def shots():
    v = lambda n, l, x, z, yaw, pitch=-4, y=1.67, **k: {"name": "basement_deep_" + n, "level": l, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
    views([v("arrival", -8, 0, 2.2, 180), v("quay", -8, -7, 9.2, 235), v("long_west", -8, 9, 9.2, 80), v("long_boat", -8, 8.6, 12, 90, -6, .75), v("rowing", -8, 5.02, 10.9, 90, -8, .63), v("bridge", -8, -14, 14.8, 290), v("mid", -8, -15.6, 6, 10), v("sluice", -8, -15.5, -4.5, 25),
           v("pumps", -8, -23, 3.6, 40, 4), v("pumps_fire", -8, -32, -2.6, 60), v("pumps_west", -8, -34, 3.4, 20), v("north", -8, 18, -19.6, 84), v("cistern", -8, 21.4, -3, 285), v("cistern_far", -8, 39, -27.6, 180), v("cistern_boat", -8, 26, -8, 280, -3, .75), v("island", -8, 30.5, -8.6, 285, -3, .75), v("cistern_down", -8, 29.5, -9, 270, -45, .9),
           v("passage", -8, 19.5, -10.6, 90), v("store", -8, -10, -12.8, 30), v("fallen", -8, 4, -13, 310), v("lodge", -8, -11.2, 19, 238), v("lodge_b", -8, -.2, 26, 50), v("map", -8, -9.6, 22.6, 90), v("porch", -8, -1, 17.6, 80), v("boathouse", -8, 4.2, 17, 220), v("boathouse_b", -8, 18.8, 16.6, 140), v("patch", -8, 13.6, 27.2, 330),
           v("lock", -8, 27.6, 16.4, 150), v("lock_low", -8, 23.6, 30.4, 0, 2, -1.2), v("sump", -8, 46.6, 24.6, 130, -4, -.33), v("fall", -8, 36.8, 30, 0, 2, -1.2), v("low_arch", -8, -30.5, 11.6, 180, -3, .7), v("lost", -8, -25.6, 30.6, 60), v("spill", -8, 40, 9.2, 160), v("wade", -8, -17.5, 12, 270, -4, .72),
           v("b9_arrival", -9, 0, 2.2, 180), v("ring1", -9, 9.4, 0.6, 20), v("ring2", -9, -13, 7.4, 280), v("ring3", -9, -18.5, 13.8, 285), v("dig", -9, -27.2, 4.6, 50), v("finds", -9, -27.6, -6.2, 0, -30), v("low", -9, -36.7, 7.2, 180), v("piles", -9, -21.4, 13.4, 80), v("glass", -9, 20.7, .8, 212), v("glass_near", -9, 21.3, -2, 270, 0),
           v("last_room", -9, 18, 15.8, 150), v("last_stair", -9, 13.4, 17.1, 90, -26), v("last_foot", -9, 5, 17.1, 90, 2, -4.3), v("chamber", -9, 0, 14.2, 0, -2, -4.3), v("chamber_corner", -9, -18, 13.6, 310, -2, -4.3), v("chamber_north", -9, -16, -13, 215, -2, -4.3), v("slab", -9, 0, 3.4, 0, -4, -4.3)], "basement_deep_")
    p = R / "data/views.json"; t = p.read_text()
    route = '    { "name": "basement_deep", "level": -8, "seconds": 14, "path": [[0, 1.67, 2.6, 180], [-7, 1.67, 9.2, 235], [9, 1.67, 9.2, 80], [50.8, 1.67, 12, 90], [51.6, 1.67, 3.4, 50], [21.4, 1.67, -3, 285], [30, 0.75, -9, 280], [39, 1.67, -25, 180], [46.6, -0.33, 24.6, 130], [-23, 1.67, 3.6, 40]] }'
    lines = [l for l in t.split("\n") if '"name": "basement_deep", ' not in l]
    i = next(i for i, l in enumerate(lines) if l.startswith('  "routes"'))
    lines.insert(i + 1, route + ",")
    p.write_text("\n".join(lines))
