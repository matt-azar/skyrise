"""The north transept: a Foucault pendulum, the astronomical clock, brasses to rub, four chapels, and
the gallery and bridge above them. Run cathedral.py, not this.

The chapels lie east of x 15.3, from south to north: the Lady Chapel, Saint Nicholas, All Souls and Saint
Joseph. Models come from tools/cathedral/transept_models.py and transept_apostles.py, pictures from
transept_art.py, transept_brasses.py and transept_pictures.py, and sounds from
tools/audio/cathedral_transept.py. The pendulum hangs at the middle of the transept, from the fourth of
seven carved bosses, so if PENDULUM moves the boss has to move with it.
"""
from cathedral_kit import *

K = "cathedral_transept_"
SCRIPT = "cathedral/transept_"
GILT_MAT, BRASS_MAT, BLUE_MAT, VOID = K + "gilt", K + "brass", K + "blue", K + "void"
OAKL, STONE = OAK_LOOSE, CARVED_LOOSE
CLOTH = "#ece5d2 r0.95" # Altar cloths are white at Christmas
BLUE_CLOTH = "#2f4a96 r0.95" # Lighter than the shared cobalt, which looks black where no lamp reaches
MID = 12.4 # The transept's middle line
PENDULUM = -7.04
LADY, NICHOLAS, SOULS, JOSEPH = -1.07, -5.05, -9.03, -13.01 # The chapels' middles
LINES = [0.92, -3.06, -7.04, -11.02] # Between them
BRASSES = [("trumpington", 10.9, -2.5), ("nelond", 12.4, -2.5), ("cobham", 13.9, -2.5), ("wensley", 10.9, -11.35), ("wyvill", 12.4, -11.35), ("corp", 13.9, -11.35)]
# The life of Saint Peter, in the gallery and in the vault: picture, how wide and high it hangs, and what is said of it.
PETER = [("calling", .78, .732, "The Calling of the Apostles Peter and Andrew. Duccio, 1308 to 1311. Matthew 4:18-20."),
    ("catch", 1.05, .614, "The Miraculous Draught of Fishes. Jacopo Bassano, 1545. Luke 5:1-11."),
    ("water", .8, .6, "Christ Walking on the Waters. An etching by Henry Ossawa Tanner, about 1910. Matthew 14:24-33."),
    ("keys", 1.05, .653, "Christ Giving the Keys to Saint Peter. Pietro Perugino, 1481 to 1482. Matthew 16:13-19."),
    ("denial", .92, .68, "The Denial of Saint Peter. Hendrick ter Brugghen, about 1626. Luke 22:54-62."),
    ("sheep", 1.05, .669, "Christ's Charge to Peter. Raphael, 1515 to 1516. John 21:15-17."),
    ("prison", .7, .766, "The Liberation of Saint Peter from Prison. A painter of the Netherlands, about 1600. Acts 12:1-11.")]
ANGEL = "res://art/models/cathedral_roof_saints/cathedral_roof_saints.gltf"
# Who stands in front of each boss: [model, part, x, y, z, turn, size], as seen through the telescope on the bridge.
STAND = {
    1: [["apostles", "christ", -.27, -.22, .12, 40, .27], ["apostles", "peter", .1, -.16, .1, -40, .24], ["apostles", "andrew", .27, -.17, .1, -35, .22]],
    2: [["apostles", "peter", -.12, -.02, .1, 25, .23], ["apostles", "john", .13, -.02, .1, -20, .22], ["fish", None, -.06, -.12, .16, 15, .55], ["fish", None, .04, -.1, .17, -20, .55], ["fish", None, .0, -.17, .15, 40, .5], ["fish", None, .09, -.16, .15, -45, .5]],
    3: [["apostles", "christ", -.14, -.17, .12, 35, .32], ["apostles", "peter", .2, -.42, .08, -50, .28]],
    5: [["apostles", "rooster", 0, -.2, .1, 0, 1.05]],
    6: [["apostles", "christ", -.13, -.27, .12, 15, .31], ["sheep", None, .16, -.18, .14, -60, .5], ["sheep", None, -.3, -.18, .13, 70, .42]],
    7: [["birds", "angel", -.13, -.2, .13, 25, .58], ["apostles", "peter", .15, -.2, .11, -25, .29]],
}
MODELS = {"apostles": "res://art/models/cathedral_transept_apostles/cathedral_transept_apostles.glb", "birds": ANGEL, "fish": "res://art/models/moby_herring/moby_herring.gltf", "sheep": "res://art/models/mall_sheep/mall_sheep.gltf"}


