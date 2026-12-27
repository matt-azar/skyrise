"""The nave and the narthex of the cathedral, on level 76, from the west doors to x 1.9. Run cathedral.py, not this.

The west doors, font and font book stand under the organ loft, then the labyrinth in the floor, the
pews, and a way across the nave opposite the elevator, which leads to the Nativity under a window.
Pews face the altar, +x. The middle way, z 7.45 to 8.85, stays free all along, and nothing stands on
the labyrinth. The Stations of the Cross hang on the piers, I to VII west along the north aisle and
VIII to XIV back east along the south aisle. Statues stand by the south wall between the windows.
"""
from cathedral_kit import *

C, SCRIPTS = "cathedral_nave_", "cathedral/nave_"
OLDOAK = DARKOAK = "cathedral_oak_dark" # Rails and caps that hands have polished
COBALT_CLOTH, COBALT_BOOK = "#1b3272 r0.95", "#1d3678 r0.75"
STONE = "#bdb29c r0.85"
CLOTH, GOLD = "#e9e3d3 r0.9", "#b98d3c r0.5 m0.4" # Christmas white, and its bands
STONEWORK = "cathedral_nave_stone" # tools/cathedral/nave_stone.py
MARBLES, PAINTED = "cathedral_nave_marble", "cathedral_nave_painted" # Scans, tools/cathedral/nave_finds.py
stone_of = lambda only, x=0, y=0, z=0, yaw=0: {**model(STONEWORK, x, y, z, yaw, only=[only]), "scene": f"res://art/models/{STONEWORK}/{STONEWORK}.glb"}

LABYRINTH = (-11.4, MIDDLE)
PITCH, PEW = 1.40, 1.84 # Row to row. A pew takes 0.64 of it, so 0.76 m stays free to walk in.
FRONT = -2.3 # x of the front pew
NORTH_ROWS = [rn(FRONT - PITCH * i) for i in range(5)] # The last stands clear of the labyrinth.
SOUTH_ROWS = NORTH_ROWS[2:] # The pulpit's stair stands where the first two would be.
NORTH_PEWS, SOUTH_PEWS = 7.4 - PEW / 2, 8.9 + PEW / 2
CORONAS, CORONA_Y, CORONA_R = [-11.4, -7.6, -3.8], 6.4, 0.92 # High enough to see the organ and the rose under them
FONT, FONT_BOOK = (-18.15, 13.15), (-16.35, 14.25)
PULPIT, DECK = (-1.95, 10.0), 1.3


def cross(w, h, arm, y=0.0):
    """A Latin cross as an outline for a prism, its foot at `y`."""
    a, c = arm / 2, y + h * .64
    return [[-a, y], [a, y], [a, c - a], [w / 2, c - a], [w / 2, c + a], [a, c + a], [a, y + h], [-a, y + h], [-a, c + a], [-w / 2, c + a], [-w / 2, c - a], [-a, c - a]]


# --- Pews ---------------------------------------------------------------------------------------

def poppyhead(x, y, k=1.0):
    """Three carved leaves on a neck, as an outline from right to left, counterclockwise."""
    leaf = lambda cx, cy, r, a0, a1, n: [[x + k * (cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n))), y + k * (cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n)))] for i in range(n + 1)]
    return [[x + k * .055, y], [x + k * .045, y + k * .03]] + leaf(.095, .085, .055, -120, 110, 5) + leaf(.0, .19, .072, -25, 60, 3) + [[x, y + k * .305]] + leaf(.0, .19, .072, 120, 205, 3) + leaf(-.095, .085, .055, 70, 300, 5) + [[x - k * .045, y + k * .03], [x - k * .055, y]]


END = [[-.30, 0], [.27, 0], [.27, .07], [.235, .11], [.235, .48], [.255, .52], [.26, .57], [.24, .62], [.20, .655], [.09, .69], [.0, .74], [-.05, .81], [-.075, .90], [-.075, .97]] + poppyhead(-.13, .985) + [[-.185, .97], [-.19, .88], [-.22, .81], [-.30, .76]] # A bench end, seen from the side


def bench_end(x, out):
    q = [prism(END, .065, x, 0, 0, OAK, turn=[0, -90, 0]), *recess(.105, .50, x + out * .0325, .14, .02, 90 * out), b(.085, .05, .57, x, 0, -.015, DARKOAK)]
    return q + [sph(.085, .05, .05, x, 1.045, -.13, OLDOAK, 6), hit(.07, .95, .5, x, 0, -.02)]


RACKS = [ # What stands in the rack behind a pew: a book, where along it, how far askew, and how far it leans
    (("HymnBlue", -.70, 0, 7), ("HymnRed", -.545, -4, 9), ("PrayerBlack", -.20, 6, 8), ("HymnBlue", -.02, 0, 6), ("Bible", .46, 0, 8)),
    (("HymnGreen", -.66, -3, 7), ("PrayerTan", -.44, 0, 9), ("HymnBlue", .02, 5, 7), ("HymnBlue", .50, -7, 10), ("PrayerBlack", .70, 0, 7)),
]


def pew_back(L, z=-.24, books=0):
    q = [s(L, .90, .034, 0, .06, z, OAK), b(L, .035, .075, 0, .95, z - .005, OLDOAK), b(L, .09, .05, 0, 0, z, DARKOAK)]
    n, face = 4, z - .017
    q += [b(L / n - .12, .44, .010, -L / 2 + (i + .5) * L / n, .16, z - .021, DARKOAK) for i in range(n)]
    # The rack: a shelf, a rail along its front and a block at each end and in the middle
    q += [b(L - .08, .020, .082, 0, .66, face - .041, OAK), b(L - .08, .040, .012, 0, .705, face - .084, OLDOAK)] + [b(.022, .085, .088, x, .662, face - .044, OAK) for x in (-L / 2 + .05, .28, L / 2 - .05)]
    q += [racked(name, x, .681, face, askew, lean) for name, x, askew, lean in RACKS[books]]
    for x in (-.60,) if books else (-.60, .60): # Hassocks on their hooks
        q += [lying("hassock", "Hung", x, .29, z - .078, turn=[-5, 0, 0]), b(.012, .16, .012, x, .50, z - .03, LEATHER)]
    return q


def pew(L=PEW, books=0):
    q = pew_back(L, books=books) + bench_end(-L / 2, -1) + bench_end(L / 2, 1)
    q += [b(L - .06, .035, .43, 0, .425, .0, OAK), hit(L - .06, .46, .40, 0, 0, .0), b(L - .06, .07, .024, 0, .36, .17, DARKOAK), b(L - .1, .30, .02, 0, .08, .05, DARKOAK), b(.05, .42, .30, 0, 0, .02, DARKOAK)]
    q += [laid("HymnRed", .30, .46, -.06, 160)] if books else [] # Somebody left one on the seat.
    return prop(q, seats=[{"at": [rn((i - 1) * .58), .465, .0], "size": [.56, 1.0, .5]} for i in range(3)])


