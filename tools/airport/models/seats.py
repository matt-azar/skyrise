"""The rows of linked chairs: ribbed slings of black vinyl between cast frames, on a beam.

  python tools/airport/models/seats.py [picture]
"""
from shared import *

HALF = .278 # Of a sling's width.
THICK = .034


def side():
    """The sling's line from its front edge to its top, with a wave for each welded channel."""
    # [z, y] of the middle, front to top.
    bones = [Vector(p) for p in ((.285, .395), (.27, .435), (.225, .447), (.10, .437), (-.06, .422), (-.165, .425), (-.222, .465), (-.250, .55), (-.283, .72), (-.312, .88), (-.328, .955), (-.352, .968))]
    line = [bones[0]]
    for i in range(len(bones) - 1): # A smooth line through them all.
        a, b, c, d = (bones[max(0, min(len(bones) - 1, i + n))] for n in (-1, 0, 1, 2))
        for step in range(1, 9):
            t = step / 8
            line.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    gone = [0]
    for a, b in zip(line, line[1:]):
        gone.append(gone[-1] + (b - a).length)
    out = []
    waves = 13
    for i in range(waves * 2 + 1):
        want = gone[-1] * i / (waves * 2)
        n = next(k for k in range(1, len(gone)) if gone[k] >= want - 1e-9)
        t = (want - gone[n - 1]) / (gone[n] - gone[n - 1])
        at = line[n - 1].lerp(line[n], t)
        way = (line[n] - line[n - 1]).normalized()
        out.append((at, Vector((way.y, -way.x)), i % 2)) # The way out of the seat's face, and valley or crest.
    return out


def sling(x):
    spine = side()
    rows = []
    for at, out, crest in spine:
        out = -out if out.y < -.2 or (abs(out.y) <= .2 and out.x < 0) else out
        up = THICK / 2 + (.0085 if crest else -.0055)
        rows.append([(x + px, at.y + out.y * h, at.x + out.x * h) for px, h in ((-HALF, 0), (-HALF + .012, up * .75), (-HALF + .05, up), (HALF - .05, up), (HALF - .012, up * .75), (HALF, 0), (HALF - .02, -THICK / 2), (-HALF + .02, -THICK / 2))])
    skin = grid(rows, "airport_grain", closed=True, crease=70)
    on(skin, "airport_grain", "#2b2c2f")
    seams = [(at.y, at.x) for at, _, crest in spine if not crest]
    wear(skin, lambda p: 1 - min(math.hypot(p.y - y - (THICK / 2 if p.z > -.2 else 0), p.z - z) for y, z in seams) / .016, "#0b0b0c", .85)
    # Sat on: a little paler and smoother in the middle.
    return wear(skin, lambda p: 1 - ((p.x - x) / .2) ** 2 - abs(p.z - .04) / .3 if p.y < .5 else 0, "#46474a", .5)


def frame(x):
    """A cast L with an arm over it, and the pad on the arm."""
    bar = [(x, .372, .26), (x, .392, .10), (x, .385, -.12), (x, .43, -.235), (x, .60, -.285), (x, .88, -.34)]
    arm = [(x, .388, .20), (x, .47, .225), (x, .60, .235), (x, .645, .19), (x, .652, 0), (x, .645, -.19), (x, .60, -.285)]
    parts = [tube(bar, .0125, ALUMINUM, sides=6, smooth=1), tube(arm, .0105, ALUMINUM, sides=6, smooth=2)]
    pad = on(box((.046, .024, .33), (x, .650, .02), "#ffffff", r=.010, steps=1), "airport_grain", "#1d1e20")
    return parts + [pad]


def row():
    out = []
    for i in range(4):
        out.append(sling((i - 1.5) * .6))
    for i in range(5):
        x = (i - 2) * .6
        out += frame(x)
        out.append(box((.05, .05, .09), (x, .335, 0), ALUMINUM, r=.008, steps=1))
    out.append(box((2.46, .052, .07), (0, .315, 0), "#2b2c2e r0.4 m0.55", r=.008, steps=1))
    for end in (-1, 1):
        out.append(panel((.012, .056, .074), (end * 1.236, .313, 0), "airport_grain", "#0e0e0f"))
    return out


FOOT = "#6d6e6c r0.4 m0.55"


def foot(deep):
    """A post and a long foot, for a row or for two back to back."""
    out = []
    for x in (-.9, .9):
        out.append(box((.055, .30, .055), (x, .02, 0), FOOT, r=.010, steps=1))
        half = deep / 2
        out.append(cut_out([(-half, 0), (half, 0), (half, .016), (half - .04, .022), (.05, .044), (-.05, .044), (-half + .04, .022), (-half, .016)], .050, FOOT, at=(x, 0, 0), turn=(0, 90, 0), r=.004))
        for end in (-1, 1):
            out.append(lathe([(0, 0), (.026, 0), (.026, .006), (0, .006)], "#141415 r0.4 m0.55", at=(x, 0, end * (half - .03)), sides=8))
        if deep > 1:
            out.append(box((.05, .045, .62), (x, .322, 0), FOOT, r=.006, steps=1))
    return out


start()
one = row()
shade(one, reach=.1, strength=.55, rays=12)
single, double = foot(.52), foot(1.16)
if sys.argv[1:]:
    for thing in double:
        thing.hide_render = True
    seen(sys.argv[1], at=(1.5, 1.35, 1.7), to=(.35, .5, 0), size=(1100, 700), zoom=42)
export("art/models/airport_seats/seats.glb", {"row": one, "foot": single, "foot_double": double})