def glb(file, node=None, x=0, y=0, z=0, turn=None, scale=None):
    return {**cut(f"transept_{file}", x, y, z, turn=turn, scale=scale), **({"only": [node]} if node else {})}


def boss(n):
    """A stone of the vault. It is laid out facing +Z, and turned here to face down."""
    models = [glb("bosses", f"boss_{n}", turn=[90, 180, 0])]
    for file, part, x, y, z, turn, size in STAND.get(n, []):
        models.append({"scene": MODELS[file], "at": [rn(-x), rn(-z), rn(-y)], "turn": [90, 180, 0] if not turn else _faced(turn), "scale": size, **({"only": [part]} if part else {})})
    return prop([], models=models)


def _faced(turn):
    """[90, 180, 0] after turning about the figure's own height, as Godot takes it: around y, then x, then z."""
    c, s_ = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    m = [[-c, 0, -s_], [s_, 0, -c], [0, -1, 0]] # Half round y, times a quarter round x, times the turn
    x = math.asin(max(-1, min(1, -m[1][2])))
    return [rn(math.degrees(x)), rn(math.degrees(math.atan2(m[0][2], m[2][2]))), rn(math.degrees(math.atan2(m[1][0], m[1][1])))]


def dais():
    """The ring under the pendulum, 0.5 m high. Its top is laid on by the script."""
    drum = lathe([[0, 0], [1.56, 0], [1.56, .07], [1.5, .12], [1.42, .14], [1.42, .33], [1.45, .36], [1.52, .41], [1.52, .47], [1.48, .5], [1.452, .5], [1.45, .498], [0, .498]], 0, 0, 0, STONE, 64)
    q = [drum]
    for i in range(24): # Blind quatrefoils round the drum
        a = 2 * math.pi * (i + .5) / 24
        q.append(b(.24, .16, .02, math.sin(a) * 1.425, .155, math.cos(a) * 1.425, STONE, turn=[0, math.degrees(a), 0]))
        q.append(cyl(.1, .012, math.sin(a) * 1.436, .23, math.cos(a) * 1.436, GILT_MAT if i % 2 == 0 else BLUE_MAT, turn=[90, math.degrees(a), 0]))
    q += [{**hit(2.96, .5, 1.23, 0, 0, 0), "turn": [0, 45 * i, 0]} for i in range(4)]
    return prop(q, script=SCRIPT + "pendulum", lods=False)


def chair():
    """An oak chair with a rush seat, facing +Z."""
    return prop([hit(.42, .46, .4, 0, 0, 0), hit(.42, .5, .06, 0, .46, -.2)], models=[made_of("chair_row")], seats=[{"at": [0, .465, .02], "size": [.44, .8, .42]}])


TOP = (.62, .025, .28, 0, .82, -.075) # The kneeler's sloping top


def kneeler(books=0):
    q = [b(.6, .05, .5, 0, 0, .1, OAKL, r=.01)]
    for side in (-1, 1):
        q.append(prism([[-.2, 0], [.14, 0], [.02, .3], [.06, .78], [-.2, .78], [-.17, .4]], .03, side * .28, .05, -.05, OAKL, turn=[0, -90, 0]))
    q += [b(*TOP, OAKL, turn=[14, 0, 0]), lip(TOP, 14, .6, OAKL), b(.56, .62, .018, 0, .1, -.2, OAKL), rested("HymnBlue" if books == 0 else "HymnRed", TOP, 14, .14, .012, 4), rested("PrayerBlack" if books == 0 else "PrayerTan", TOP, 14, -.13, .03, -8)]
    return prop(q + [hit(.6, .16, .5, 0, 0, .1), hit(.6, .85, .22, 0, 0, -.12)], models=[made_of("kneeling_pad_transept", 0, .049, .17)], script=SCRIPT + "kneeler", seats=[{"at": [0, .3, .2], "size": [.55, .5, .36], "yaw": 180}])