def pew_front(L=PEW):
    q = pew_back(L, .0, 1) + [prism([[-.17, 0], [.17, 0], [.17, .05], [.09, .10], [.09, .92], [.06, 1.0], [-.06, 1.0], [-.09, .92], [-.09, .10], [-.17, .05]], .065, side * L / 2, 0, -.02, OAK, turn=[0, -90, 0]) for side in (-1, 1)]
    return prop(q + [sph(.08, .08, .08, side * L / 2, .985, -.02, OLDOAK, 10) for side in (-1, 1)])


def pricket(tall=1.32): # A candle on an iron stem, at the end of a pew
    pan = lathe([[0, 0], [.012, 0], [.045, .012], [.048, .022], [.040, .018], [0, .008]], 0, tall, 0, IRON, 10)
    return prop([b(.10, .012, .10, 0, .001, 0, IRON), tube([[0, 0, 0], [0, .5, 0], [0, tall, 0]], .009, IRON, sides=6), lathe([[0, 0], [.018, .01], [.026, .03], [.018, .05], [0, .06]], 0, tall * .62, 0, IRON, 8), pan,
                 tube([[0, tall - .22, 0], [.06, tall - .16, 0], [.055, tall - .06, 0], [.02, tall - .02, 0]], .005, IRON, sides=5), tube([[0, tall - .22, 0], [-.06, tall - .16, 0], [-.055, tall - .06, 0], [-.02, tall - .02, 0]], .005, IRON, sides=5),
                 lathe([[0, 0], [.021, 0], [.020, .15], [.012, .158], [0, .152]], 0, tall + .01, 0, WAX, 10)], merge=True)


# --- Lights -------------------------------------------------------------------------------------

def ring_of(n, r, turn=0.0): return [(r * math.cos(2 * math.pi * i / n + turn), r * math.sin(2 * math.pi * i / n + turn)) for i in range(n)]


CORONA_FLAMES = [(x, .285, z) for x, z in ring_of(12, CORONA_R)] + [(x, 1.005, z) for x, z in ring_of(6, .42, .26)] # Where its wicks are


def corona(top):
    """An iron crown of candles. The origin is under its middle, and `top` is how far up its rod goes."""
    band = lambda r, h: [[r - .010, 0], [r, 0], [r, h], [r - .010, h], [r - .010, 0]]
    q = [lathe(band(CORONA_R, .10), 0, .02, 0, IRON, 28), lathe(band(CORONA_R + .012, .014), 0, .015, 0, BRASS, 28), lathe(band(CORONA_R + .012, .014), 0, .108, 0, BRASS, 28), lathe(band(.42, .07), 0, .77, 0, IRON, 20)]
    for r, y, n, turn, mat in ((CORONA_R, .12, 12, 0, IRON), (.42, .84, 6, .26, IRON)):
        for x, z in ring_of(n, r, turn):
            q += [lathe([[0, 0], [.012, 0], [.052, .016], [.054, .028], [0, .014]], x, y, z, mat, 8), lathe([[.018, 0], [.0165, .135], [0, .142]], x, y + .014, z, WAX, 6)]
    for i, (x, z) in enumerate(ring_of(12, CORONA_R + .004, math.pi / 12)): # Crosses cut in plate between the candles
        turn = [0, rn(90 - math.degrees(math.atan2(z, x))), 0]
        q.append(prism(cross(.10, .15, .026), .008, x, .115, z, GILT if i % 3 == 0 else IRON, turn=turn))
    for x, z in ring_of(6, CORONA_R - .006, .26):
        q.append(tube([[x, .07, z], [x * .80, .40, z * .80], [x * .455, .80, z * .455], [x * .26, 1.10, z * .26], [0, 1.52, 0]], .008, IRON, sides=5))
    q += [lathe([[0, 0], [.05, .02], [.075, .07], [.05, .12], [.02, .15], [.035, .19], [0, .22]], 0, 1.44, 0, IRON, 12), tube([[0, 1.6, 0], [0, top, 0]], .011, IRON, sides=5)]
    q += [lathe([[0, 0], [.028, .02], [.028, .05], [0, .07]], 0, y, 0, IRON, 8) for y in (2.4, 3.6, 4.8, 6.0, 7.2, 8.4) if y < top]
    return prop(q, merge=True)


VOTIVE = {"tiers": 4, "columns": 11, "gap": .148, "low": .80, "rise": .105, "deep": .12} # As in nave_votives.gd