def bench(long=1.15, deep=.36, blue=False):
    q = [b(long, .05, deep, 0, .41, 0, OAKL, r=.012)] + [prism([[-deep / 2 + .02, 0], [deep / 2 - .02, 0], [deep / 2 - .05, .2], [deep / 2 - .02, .41], [-deep / 2 + .02, .41], [-deep / 2 + .05, .2]], .045, s_ * (long / 2 - .12), 0, 0, OAKL, turn=[0, 90, 0]) for s_ in (-1, 1)]
    q += [b(long - .24, .07, .03, 0, .33, 0, OAKL)]
    n, top = max(1, round(long / .6)), .5 if blue else .46
    return prop(q + [hit(long, .46, deep, 0, 0, 0)], models=[made_of("pad_transept_bench", 0, .459, 0)] if blue else None, seats=[{"at": [rn((i - (n - 1) / 2) * long / n), top, 0], "size": [rn(long / n - .02), .7, deep + .06]} for i in range(n)])


def altar(extra=(), models=(), **k):
    """White and gold, for Christmas."""
    q = [hit(1.6, .95, .55, 0, 0, 0), b(1.42, .006, .55, 0, .951, 0, LINEN), b(1.42, .09, .006, 0, .862, .272, LINEN)]
    q += [b(.56, .3, .008, 0, .65, .280, CLOTH), b(.56, .025, .01, 0, .632, .280, GILT_MAT), b(.02, .3, .01, -.27, .65, .280, GILT_MAT), b(.02, .3, .01, .27, .65, .280, GILT_MAT)]
    q += [b(.022, .17, .01, 0, .69, .282, GILT_MAT), b(.12, .022, .01, 0, .78, .282, GILT_MAT)] # A cross on the cloth
    return prop(q + list(extra), models=[glb("altar")] + list(models), merge=True, **k)


def lamp_tree():
    q = [lathe([[0, 0], [.3, 0], [.28, .03], [.1, .06], [.04, .12], [.024, .2], [.02, .9], [.03, .93], [.018, .97], [.016, 1.8], [.034, 1.825], [.034, 1.84], [0, 1.84]], 0, 0, 0, IRON_MAT, 16)]
    for n, r, y, off in ((5, .4, .98, 0), (4, .29, 1.3, .5), (2, .18, 1.58, .25)):
        for i in range(n):
            a = math.pi / 2 + 2 * math.pi * (i + off) / n
            c, s_ = math.cos(a), math.sin(a)
            q.append(tube([[c * r * t, y - .1 + .1 * t ** 2 - .05 * math.sin(math.pi * t), s_ * r * t] for t in (0, .25, .5, .75, .95, 1)], .008, IRON_MAT))
            q.append(b(.08, .008, .08, c * r, y - .008, s_ * r, IRON_MAT, r=.003))
            q.append(b(.03, .05, .004, c * r * .55, y - .12, s_ * r * .55, IRON_MAT, turn=[0, math.degrees(-a) + 90, 0]))
    return prop(q + [hit(.62, .1, .62, 0, 0, 0), hit(.14, 1.8, .14, 0, 0, 0)], script=SCRIPT + "votives")


def lectern():
    q = [lathe([[0, 0], [.22, 0], [.22, .05], [.17, .08], [.06, .14], [.045, .2], [.05, .5], [.07, .54], [.045, .58], [.045, .9], [.08, .97], [0, .97]], 0, 0, 0, OAKL, 8, turn=[0, 22.5, 0]), b(.7, .035, .5, 0, 1.01, 0, OAKL, r=.01), b(.6, .05, .4, 0, .965, 0, OAKL, r=.015)]
    return prop(q + [hit(.4, 1.0, .4, 0, 0, 0)])


def cupboard():
    w, d = 1.0, .36
    q = [b(w, .08, d, 0, 0, d / 2, OAKL), b(w, .05, d, 0, .95, d / 2, OAKL), b(w + .06, .05, d + .04, 0, 1.88, d / 2, OAKL, r=.01), b(w, 1.88, .025, 0, 0, .0125, OAKL)]
    q += [b(.04, 1.88, d - .02, s_ * (w / 2 - .02), 0, d / 2, OAKL) for s_ in (-1, 1)] + [b(w - .08, .02, d - .08, 0, y, d / 2 - .02, OAKL) for y in (1.05, 1.312, 1.567)]
    q += [b(w - .08, .8, .03, 0, .1, d - .03, OAKL)] + [b(.36, .6, .012, s_ * .23, .2, d - .013, OAKL, r=.004) for s_ in (-1, 1)]
    q += [prism([[-.53, 0], [.53, 0], [.3, .1], [0, .2], [-.3, .1]], .03, 0, 1.93, d - .01, OAKL)]
    q += [hit(w, 1.0, d, 0, 0, d / 2), hit(w, 2.0, .06, 0, 0, .03)]
    q += [b(.03, .16, .02, 0, 2.02, d - .01, OAKL), b(.1, .03, .02, 0, 2.11, d - .01, OAKL)]
    return prop(q, script=SCRIPT + "dole")