def votives():
    V = VOTIVE
    wide = V["columns"] * V["gap"] + .06
    q = []
    for i in range(V["tiers"]):
        y, z = V["low"] + i * V["rise"], .18 - i * V["deep"]
        q += [b(wide, .010, .105, 0, y - .012, z, IRON), b(wide, .035, .006, 0, y - .012, z + .052, BRASS), b(wide, .02, .006, 0, y - .012, z - .052, IRON)]
    for side in (-1, 1):
        x = side * (wide / 2 + .01)
        q += [tube([[x, .02, .30], [x, .30, .26], [x, .74, .24], [x, .80, .22], [x, 1.14, -.20], [x, 1.42, -.24], [x, 1.50, -.22]], .012, IRON, sides=6), tube([[x, .02, -.28], [x, .6, -.22], [x, 1.14, -.20]], .012, IRON, sides=6), tube([[x, .30, .26], [x, .38, .08], [x, .30, -.10], [x, .25, -.24]], .008, IRON, sides=5)]
        q += [lathe([[0, 0], [.03, 0], [.035, .02], [0, .03]], x, 0, z, IRON, 8) for z in (.30, -.28)] + [sph(.05, .05, .05, x, 1.49, -.22, BRASS, 10)]
    q += [b(wide, .014, .46, 0, .30, .0, IRON), b(wide, .05, .012, 0, .31, .235, IRON), tube([[-wide / 2, 1.42, -.24], [0, 1.50, -.24], [wide / 2, 1.42, -.24]], .010, IRON, sides=6)]
    q += [b(.34, .20, .012, 0, 1.20, -.262, DARKOAK), b(.30, .16, .006, 0, 1.22, -.254, BRASS)] # Where the words hang
    q += [b(.42, .014, .16, -.5, .315, .02, OLDOAK)] + [b(.42, .13, .014, -.5, .315, .02 + side * .073, OLDOAK) for side in (-1, 1)] + [b(.014, .13, .132, -.5 + side * .203, .315, .02, OLDOAK) for side in (-1, 1)] + [b(.36, .007, .007, -.5 + .006 * (i % 3 - 1), .331 + (i // 14) * .0075, -.044 + (i % 14) * .0095, WAX, turn=[0, i * 47 % 5 - 2, 0]) for i in range(26)] # Tapers
    q += [b(.30, .012, .20, .45, .315, .0, "#6a4d33 r0.85")] + [b(.30, .10, .012, .45, .315, side * .094, "#6a4d33 r0.85") for side in (-1, 1)] + [b(.012, .10, .176, .45 + side * .144, .315, 0, "#6a4d33 r0.85") for side in (-1, 1)] + [lathe([[0, 0], [.017, 0], [.017, .052], [0, .052]], .335 + .0385 * i, .329, -.066 + .044 * k, WAX, 8) for i in range(7) for k in range(4) if (i, k) not in ((5, 3), (6, 3), (6, 2))] # Fresh candles
    q += [hit(wide + .06, 1.05, .46, 0, 0, -.0)]
    q += [lathe([[0, 0], [d / 2, 0], [0, .003]], x, .0005, z, "#cbbd9b r0.5", 9) for d, x, z in ((.034, -.31, .30), (.018, -.28, .318), (.026, -.06, .33), (.041, .12, .29), (.015, .16, .325), (.022, .37, .31), (.012, .40, .285))] # Drops of old wax on the floor
    return prop(q, script=SCRIPTS + "votives")


# --- The font -----------------------------------------------------------------------------------

def octagon(r, h, y, mat, solid=False): return lathe([[0, 0], [r, 0], [r, h], [0, h]], 0, y, 0, mat, 8, solid=solid, turn=[0, 22.5, 0])


def font():
    a = math.cos(math.pi / 8)
    q = [octagon(1.12 / a, .15, 0, FLAGS), octagon(1.06 / a, .012, .15, CARVED), hit(1.9, .16, 1.9, 0, 0, 0), hit(.80, .84, .80, 0, .16, 0)]
    for i in (1, 3, 5, 7): # Crosses between the four Evangelists, whom nave_font.gd adds
        t = i * 45
        x, z = math.sin(math.radians(t)), math.cos(math.radians(t))
        q.append(prism(cross(.13, .17, .034, -.085), .018, x * .452, .162 + .79, z * .452, CARVED, turn=[0, t, 0]))
    # The pulleys in the vault, and the way the chain goes to its weight by the west wall
    q += [b(.10, .16, .10, 0, 4.28, 0, IRON), cyl(.16, .03, 0, 4.21, 0, OLDOAK, turn=[90, 0, 0]), b(.05, .12, .05, -1.42, 4.30, 0, IRON), cyl(.16, .03, -1.42, 4.21, 0, OLDOAK, turn=[90, 0, 0]), b(.24, .04, .05, -1.56, 4.30, 0, IRON), tube([[0, .16, 0], [-.7, .15, 0], [-1.42, .16, 0]], .007, IRON, 0, 4.21, 0, sides=5)]
    return prop(q, models=[stone_of("font", 0, .162, 0)], script=SCRIPTS + "font")


def book_stand(wide=.62, high=1.02, cloth=True):
    """A sloping desk on a turned foot. The book lies on it, and the reader stands at +Z."""
    q = [b(.46, .06, .46, 0, 0, 0, OAK), b(.36, .05, .36, 0, .06, 0, DARKOAK), lathe([[0, 0], [.10, 0], [.11, .04], [.06, .09], [.045, .30], [.07, .38], [.045, .45], [.05, high - .26], [.10, high - .20], [0, high - .20]], 0, .11, 0, OAK, 12)]
    q += [b(wide, .03, .44, 0, high - .015, 0, OAK, turn=[22, 0, 0]), b(wide, .045, .025, 0, high - .115, .215, OLDOAK, turn=[22, 0, 0]), b(.20, .07, .24, 0, high - .10, .0, DARKOAK, turn=[22, 0, 0])]
    if cloth:
        q += [b(wide * .56, .004, .455, 0, high + .012, 0, COBALT_CLOTH, turn=[22, 0, 0]), b(wide * .56, .26, .005, 0, high - .165, -.215, COBALT_CLOTH), b(wide * .56, .012, .008, 0, high - .175, -.215, "#c9b27a r0.9")]
    return q + [hit(.42, high, .36, 0, 0, 0)]


def table(L, D, H, mat=OAK): return [s(L, .035, D, 0, H - .035, 0, mat), b(L - .1, .07, D - .1, 0, H - .105, 0, DARKOAK)] + [b(.055, H - .03, .055, x, 0, z, DARKOAK) for x in (-L / 2 + .07, L / 2 - .07) for z in (-D / 2 + .06, D / 2 - .06)] + [b(L - .14, .04, .03, 0, .12, 0, DARKOAK)]


# --- The west doors -----------------------------------------------------------------------------

DOOR_HALF, DOOR_SPRING, DOOR_RISE = 1.29, 2.15, 1.55
WICKET = (.28, 1.03, .12, 1.88) # x from and to, y from and to


def door_top(x):
    c = (DOOR_RISE ** 2 - DOOR_HALF ** 2) / (2 * DOOR_HALF)
    return DOOR_SPRING + math.sqrt(max((DOOR_HALF + c) ** 2 - (abs(x) + c) ** 2, 0))


def west_doors():
    q, z = [], .10
    edges = [.012, .28, .53, .78, 1.03, 1.285]
    for side in (-1, 1): # +X is the leaf with the wicket.
        for a, c in zip(edges, edges[1:]):
            a, c = a + .003, c - .003
            top = lambda y0: [[side * a, y0], [side * c, y0], [side * c, door_top(c)], [side * (a + c) / 2, door_top((a + c) / 2)], [side * a, door_top(a)]]
            if side > 0 and a >= WICKET[0] and c <= WICKET[1]:
                q += [prism(top(WICKET[3]), .07, 0, 0, z, OAK), b(c - a, WICKET[2] - .03, .07, (a + c) / 2, .03, z, OAK)]
            else:
                q.append(prism(top(.03), .07, 0, 0, z, OAK))
        for x in edges[1:-1]: # A strip behind each seam, or the stone shows through
            low = 1.92 if side > 0 and WICKET[0] - .01 < x < WICKET[1] + .01 else .04
            q.append(b(.04, door_top(x) - low - .05, .012, side * x, low, z - .041, DARKOAK))
        for y in (.45, 1.95, 2.55): # Strap hinges
            if side > 0 and y == .45:
                continue
            q += [b(.95, .055, .012, side * .80, y, z + .041, IRON), sph(.09, .11, .02, side * .33, y - .028, z + .041, IRON, 10), prism([[0, 0], [.10, .07], [.05, .02], [.05, -.02 + .04], [.10, -.07 + .04]], .010, side * .30, y + .01, z + .042, IRON)]
            q += [sph(.028, .028, .02, side * x, y + .014, z + .05, IRON, 6) for x in (.45, .65, .85, 1.05, 1.2)]
    q += [b(.05, 3.3, .03, 0, .03, z + .045, DARKOAK), b(2.6, .03, .16, 0, 0, z, CARVED)]
    q += [b(.78, .02, .09, .655, .12 - .02, z + .005, IRON)]
    # The bar, in its staples
    q += [b(2.80, .15, .10, 0, 2.02, z + .13, OLDOAK)] + [b(.05, .24, .16, x, 1.98, z + .10, IRON) for x in (-1.05, -.35, .35, 1.05)] + [b(.05, .03, .06, x, 2.17, z + .17, IRON) for x in (-1.05, -.35, .35, 1.05)]
    # The arch around them
    for grow, deep, mat in ((.00, .20, CARVED), (.11, .27, CARVED), (.23, .20, CARVED)):
        inner, outer = pointed_outline(DOOR_HALF + grow, DOOR_SPRING, DOOR_RISE + grow * 1.1, 0, 9), pointed_outline(DOOR_HALF + grow + .13, DOOR_SPRING, DOOR_RISE + (grow + .13) * 1.1, 0, 9)
        q.append(prism(inner + inner[:0] + outer[::-1], deep, 0, 0, deep / 2 - .01, mat))
    q += [b(.14, .16, .31, side * (DOOR_HALF + .19), 0, .15, CARVED) for side in (-1, 1)]
    # Behind the small door: a stone frame with a barred window, and a notice under it. As PANE in nave_west_doors.gd.
    x0, y0, w, h = .395, 1.10, .52, .66
    q += [b(.90, y0 - .06, .05, .655, .06, .003, CARVED), b(.90, .24, .05, .655, y0 + h, .003, CARVED)] + [b(.19, h, .05, x, y0, .003, CARVED) for x in (x0 - .095, x0 + w + .095)] + [b(w + .06, .025, .07, .655, y0 - .025, .012, CARVED)]
    q += [b(.014, h, .014, rn(x0 + w * k / 4), y0, .026, IRON) for k in (1, 2, 3)] + [b(w, .014, .010, .655, rn(y0 + h * k / 4), .026, IRON) for k in (1, 2, 3)]
    # Solid round the wicket's upper part, so that what is behind it can be reached.
    q += [hit(1.63, .95, .17, -.535, 0, .06), hit(.32, .95, .17, 1.19, 0, .06), hit(.75, .95, .02, .655, 0, -.015), hit(1.63, 2.25, .17, -.535, .95, .06), hit(.32, 2.25, .17, 1.19, .95, .06), hit(.75, 1.32, .17, .655, 1.88, .06), hit(.75, .93, .02, .655, .95, -.015)]
    return prop(q, script=SCRIPTS + "west_doors")


# --- The pulpit ---------------------------------------------------------------------------------

def pulpit():
    q, A = [], .60
    side = 2 * A * math.tan(math.pi / 8)
    R = A / math.cos(math.pi / 8)
    q += [lathe([[0, 0], [.34, 0], [.34, .08], [.24, .14], [.17, .22], [.15, .55], [.20, .62], [.17, .68], [.20, .80], [.36, 1.00], [.58, 1.13], [R, 1.18], [R, DECK], [0, DECK]], 0, 0, 0, OAK, 8, turn=[0, 22.5, 0])]
    q += [hit(.5, 1.1, .5, 0, 0, 0), hit(1.1, .22, 1.1, 0, DECK - .22, 0), hit(1.2, .22, 1.02, -.9, DECK - .22, 0), hit(.9, 1.02, .9, -1.03, .05, -.02)]

    def panel(x, z, turn, wide, y=DECK, tall=1.02, carved=True, arches=1):
        t = math.radians(turn)
        out = lambda r: (x + math.sin(t) * r, z + math.cos(t) * r)
        p = [b(wide, tall + .10, .045, x, y - .10, z, OAK, turn=[0, turn, 0]), b(wide + .03, .05, .13, *(out(.0)[0], y + tall, out(.0)[1]), OLDOAK, turn=[0, turn, 0]), b(wide + .02, .05, .075, out(.012)[0], y - .12, out(.012)[1], DARKOAK, turn=[0, turn, 0]), b(wide + .02, .035, .068, out(.013)[0], y + tall - .06, out(.013)[1], DARKOAK, turn=[0, turn, 0])]
        if carved:
            each = wide / arches
            for i in range(arches):
                off = -wide / 2 + (i + .5) * each
                px, pz = out(.026)
                px, pz = px + math.cos(t) * off, pz - math.sin(t) * off
                p += recess(each / 2 - .05, .80, px - math.sin(t) * .003, y + .05, pz - math.cos(t) * .003, turn)
                qx, qz = px + math.sin(t) * .012, pz + math.cos(t) * .012
                p.append(prism(cross(.13, .24, .032), .016, qx, y + .22, qz, GILT, turn=[0, turn, 0]))
        return p + [{**hit(wide, tall + .05, .05, x, y, z), "turn": [0, turn, 0]}]
    for turn in (0, 45, 90, 135, 180):
        t = math.radians(turn)
        q += panel(math.sin(t) * A, math.cos(t) * A, turn, side)
    for t in (22.5, 67.5, 112.5, 157.5): # Corner posts
        t = math.radians(t)
        q.append(lathe([[0, 0], [.035, 0], [.035, .10], [.022, .13], [.022, 1.0], [.035, 1.03], [.035, 1.06], [0, 1.09]], math.sin(t) * R, DECK - .06, math.cos(t) * R, OLDOAK, 8))
    # The landing, west of the drum, and the way down behind the pier
    q += [b(1.0, .10, 1.10, -1.02, DECK - .10, 0, OAK), b(.98, DECK - .10, .06, -1.02, 0, -.50, OAK), b(.06, DECK - .10, 1.0, -1.49, 0, 0, OAK)]
    q += panel(-.875, -.55, 180, 1.27, arches=2) + panel(-1.51, -.02, 270, 1.06, arches=2) + panel(-.40, .55, 0, .34, carved=False)
    steps, run, z0, x = 7, 1.9, .5, -1.03
    for i in range(steps):
        top = DECK - DECK / steps * (i + 1)
        if top > .01:
            q += [b(.88, .035, run / steps + .03, x, top - .035, z0 + run / steps * (i + .5), OAK), b(.86, top - .035, .03, x, 0, z0 + run / steps * i + .02, DARKOAK)]
        else:
            q.append(b(.86, DECK / steps - .03, .03, x, 0, z0 + run / steps * i + .02, DARKOAK))
    theta, long = math.degrees(math.atan2(DECK, run)), math.hypot(DECK, run)
    cos, sin = DECK and math.cos(math.radians(theta)), math.sin(math.radians(theta))
    slab = lambda w, h, dx, lift, mat=None, solid=False: {**b(w, h, long, x + dx, DECK / 2 + (lift + h / 2) * cos - h / 2, z0 + run / 2 + (lift + h / 2) * sin, mat or "none", solid=solid), "turn": [rn(theta), 0, 0]}
    q += [slab(.92, .10, 0, -.10, solid=True)]
    for dx in (-.47, .47):
        q += [slab(.045, .24, dx, -.20, OAK), slab(.07, .05, dx, .80, OLDOAK)]
        for i in range(9):
            f = (i + .5) / 9
            q.append(lathe([[.018, 0], [.024, .06], [.012, .12], [.020, .40], [.012, .72], [.020, .84], [.02, .97]], x + dx, DECK * (1 - f), z0 + run * f, DARKOAK, 6))
        q += [{**hit(.05, .95, long, x + dx, DECK / 2 + .0, z0 + run / 2), "turn": [rn(theta), 0, 0]}]
        q += [b(.085, 1.10, .085, x + dx, 0, z0 + run + .02, OAK), sph(.10, .10, .10, x + dx, 1.10, z0 + run + .02, OLDOAK, 10), hit(.085, 1.1, .085, x + dx, 0, z0 + run + .02)]
    # The sounding board
    q += [b(.62, 1.42, .04, 0, DECK + 1.0, .63, OAK), prism(pointed_outline(.24, .70, .38, 0, 6), .014, 0, DECK + 1.12, .604, COBALT_CLOTH)] + [b(.05, 1.42, .07, sd * .30, DECK + 1.0, .625, OLDOAK) for sd in (-1, 1)] + [b(.03, .03, .16, 0, 3.4, .71, IRON)]
    q += [lathe([[0, 0], [.70, 0], [.76, .03], [.76, .10], [.70, .13], [.66, .16], [.40, .24], [.20, .42], [.10, .66], [.06, .72], [.10, .77], [.05, .84], [.0, .95]], 0, 3.72, 0, OAK, 8, turn=[0, 22.5, 0]), lathe([[0, 0], [.30, 0], [.30, .008], [0, .008]], 0, 3.712, 0, GILT, 16)]
    for i in range(8): # A small gilded cross on each side
        t = math.radians(i * 45)
        q.append(prism(cross(.10, .16, .026), .015, math.sin(t) * .70, 3.84, math.cos(t) * .70, GILT, turn=[0, i * 45, 0]))
    # The desk, on the side toward the pews: they are west and north
    q += [b(.40, .025, .30, .0, DECK + 1.05, -.62, OAK, turn=[-14, 0, 0]), b(.36, .30, .006, 0, DECK + .74, -.652, COBALT_CLOTH), b(.363, .015, .010, 0, DECK + .737, -.655, "#c9b27a r0.9")]
    return prop(q, script=SCRIPTS + "pulpit", merge=True)


def hymn_board():
    q = [b(.42, .74, .025, 0, 0, .0125, OAK), prism([[-.25, 0], [.25, 0], [.25, .03], [.10, .09], [0, .17], [-.10, .09], [-.25, .03]], .05, 0, .74, .025, OLDOAK), b(.48, .045, .06, 0, -.045, .03, OLDOAK), prism(cross(.062, .095, .016), .012, 0, .765, .054, GILT)]
    q += [b(.03, .74, .045, side * .215, 0, .0225, OLDOAK) for side in (-1, 1)] + [b(.40, .014, .022, 0, y, .034, OLDOAK) for y in (.045, .255, .275, .465, .485, .675)]
    return prop(q, script=SCRIPTS + "hymn_board")


TABLETS = {"keys": (1.34, 1.04), "wide": (1.34, 1.04), "tall": (.98, 1.16), "small": (.86, .92)} # As in tools/cathedral/nave_stone.py


def tablet(name): return prop([hit(TABLETS[name][0] + .16, TABLETS[name][1] + .3, .06, 0, -TABLETS[name][1] / 2 - .1, .03)], models=[stone_of("tablet_" + name)], script=SCRIPTS + "tablet")


def statue(kit, who, base, high, size, *boxes, turn=0, z=0.0):
    """A scanned figure on a stone pedestal, with its name on the front."""
    w, d = size
    return prop([hit(w + .1, high, d + .1, 0, 0, 0), hit(.5, 1.35, d * .7, 0, high, 0), *boxes], models=[stone_of("pedestal_" + base), model(kit, 0, high, z, turn, only=[who])], script=SCRIPTS + "plate")


def nativity_table():
    """A table in an altar cloth, white with gold bands, a painted Nativity on it and a candle at each side."""
    L, D, H = 1.56, .74, .84
    q = [b(L, .05, D, 0, H - .05, 0, OAK), b(L - .1, H - .05, D - .08, 0, 0, 0, DARKOAK), b(L + .012, .006, D + .012, 0, H, 0, CLOTH), b(L + .016, H - .06, .010, 0, .055, D / 2 + .006, CLOTH), b(.010, H - .06, D + .02, -L / 2 - .006, .055, 0, CLOTH), b(.010, H - .06, D + .02, L / 2 + .006, .055, 0, CLOTH)]
    q += [b(L + .020, .10, .012, 0, H - .135, D / 2 + .007, GOLD), b(L + .020, .022, .012, 0, H - .165, D / 2 + .007, "#a5392f r0.8"), b(L + .018, .03, .012, 0, .055, D / 2 + .0065, GOLD)] + [b(.055, H - .22, .011, x, .06, D / 2 + .0075, GOLD) for x in (-.48, .48)]
    q += [prism(cross(.26, .36, .05), .010, 0, .23, D / 2 + .012, GOLD), hit(L, H, D, 0, 0, 0), hit(.9, .8, .5, 0, H, -.05)]
    for x in (-.66, .66):
        q += [lathe([[0, 0], [.062, 0], [.066, .010], [.040, .022], [.018, .040], [.014, .075], [.026, .090], [.014, .105], [.012, .165], [.022, .180], [.040, .188], [.042, .198], [.0, .200]], x, H + .006, .14, BRASS, 14), lathe([[0, 0], [.016, 0], [.0155, .17], [.009, .178], [0, .172]], x, H + .204, .14, WAX, 10)]
    return prop(q, models=[model(PAINTED, 0, H + .006, -.10, 0, .92, only=["nativity"])])


PRIE = (.60, .03, .26, 0, .86, -.18) # The sloping top of the kneeling desk
PROPS = {
    C + "pew": pew(), C + "pew_b": pew(books=1), C + "pew_front": pew_front(), C + "pricket": pricket(), C + "corona": corona(13.75 - CORONA_Y), C + "corona_low": corona(1.7),
    C + "pew_things": prop([], script=SCRIPTS + "pew_things"), C + "flames": prop([], script=SCRIPTS + "flame_set"), C + "station": prop([hit(.52, 1.05, .05, 0, 0, .025)], models=[stone_of("station")], script=SCRIPTS + "station"),
    C + "labyrinth": prop([], script=SCRIPTS + "labyrinth"),
    C + "winch": prop([b(.16, .95, .22, 0, 0, .0, DARKOAK), hit(.2, 1.1, .24, 0, 0, 0), b(.20, .06, .26, 0, 0, 0, IRON), b(.05, .34, .025, -.0, .92, -.11, IRON), b(.05, .34, .025, -.0, .92, .11, IRON), b(.03, .03, .03, 0, 3.52, 0, BRASS), lathe([[.02, 0], [.04, 0], [.04, .03], [.02, .03]], 0, 3.50, 0, BRASS, 12)], script=SCRIPTS + "winch"),
    C + "votives": votives(),
    C + "prie_dieu": prop([b(.60, .05, .54, 0, .115, .0, OAK, r=.010), b(.54, .115, .03, 0, 0, .235, OAK), s(.54, .84, .03, 0, .02, -.235, OAK), b(*PRIE, OAK, turn=[12, 0, 0]), lip(PRIE, 12, .58, OAK), b(.56, .035, .20, 0, .80, -.165, OAK), rested("Bible", PRIE, 12, .10, -.004, 5), rested("PrayerTan", PRIE, 12, -.13, .028, -9), *recess(.15, .60, 0, .18, -.220)]
        + [prism([[-.255, 0], [.20, 0], [.20, .06], [.13, .12], [.04, .22], [-.01, .36], [-.02, .52], [.02, .66], [.05, .74], [.05, .835], [-.255, .835]], .038, side * .275, 0, 0, OAK, turn=[0, -90, 0]) for side in (-1, 1)] + [hit(.54, .2, .5, 0, 0, 0)], models=[made_of("kneeling_pad_nave", 0, .189, .1)],
        seats=[{"at": [0, .30, .10], "yaw": 180, "size": [.55, .9, .5]}]),
    C + "font": font(), C + "font_book": prop(book_stand() , script=SCRIPTS + "font_book"),
    C + "west_doors": west_doors(), C + "pulpit": pulpit(),
    C + "hymn_board": hymn_board(),
    C + "round_desk": prop([b(.92, .06, .50, 0, 0, 0, DARKOAK), s(.84, .92, .40, 0, .06, 0, OAK), b(.90, .035, .48, 0, 1.06, .0, OAK, turn=[20, 0, 0]), b(.90, .04, .025, 0, .985, .225, OLDOAK, turn=[20, 0, 0]), prism([[-.20, 0], [.20, 0], [.20, .15], [-.20, .02]], .80, 0, .97, 0, DARKOAK, turn=[0, 90, 0]), b(.94, .04, .13, 0, 1.145, -.20, OLDOAK)]
        + [q for x in (-.20, .20) for q in recess(.17, .78, x, .14, .20)] + [b(.40, .004, .49, 0, 1.095, .0, COBALT_CLOTH, turn=[20, 0, 0])]
        + [lathe([[0, 0], [.045, 0], [.048, .012], [.015, .018], [.014, .05], [.022, .055], [.022, .06], [0, .06]], .37, 1.185, -.20, BRASS, 12), lathe([[0, 0], [.013, 0], [.012, .10], [.007, .105], [0, .10]], .37, 1.24, -.20, WAX, 8)]
        + [lathe([[0, 0], [.028, 0], [.032, .03], [.02, .045], [0, .045]], -.36, 1.185, -.20, "#1c2a55 r0.15", 10), tube([[0, .03, 0], [.03, .10, -.01], [.07, .17, -.01]], .003, "#e6e0d0 r0.8", -.36, 1.185, -.20, sides=4)] + [hit(.9, 1.1, .44, 0, 0, 0)], script=SCRIPTS + "round_book"),
    C + "guide": prop(book_stand(.70, 1.06, False), script=SCRIPTS + "guide"),
    C + "alms": prop([hit(.30, .12, .30, 0, 0, 0), hit(.15, .7, .15, 0, .12, 0), hit(.29, .30, .25, 0, .79, 0)], models=[fitting("alms")], script=SCRIPTS + "alms"),
    C + "staff": prop([b(.40, .10, .03, 0, 1.30, .015, OAK), b(.40, .06, .14, 0, 0, .07, OAK), b(.40, .02, .02, 0, 1.40, .02, OLDOAK), hit(.4, 1.2, .1, 0, 0, .05)] + [tube([[x - .03, 1.34, .03], [x - .03, 1.33, .10], [x + .03, 1.33, .10], [x + .03, 1.34, .03]], .006, IRON, sides=5) for x in (-.10, .10)], script=SCRIPTS + "staff"),
    C + "chair": prop([s(.50, .045, .46, 0, .425, 0, OAK), s(.50, .72, .035, 0, .47, -.215, OAK), prism([[-.27, 0], [.27, 0], [.20, .08], [.05, .10], [0, .18], [-.05, .10], [-.20, .08]], .045, 0, 1.18, -.215, OLDOAK), *recess(.14, .56, 0, .56, -.1975)] + [b(.05, .43, .05, x, 0, z, DARKOAK) for x in (-.22, .22) for z in (-.20, .20)] + [prism([[-.22, 0], [.235, 0], [.225, .10], [.19, .15], [.205, .20], [.24, .225], [.24, .255], [.20, .27], [-.22, .27], [-.22, .22], [.10, .20], [.12, .15], [.05, .07], [-.22, .05]], .045, x, .46, 0, OAK, turn=[0, -90, 0]) for x in (-.235, .235)], models=[made_of("pad_nave_chair", 0, .469, .01)], seats=[{"at": [0, .515, .02], "size": [.5, 1.1, .5]}]),
    C + "board": prop([b(1.30, .92, .03, 0, 0, .015, "#26406e r0.98"), b(1.40, .06, .06, 0, .92, .03, OAK), b(1.40, .05, .06, 0, -.05, .03, OAK), prism([[-.62, 0], [.62, 0], [0, .24]], .04, 0, .98, .02, OAK)] + [b(.06, .92, .05, side * .67, 0, .025, OAK) for side in (-1, 1)]),
    C + "table": prop(table(1.30, .42, .78), models=[fitting("leaflets", .47, .78, .02, 6), fitting("leaflets", .24, .78, -.02, -3)]),
    C + "bench": prop([s(1.7, .05, .36, 0, .41, 0, OAK), b(1.6, .08, .03, 0, .33, .12, DARKOAK), b(1.4, .04, .04, 0, .14, 0, DARKOAK)] + [prism([[-.17, 0], [-.06, 0], [0, .08], [.06, 0], [.17, 0], [.14, .20], [.16, .41], [-.16, .41], [-.14, .20]], .06, x, 0, 0, OAK, turn=[0, 90, 0]) for x in (-.70, .70)], models=[made_of("pad_nave_bench", 0, .459, 0)], seats=[{"at": [x, .495, 0], "size": [.6, 1.0, .5]} for x in (-.45, .45)]),
    C + "tablet_keys": tablet("keys"), C + "tablet_wide": tablet("wide"), C + "tablet_tall": tablet("tall"), C + "tablet_small": tablet("small"),
    C + "virgin": prop([hit(.9, .64, .74, 0, 0, 0), hit(.6, 1.4, .46, 0, .64, 0)], models=[stone_of("pedestal_wide"), stone_of("honor", 0, .84, -.385), model(MARBLES, 0, .64, -.02, 0, only=["madonna"])], script=SCRIPTS + "plate"),
    C + "pieta": prop([hit(.9, .64, .74, 0, 0, 0), hit(.7, 1.2, .5, 0, .64, 0)], models=[stone_of("pedestal_wide"), model(MARBLES, 0, .64, 0, 0, only=["pieta"])], script=SCRIPTS + "plate"),
    C + "anne": statue(PAINTED, "anne", "slim", .92, (.50, .46)), C + "veronica": statue(PAINTED, "veronica", "slim", .92, (.50, .46)),
    C + "crucifix": prop([hit(.5, 1.3, .1, 0, 0, .05)], models=[{**model("cathedral_cloister_crucifix", 0, 0, .135, 0, .9)}]),
    C + "nativity": nativity_table(),
}


# --- Where it all goes --------------------------------------------------------------------------

def place():
    a = []
    put = lambda id, kind, x, z, yaw=0, y=None, **k: a.append({**P("nave_" + id, C + kind, x, z, yaw, y, **k), "storey": NAVE})
    doc = lambda id, text, x, z, y, yaw=0, **k: a.append(paper(f"nave_{id}", x, z, yaw, y, f"cathedral_nave/{text}", NAVE, **k))
    flames = [] # x, y, z and height of every flame that always burns

    # Pews, the lights at their ends, and the things in them
    for side, rows, z in (("north", NORTH_ROWS, NORTH_PEWS), ("south", SOUTH_ROWS, SOUTH_PEWS)):
        for i, x in enumerate(rows):
            put(f"pew_{side}_{i + 1}", "pew_b" if (i + (side == "south")) % 2 else "pew", x, z, 90)
    put("pew_front", "pew_front", FRONT + PITCH - .24, NORTH_PEWS, 90)
    put("pew_things", "pew_things", 0, 0, north=NORTH_ROWS, south=SOUTH_ROWS, north_z=rn(NORTH_PEWS), south_z=rn(SOUTH_PEWS), pitch=PITCH)
    ends = [(x - .13, 7.445 + .06) for x in NORTH_ROWS[::2]] + [(x - .13, 8.855 - .06) for x in SOUTH_ROWS[::2]]
    for i, (x, z) in enumerate(ends):
        z = 7.49 if z < MIDDLE else 8.81 # Beside the pew's end, so that the way into the row stays free
        put(f"pricket_{i + 1}", "pricket", x, z)
        flames.append((x, 1.488, z, .075))
    # Coronas down the nave. The one opposite the elevator comes down on its winch.
    for i, x in enumerate(CORONAS):
        put(f"corona_{i + 1}", "corona", x, MIDDLE, y=CORONA_Y)
        flames += [(x + p[0], CORONA_Y + p[1], MIDDLE + p[2], .085) for p in CORONA_FLAMES]
    put("corona_low", "corona_low", 0, MIDDLE, y=CORONA_Y)
    put("winch", "winch", 1.33, SOUTH_LINE, -90, corona=[rn(MIDDLE - SOUTH_LINE), CORONA_Y, 1.33], wicks=[[rn(c) for c in p] for p in CORONA_FLAMES])
    # Opposite the elevator, the Nativity. Beside it the Virgin and Child, with candles and a kneeler.
    put("nativity", "nativity", 0, 14.42, 180)
    flames += [(x, 1.232, 14.28, .06) for x in (-.66, .66)]
    doc("nativity_card", "nativity", 1.12, 14.80, 1.22, 180, standing=True, fixed=True)
    put("virgin", "virgin", -1.9, 14.42, 180, lines=[[.052, "MOTHER AND CHILD"], [.036, "“Behold the handmaid of the Lord.”"], [.030, "Luke 1:38"]], at=[0, .49, .312])
    put("prie_dieu", "prie_dieu", -1.9, 13.46, 0)
    put("votives", "votives", -3.8, 14.42, 180)
    doc("candle_card", "candles", -5.0, 14.80, 1.28, 180, standing=True, fixed=True)
    # The verger's book and the guide, seen from the elevator, with their backs to the arcade
    put("round_desk", "round_desk", -2.92, 4.46, 180)
    flames.append((-2.92 + .37, 1.35, 4.46 + .20, .06))
    put("guide", "guide", 2.80, 4.46, 180)
    # The Stations of the Cross, one to a pier
    along = [5.7, 1.9, -1.9, -5.7, -9.5, -13.3, -16.65]
    for i in range(14):
        put(f"station_{i + 1}", "station", along[i] if i < 7 else along[13 - i], NORTH_LINE - .425 if i < 7 else SOUTH_LINE + .425, 180 if i < 7 else 0, 1.02, number=i + 1)
    put("crucifix", "crucifix", -1.9, NORTH_LINE + .425, 0, 1.16)
    # The pulpit and hymn boards. The great Bible at 0.58, 6.35 is the `bible` area's.
    put("pulpit", "pulpit", *PULPIT)
    put("hymn_board_north", "hymn_board", -5.7, 5.325, 0, 1.62, rows=[61, 67, 27])
    put("hymn_board_south", "hymn_board", -5.7, 10.975, 180, 1.62, rows=[61, 67, 27])
    # The labyrinth
    put("labyrinth", "labyrinth", *LABYRINTH)
    doc("labyrinth_card", "labyrinth", -14.02, 5.32, 1.25, 0, standing=True, fixed=True)
    # The font and its book
    put("font", "font", *FONT)
    put("font_book", "font_book", *FONT_BOOK, 180 + 25)
    doc("font_note", "font_note", -15.30, 14.80, 1.32, 180, standing=True, fixed=True)
    put("bench_font", "bench", -14.975, 14.45, 180)
    # West doors and what stands by them
    put("west_doors", "west_doors", -19.85, MIDDLE, 90)
    put("staff", "staff", -19.85, 5.75, 90)
    put("chair", "chair", -19.45, 5.02, 90)
    put("alms", "alms", -19.55, 10.65, 90)
    doc("alms_card", "alms", -19.83, 10.65, 1.50, 90, standing=True, fixed=True)
    put("pieta", "pieta", -19.42, 2.75, 90, lines=[[.052, "THE BODY OF CHRIST"], [.040, "in the arms of his mother"], [.032, "John 19:38-40"]], at=[0, .47, .312])
    put("prie_dieu_pieta", "prie_dieu", -18.42, 2.75, 270)
    doc("pieta_card", "pieta", -19.83, 3.55, 1.30, 90, standing=True, fixed=True)
    put("board", "board", -17.55, 1.46, 0, 1.12)
    for id, x, y in (("times", -18.00, 1.61), ("christmas", -17.67, 1.635), ("rota", -17.37, 1.65), ("choir", -17.08, 1.68)):
        doc(f"notice_{id}", id, x, 1.502, y, 0, standing=True, fixed=True)
    put("table", "table", -17.55, 1.72)
    doc("service", "service", -17.19, 1.72, .832)
    doc("welcome", "welcome", -17.83, 1.74, .782, 6)
    # Benches in the south aisle, statues between them, and memorials
    put("bench_a", "bench", -7.6, 14.48, 180)
    put("bench_b", "bench", -11.4, 14.48, 180)
    put("veronica", "veronica", -5.7, 14.56, 180, lines=[[.042, "SAINT VERONICA"]], at=[0, .56, .242])
    put("anne", "anne", -9.5, 14.56, 180, lines=[[.042, "SAINT ANNE"], [.030, "and her daughter Mary"]], at=[0, .58, .242])
    for who, kind, x, z, yaw in (("dedication", "keys", -3.7, 1.45, 0), ("arden", "tall", -6.3, 1.45, 0), ("war", "wide", 3.7, 1.45, 0), ("hallam", "small", 6.3, 1.45, 0), ("margaret", "small", -13.3, 14.85, 180)):
        put(f"tablet_{who}", "tablet_" + kind, x, z, yaw, 1.72, who=who, slab=list(TABLETS[kind]))
    put("flames", "flames", 0, 0, points=[rn(c) for p in flames for c in p])

    g = lambda id, *q, **k: glow("nave_" + id, *q, **{"storey": NAVE, **k})
    lights = [g("votives", -3.4, 13.7, 1.6, 1.1, 4.6), g("nativity", 0, 13.6, 1.7, .9, 3.6), g("tablets", -5.0, 2.6, 2.6, .6, 4.0), g("tablets_east", 5.0, 2.6, 2.6, .6, 4.0), g("pieta", -18.5, 3.2, 2.0, .5, 3.0), g("pew_light", -2.9, MIDDLE, 1.75, .5, 3.4, rep=(3, 1, -1.96, 0)), g("desk", -2.6, 3.7, 1.7, .35, 2.6), g("font", -18.1, 12.2, 2.9, .8, 4.6), g("doors", -18.6, MIDDLE, 2.9, .8, 5.0), g("porch", -15.4, MIDDLE, 3.1, .7, 5.0),
              g("board", -18.0, 2.6, 2.5, .5, 3.6), g("pulpit", -2.0, 9.6, 3.0, .5, 3.4), g("south_aisle", -11.4, 13.0, 2.9, .5, 4.6, rep=(3, 1, 3.8, 0)), g("labyrinth", LABYRINTH[0], MIDDLE, 2.6, .5, 5.0)]
    return {"props": a, "lights": lights}


VIEWS = [
    {"name": "arrival", "level": 76, "at": [0, 1.67, 1.9], "yaw": 180, "pitch": 4},
    {"name": "east", "level": 76, "at": [-14.9, 1.67, 8.15], "yaw": 270, "pitch": 6},
    {"name": "west", "level": 76, "at": [1.6, 1.67, 8.15], "yaw": 90, "pitch": 6},
    {"name": "nativity", "level": 76, "at": [-.4, 1.67, 12.3], "yaw": 180, "pitch": -8},
    {"name": "virgin", "level": 76, "at": [-2.7, 1.67, 12.35], "yaw": 180, "pitch": -4},
    {"name": "stations", "level": 76, "at": [-3.8, 1.67, 13.4], "yaw": 60, "pitch": -2},
    {"name": "station", "level": 76, "at": [-5.7, 1.60, 3.5], "yaw": 180, "pitch": -2},
    {"name": "crucifix", "level": 76, "at": [-2.6, 1.67, 8.15], "yaw": 345, "pitch": 6},
    {"name": "wall", "level": 76, "at": [-4.9, 1.67, 3.3], "yaw": 0, "pitch": 2},
    {"name": "war", "level": 76, "at": [4.5, 1.67, 3.4], "yaw": 0, "pitch": 2},
    {"name": "statues", "level": 76, "at": [-7.4, 1.67, 12.4], "yaw": 150, "pitch": 0},
    {"name": "narthex", "level": 76, "at": [-14.6, 1.67, 9.6], "yaw": 100, "pitch": 2},
    {"name": "doors", "level": 76, "at": [-17.6, 1.67, 7.6], "yaw": 90, "pitch": -4},
    {"name": "pieta", "level": 76, "at": [-17.2, 1.67, 3.5], "yaw": 72, "pitch": -6},
    {"name": "board", "level": 76, "at": [-17.6, 1.67, 3.3], "yaw": 0, "pitch": -4},
    {"name": "font", "level": 76, "at": [-15.9, 1.67, 13.6], "yaw": 84, "pitch": -4},
    {"name": "pulpit", "level": 76, "at": [-5.2, 1.67, 8.15], "yaw": 235, "pitch": 4},
    {"name": "labyrinth", "level": 76, "at": [-7.4, 3.5, 8.15], "yaw": 90, "pitch": -38},
    {"name": "pews", "level": 76, "at": [-6.6, 1.67, 8.15], "yaw": 325, "pitch": -20},
    {"name": "guide", "level": 76, "at": [2.8, 1.75, 3.7], "yaw": 180, "pitch": -48},
]