def rail_():
    """Where rubbings hang, over a shelf with paper and wax. The wall is at z = 0."""
    q = [cyl(.026, 3.0, 0, 2.02 - 1.5, .09, OAKL, turn=[0, 0, 90])] + [b(.04, .07, .1, x, 1.985, .05, OAKL, r=.008) for x in (-1.44, 0, 1.44)]
    q += [b(3.0, .035, .24, 0, .82, .12, OAKL), b(3.0, .035, .22, 0, .3, .11, OAKL)] + [b(.04, .82, .22, x, 0, .11, OAKL) for x in (-1.47, -.49, .49, 1.47)]
    q[0]["at"] = [0, rn(2.02 - 1.5), .09]
    q += [cyl(.05 + .008 * (i % 3), .62, -1.0 + .5 * (i // 4), .055, .06 + .032 * (i % 2) + .05 * (i % 4 // 2), "#d8cdb0 r0.95", turn=[0, 0, 90]) for i in range(8)]
    q += [b(.3, .05, .16, 1.0, .335, .11, "#6a4a2e r0.8"), cyl(.06, .028, .93, .385, .1, "#1a181a r0.35"), cyl(.06, .028, 1.0, .385, .13, "#7a5a20 r0.4"), cyl(.06, .028, 1.07, .385, .09, "#1d3a86 r0.4")]
    return prop(q + [hit(3.0, .85, .24, 0, 0, .12)], script=SCRIPT + "rail")


def scope():
    q = [lathe([[0, 0], [.17, 0], [.16, .04], [.06, .08], [.035, .2], [.03, 1.1], [.045, 1.2], [.028, 1.3], [.028, 1.37], [0, 1.38]], 0, 0, 0, IRON_MAT, 16)]
    return prop(q + [hit(.24, 1.4, .24, 0, 0, 0)], script=SCRIPT + "scope", merge=True)


def card_stand(**k):
    """A small desk on a post, for a card at an easy height."""
    q = [lathe([[0, 0], [.15, 0], [.14, .03], [.04, .06], [.016, .12], [.016, .98], [.03, 1.0], [0, 1.02]], 0, 0, 0, IRON_MAT, 14), b(.26, .016, .34, 0, 1.0, .0, OAKL, turn=[30, 0, 0], r=.005), b(.26, .02, .02, 0, .918, .155, OAKL)]
    return prop(q + [hit(.2, 1.0, .2, 0, 0, 0)], merge=True, **k)


def scan(name, node=None, x=0, y=0, z=0, yaw=0, scale=None):
    """A scanned model from art/models."""
    return {**model(name, x, y, z, yaw, scale), "scene": f"res://art/models/{name}/{name}.gltf", **({"only": [node]} if node else {})}


PROPS = {
    K + "pendulum": dais(),
    K + "clock": prop([hit(3.4, 4.6, .66, 0, 0, .33)], models=[glb("clock")], script=SCRIPT + "clock"),
    K + "brass": prop([], script=SCRIPT + "brass"),
    K + "rail": rail_(),
    **{f"{K}boss_{n}": boss(n) for n in range(1, 8)},
    K + "chair": chair(), K + "kneeler": kneeler(), K + "kneeler_b": kneeler(1), K + "bench": bench(), K + "bench_blue": bench(1.8, .4, True), 
    K + "screen": prop([hit(2.7, 1.95, .12, 0, 0, 0)], models=[glb("screen")]),
    K + "altar_lady": altar([b(.42, .05, .34, 0, .957, -.06, STONE, r=.008), b(.36, .04, .29, 0, 1.007, -.06, STONE, r=.008)], [scan("cathedral_transept_madonna", None, 0, 1.047, -.06)]),
    K + "altar_nicholas": altar((), [scan("cathedral_treasury_altar_cross", None, 0, .957, -.08, scale=1.25)]),
    K + "altar_souls": altar([b(1.5, .06, .16, 0, .957, -.17, OAKL, r=.006), b(1.46, .012, .14, 0, 1.017, -.17, GILT_MAT)]),
    K + "altar_joseph": altar([b(1.16, .06, .16, 0, .957, -.17, OAKL, r=.006), b(1.12, .012, .14, 0, 1.017, -.17, GILT_MAT)]),
    K + "candles": prop([], script=SCRIPT + "candles"),
    K + "votives": lamp_tree(), K + "ship": prop([], script=SCRIPT + "ship"), K + "picture": prop([], script=SCRIPT + "picture"),
    K + "lectern": lectern(), K + "book": prop([], script=SCRIPT + "book"),
    K + "confessional": prop([hit(2.5, 2.35, .06, 0, 0, .03), hit(2.5, .08, .95, 0, 0, .475)] + [hit(.06, 2.35, .95, x, 0, .475) for x in (-1.22, 0, 1.22)] + [hit(1.15, .36, .42, -.625, .08, .25), hit(.42, .1, .62, .36, .08, .455), hit(.2, .06, .62, .13, .81, .475)]
        + [b(1.08, .045, .38, -.625, .44, .25, BLUE_CLOTH, r=.02), b(.36, .05, .56, .37, .18, .455, BLUE_CLOTH, r=.02)], models=[glb("booth")], script=SCRIPT + "confessional", merge=True,
        seats=[{"at": [-.625, .485, .27], "size": [1.0, 1.2, .5]}, {"at": [.42, .3, .46], "size": [.7, .9, .6], "yaw": 270}]),
    K + "dole": cupboard(), K + "scope": scope(), K + "card": card_stand(), K + "reading": card_stand(script=SCRIPT + "reading"),
}


def place():
    a = []
    def put(id, kind, x, z, yaw=0, y=None, storey=NAVE, **k):
        a.extend(on(storey, P(f"transept_{id}", K + kind, x, z, yaw, y, **k)))
    def card(id, x, z, yaw, storey=NAVE, **k): # The desk leans 30 degrees, so its card does too.
        put(f"{id}_stand", "reading" if k else "card", x, z, yaw, storey=storey, **k)
        a.append(paper(f"transept_{id}_card", x, z, yaw, 1.03, f"cathedral_transept/{id}", storey))
    def picture(id, x, z, yaw, y, wide, high, words, storey=NAVE, **k):
        put(f"picture_{id}", "picture", x, z, yaw, y, storey, picture=id, width=wide, height=high, caption=words, **k)
    # The middle of the transept
    put("pendulum", "pendulum", MID, PENDULUM)
    for i in range(7):
        put(f"boss_{i + 1}", f"boss_{i + 1}", MID, LADY - 1.99 * i, y=13.5 if i % 2 == 0 else 13.37)
    put("clock", "clock", MID, -14.84)
    for name, x, z in BRASSES:
        put(f"brass_{name}", "brass", x, z, which=name)
    for i, (x, z, yaw) in enumerate(((10.28, -3.06, 90), (14.52, -3.06, -90), (10.28, -11.02, 90), (14.52, -11.02, -90))):
        put(f"bench_{i + 1}", "bench", x, z, yaw)
    put("rail", "rail", 8.1, -12.85, 90)
    card("pendulum", 10.35, -5.35, 0)
    card("clock", 10.1, -13.7, 25)
    card("brasses", 8.45, -10.95, 90)
    # The chapels. Each has its altar under its window, a kneeler in front of it and chairs either side of a way through.
    for i, z in enumerate(LINES):
        if i != 2: # The confessional stands there.
            put(f"screen_{i + 1}", "screen", 18.45, z)
    def chapel(id, z, rows, candles, tall=.26):
        put(f"{id}_altar", f"altar_{id}", 19.5, z, -90)
        put(f"{id}_candles", "candles", 19.5, z, -90, candles=[[x, .957, .1, tall] for x in (-candles, candles)])
        put(f"{id}_kneeler", "kneeler_b" if id in ("nicholas", "joseph") else "kneeler", 18.35, z, -90)
        for r, (x, across) in enumerate(rows):
            for i, off in enumerate(across):
                put(f"{id}_chair_{r + 1}_{i + 1}", "chair", x, z + off, 90)
    four = (-1.2, -.68, .68, 1.2)
    chapel("lady", LADY, ((16.35, four), (17.2, four)), .6)
    picture("gabriel", 19.985, LADY - 1.44, -90, 1.95, .58, .755, "The Archangel Gabriel. Masolino da Panicale, about 1430.")
    picture("annunciate", 19.985, LADY + 1.44, -90, 1.95, .58, .755, "The Virgin Annunciate. Masolino da Panicale, about 1430.")
    put("votives", "votives", 18.3, .42, -90)
    card("lady", 15.85, LADY - 1.1, -90, title="the song of Mary", lines=[f"magnificat_{i}" for i in range(1, 5)])
    chapel("nicholas", NICHOLAS, ((16.35, four), (17.2, four)), .55)
    picture("nicholas", 19.985, NICHOLAS - 1.44, -90, 2.05, .56, 1.84, "Saint Nicholas. Gerard David and his workshop, about 1500 to 1520.")
    picture("anthony", 19.985, NICHOLAS + 1.44, -90, 2.05, .56, 1.78, "Saint Anthony of Padua. Gerard David and his workshop, about 1500 to 1520.")
    picture("galilee", 18.45, -6.99, 0, 1.5, 1.5, 1.028, "Christ at the Sea of Galilee. Circle of Jacopo Tintoretto, about 1570.")
    put("ship_great", "ship", 16.9, NICHOLAS, 90, model="great", height=2.45, ceiling=4.35, scale_up=.95)
    put("ship_small", "ship", 18.4, NICHOLAS, 90, model="small", height=2.5, ceiling=4.0, scale_up=1.1)
    card("nicholas", 15.85, NICHOLAS - 1.1, -90, title="Psalm 107", lines=[f"psalm_107_{i}" for i in range(1, 5)])
    chapel("souls", SOULS, ((16.6, (-1.15, -.55, .55)),), .7)
    picture("perugino_l", 19.67, SOULS - .52, -90, 1.555, .285, .945, "Saint Jerome. Pietro Perugino, about 1482 to 1485.")
    picture("perugino_m", 19.67, SOULS, -90, 1.6, .565, 1.033, "The Crucifixion with the Virgin and Saint John. Pietro Perugino, about 1482 to 1485.")
    picture("perugino_r", 19.67, SOULS + .52, -90, 1.555, .285, .945, "Saint Mary Magdalene. Pietro Perugino, about 1482 to 1485.")
    put("confessional", "confessional", 18.45, -7.0, 180)
    a.append(paper("transept_confession_card", 17.17, -7.35, -90, 1.5, "cathedral_transept/confession", NAVE, standing=True))
    put("lectern", "lectern", 18.75, -10.55, 0)
    put("book", "book", 18.75, -10.55, 0, 1.045)
    card("souls", 15.85, SOULS - 1.1, -90, title="Psalm 23", lines=[f"psalm_23_{i}" for i in range(1, 6)])
    chapel("joseph", JOSEPH, ((16.6, four),), .68)
    picture("egypt", 19.67, JOSEPH, -90, 1.4, .92, .596, "The Flight into Egypt. Vittore Carpaccio, about 1515.")
    picture("family", 18.85, -14.985, 0, 1.75, 1.15, .8, "The Holy Family on the Steps. A follower of Nicolas Poussin, 1648.")
    put("dole", "dole", 17.2, -14.84)
    a.append(paper("transept_dole_card", 16.55, -14.93, 0, 1.45, "cathedral_transept/dole", NAVE, standing=True))
    card("joseph", 15.85, JOSEPH + 1.1, -90, title="Psalm 121", lines=[f"psalm_121_{i}" for i in range(1, 5)])
    # The gallery: the life of Saint Peter, in order from the bridge
    for (id, wide, high, words), z in zip(PETER, (-13.7, -12.35, -11.05, -6.95, -5.55, -4.1, -2.75)):
        picture(id, 8.11, z, 90, 1.62, wide, high, words, GALLERIES)
    put("bench_gallery", "bench", 8.3, -.7, 90, storey=GALLERIES)
    # The bridge, with the pendulum's whole length in front of it
    put("bridge_bench", "bench_blue", MID, -14.6, 0, storey=GALLERIES)
    put("scope", "scope", 14.35, -13.55, 180, storey=GALLERIES, first=LADY, apart=-1.99, over=MID)
    a.append(paper("transept_scope_card", 14.35, -14.83, 0, 1.5, "cathedral_transept/scope", GALLERIES, standing=True))
    b_ = carve("transept_words", 0, 0, 0, 0, "x") # Over the clock's face the case has no room, so the words are on the step.
    a.append({**b_, "at": [MID, -14.158], "y": .07, "set": {**b_["set"], "text": "THE HEAVENS DECLARE THE GLORY OF GOD", "height": .062, "material": GILT, "depth": .004, "spacing": .1}, "storey": NAVE})
    lights = [glow("transept_lady_light", 18.9, LADY, 1.9, .8, 4.5, storey=NAVE), glow("transept_votives_light", 18.4, -.1, 1.7, .6, 3.5, storey=NAVE), glow("transept_nicholas_light", 18.7, NICHOLAS, 1.9, .8, 4.5, storey=NAVE),
        glow("transept_souls_light", 18.9, SOULS, 1.9, .8, 4.5, storey=NAVE), glow("transept_joseph_light", 18.8, JOSEPH - .4, 1.9, .8, 4.5, storey=NAVE), glow("transept_clock_light", MID, -12.6, 3.6, .9, 5, storey=NAVE), glow("transept_pendulum_light", MID, -5.0, 2.2, .7, 5, storey=NAVE),
        glow("transept_rail_light", 9.0, -12.8, 2.3, .5, 4, storey=NAVE), glow("transept_gallery_light", 8.8, -12.4, 2.9, .6, 5, storey=GALLERIES, rep=(1, 3, 0, 5)), glow("transept_bridge_light", MID, -14.1, 2.8, .7, 5, storey=GALLERIES),
        glow("transept_boss_light", MID, -13.0, 11.4, .8, 5, storey=NAVE, rep=(1, 4, 0, 3.98))]
    return {"props": a, "lights": lights}


def view(name, level, x, z, yaw, pitch, y=1.67, **k):
    return {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [view("nave", 76, 12.4, 3.0, 0, 6), view("pendulum", 76, 13.9, -3.4, 25, -14), view("clock", 76, 12.0, -10.2, -5, 8), view("clock_reading", 76, 12.4, -11, 0, 5, station="Generated/Props/TranseptClock/Station", use=True),
    view("procession", 76, 12.4, -11, 0, 5, station="Generated/Props/TranseptClock/Crank", use=True, call=["advance", .4], fov=34),
    view("rubbing", 76, 12.4, -1.2, 0, -42, station="Generated/Props/TranseptBrassNelond/Station", use=True, call=["rub_top", .62]),
    view("book", 76, 18.75, -9.8, 0, -20, station="Generated/Props/TranseptBook/Station", use=True),
    view("lady", 76, 15.6, LADY, 270, 2), view("nicholas", 76, 15.6, NICHOLAS, 270, 4), view("galilee", 76, 17.0, -4.4, 345, 0), view("souls", 76, 15.6, SOULS, 270, 0), view("confessional", 76, 17.6, -10.2, 200, -4), view("joseph", 76, 15.7, -12.3, 295, -2),
    view("brass", 76, 12.4, -1.2, 0, -42), view("rail", 76, 10.6, -11.6, 75, -8), view("bridge", 77, 11.2, -14.3, 192, -12), view("gallery", 77, 8.9, -10.4, 30, -2), view("scope", 77, 12.6, -14.1, 215, 24),
    view("bosses", 76, 12.4, -4.6, 180, 84, fov=22)]
