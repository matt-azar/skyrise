"""The Tail Light Lounge on level 61, and over it the Chuck Wagon buffet on level 62.

Lounge: the bar curves round a middle outside the wall (BAR), with the bartender on its inner side.
The stage fills the southeast corner. Buffet: the steam table stands against the kitchen's pass.
"""
from casino_kit import *

PROPS, VIEWS = {}, []
MIDNIGHT, CORAL_VINYL, RED = "#141c38 r0.7", "#c8452f r0.35", "#a3182a r0.3"
TAIL = "#ff4a38 r0.3 g1.7" # A lit tail light.
BAR = (16.1, -16.3) # What the bar curves round.
INNER, OUTER = 3.4, 4.0


def pol(r, a): return r * math.cos(math.radians(a)), r * math.sin(math.radians(a))


def slab(outline, y, thick, mat, solid=False):
    """A flat shape on the ground plan, [x, z] points, from height y up."""
    top, low = max(p[1] for p in outline), min(p[1] for p in outline)
    h = top - low
    return {**prism([[x, top - z] for x, z in outline], thick, 0, y + thick / 2 - h / 2, top - h / 2, mat, turn=[-90, 0, 0]), **({} if solid else {"solid": False})}


def sector(r0, r1, a0, a1, cz=0.0, cx=0.0, n=24):
    return [[cx + pol(r1, a0 + (a1 - a0) * i / n)[0], cz + pol(r1, a0 + (a1 - a0) * i / n)[1]] for i in range(n + 1)] + \
           [[cx + pol(r0, a1 + (a0 - a1) * i / n)[0], cz + pol(r0, a1 + (a0 - a1) * i / n)[1]] for i in range(n + 1)]


def fin(length, height, depth, x, y, z, mat, flip=False, turn=None):
    """A car's tail fin, rising toward its back, which is at +x (or -x with flip)."""
    shape = [[0, 0], [1, 0], [1.0, .2], [1.1, 1], [.97, .86], [.6, .5], [.3, .34], [0, .26]]
    s_ = -1 if flip else 1
    pts = [[s_ * (px - .5) * length, py * height] for px, py in shape]
    return prism(pts if not flip else pts[::-1], depth, x, y, z, mat, turn=turn)


def bullet(r, x, y, z, turn=(90, 0, 0)):
    """A red bullet lens in a chrome ring, pointing to +z."""
    return [lathe([[0, 0], [r * 1.25, 0], [r * 1.3, r * .3], [r, r * .45], [0, r * .45]], x, y, z, "chrome", sides=14, turn=list(turn)),
            lathe([[0, 0], [r, 0], [r * .85, r * .9], [r * .4, r * 1.6], [0, r * 1.75]], x, y, z + r * .55, TAIL, sides=12, turn=list(turn))]


# --- The bar

def bar():
    cz, q = -INNER, []
    a0, a1 = 25, 121
    q.append(slab(sector(INNER, OUTER, a0, a1, cz), 1.05, .04, "#ecdcb6 r0.25"))
    for r in (INNER - .003, OUTER + .003):
        q.append(tube([[pol(r, a)[0], 1.07, cz + pol(r, a)[1]] for a in range(a0, a1 + 1, 5)], .022, "chrome", sides=6))
    n = 22
    step = (a1 - a0) / n
    for i in range(n):
        a = a0 + step * (i + .5)
        x, z = pol(3.84, a)
        q.append(b(2 * 3.88 * math.sin(math.radians(step / 2)) + .004, .8, .07, x, .17, cz + z, CORAL_VINYL if i % 2 else MIDNIGHT, r=.028, turn=[0, 90 - a, 0]))
        x, z = pol(3.44, a)
        q.append(b(2 * 3.46 * math.sin(math.radians(step / 2)), 1.05, .03, x, 0, cz + z, WALNUT, turn=[0, 90 - a, 0]))
    for y, r, rad, mat in ((.99, 3.9, .014, "chrome"), (.15, 3.89, .014, "chrome"), (.05, 3.8, .016, "#ff5a42 g1.6"), (.2, 4.1, .022, BRASS)):
        q.append(tube([[pol(r, a)[0], y, cz + pol(r, a)[1]] for a in range(a0 + 1, a1, 5)], rad, mat, sides=6))
    for a in range(a0 + 8, a1, 19):
        x, z = pol(4.1, a); x1, z1 = pol(3.86, a)
        q.append(tube([[x, .2, cz + z], [x1, .2, cz + z1]], .012, BRASS, sides=5))
    for a in (a0, a1): # The ends wear fins.
        x, z = pol(3.7, a)
        q.append(b(.62, 1.05, .05, x, 0, cz + z, MIDNIGHT, turn=[0, -a, 0]))
    # The bartender's side: a lower shelf in the middle.
    q.append(slab(sector(2.98, INNER, 71, 109, cz, n=10), .885, .035, "#c9ccd0 r0.3 m0.7"))
    q.append(tube([[pol(2.97, a)[0], .9, cz + pol(2.97, a)[1]] for a in range(71, 110, 4)], .018, "chrome", sides=6))
    for i in range(7):
        x, z = pol(3.0, 73 + i * 34 / 6)
        q.append(b(.34, .84, .025, x, .04, cz + z, WALNUT, turn=[0, 90 - (73 + i * 34 / 6), 0]))
    for i in range(12):
        a = a0 + (a1 - a0) * (i + .5) / 12
        x, z = pol(3.7, a)
        q.append({**hit(.66, 1.08, .56, x, 0, cz + z), "turn": [0, 90 - a, 0]})
    q.append(hit(2.02, .9, .42, 0, 0, -.18))
    return q


def bottle(x, y, z, tall, r, glass, label, kind=0):
    """One of five shapes: round shoulders, long neck, squat flask, sloped wine and decanter. `tall` is where the shoulder begins."""
    n, top = .0125, tall + r + .06
    body = [
        [[r * .9, 0], [r, .006], [r, tall], [r * .93, tall + r * .3], [r * .7, tall + r * .6], [n * 1.5, tall + r * .82], [n, tall + r], [n, top - .014]],
        [[r * .92, 0], [r, .006], [r * .97, tall * .8], [r * .8, tall * .98], [r * .45, tall + r * .5], [n * 1.1, tall + r * 1.1], [n, top - .014]],
        [[r * 1.0, 0], [r * 1.1, .008], [r * 1.12, tall * .5], [r * 1.02, tall * .86], [r * .6, tall + r * .3], [n * 1.3, tall + r * .5], [n, tall + r * .7], [n, top - .014]],
        [[r * .92, 0], [r, .005], [r, tall * .78], [r * .86, tall], [r * .55, tall + r * .6], [n * 1.25, tall + r * 1.2], [n * 1.1, top - .014]],
        [[r * .7, 0], [r * .8, .01], [r * 1.12, tall * .28], [r * 1.1, tall * .5], [r * .72, tall * .85], [n * 1.7, tall + r * .3], [n * 1.2, tall + r * .8], [n * 1.6, top - .016]],
    ][kind]
    cap = [[n * 1.18, top - .016], [n * 1.25, top - .012], [n * 1.25, top + .012], [n, top + .016], [0, top + .017]] if kind != 4 else [[n * .8, top - .016], [n * .8, top], [n * 1.9, top + .012], [n * 2.1, top + .028], [n * 1.2, top + .044], [0, top + .048]]
    q = [lathe([[0, 0], *body, [0, top - .014]], x, y, z, glass, sides=12), lathe([[0, cap[0][1]], *cap], x, y, z, ("#1c1a18 r0.5", BRASS, "#7c1e26 r0.4", "#1c1a18 r0.5", glass)[kind], sides=10)]
    if kind != 4: # A paper label with a band of its own color round the neck.
        low, high, wide = (.2, .74, 1.0) if kind != 2 else (.16, .5, 1.12)
        q.append(lathe([[r * wide + .0012, tall * low], [r * wide + .0012, tall * high]], x, y, z, label, sides=12))
        q.append(lathe([[n * 1.12, top - .034], [n * 1.12, top - .018]], x, y, z, label, sides=8))
    return q


def backbar():
    q = [s(4.2, .92, .42, 0, 0, .21, WALNUT), b(4.24, .035, .45, 0, .92, .22, "#ecdcb6 r0.25"), b(4.2, .02, .02, 0, .86, .43, "chrome")]
    for i in range(6):
        q += [b(.66, .7, .02, -1.75 + i * .7, .1, .425, MIDNIGHT, r=.008), b(.1, .02, .03, -1.75 + i * .7, .7, .44, BRASS)]
    q.append(b(3.6, 1.5, .03, 0, 1.05, .02, "#1a0f24 r0.6"))
    glow = ["#ff7a52 r1 g0.9", "#ff9a5a r1 g0.8", "#ff7a52 r1 g0.9"]
    glasses = ["#8a4a16 r0.1 g0.25", "#4f8f78 r0.1 g0.25", "#a3182a r0.1 g0.25", "#c9b03a r0.1 g0.25", "#1c57c8 r0.1 g0.3", "#cfd2c4 r0.1 g0.2", "#5a1a16 r0.1 g0.2", "#c8641c r0.1 g0.3"]
    papers = ["#efe6cc r0.8", "#1b2340 r0.8", "#d9a441 r0.7", "#7c1e26 r0.8"]
    for k in range(3):
        y, wide = 1.12 + k * .46, 3.5 - k * .35
        q += [b(wide, .02, .2, 0, y, .14, "#e6eef0 r0.1 m0.3"), b(wide - .1, .3, .012, 0, y + .06, .04, glow[k]), b(wide, .012, .012, 0, y + .004, .245, BRASS)]
        count = 17 - k * 2
        for i in range(count):
            m = (i * 7 + k * 5)
            q += bottle((i - (count - 1) / 2) * (wide - .3) / count, y + .02, .14, (.17, .13, .2, .15, .11)[m % 5], (.034, .042, .03, .038, .046)[m % 5], glasses[(m * 3 + k) % 8], papers[(m + k) % 4], (0, 3, 1, 2, 4)[(i * 3 + k) % 5])
    # Two fins, back to back, with tail lights: the lounge's mark.
    for sx in (-1, 1):
        q += [fin(.55, 1.65, .05, sx * 1.93, 1.0, .1, CORAL_VINYL, flip=sx < 0), fin(.5, 1.5, .06, sx * 1.93, 1.03, .1, RED, flip=sx < 0)]
        q += bullet(.05, sx * 2.06, 1.32, .13) + bullet(.05, sx * 2.06, 1.52, .13)
    return q


def stool():
    return [lathe([[0, 0], [.21, 0], [.21, .012], [.05, .035], [.03, .06], [.03, .66], [.05, .7], [0, .7]], 0, 0, 0, "chrome", sides=18),
            lathe([[0, 0], [.15, 0], [.185, .02], [.19, .06], [.17, .09], [0, .1]], 0, .69, 0, CORAL_VINYL, sides=18), lathe([[.188, 0], [.194, .008], [.188, .016]], 0, .705, 0, "chrome", sides=18),
            tube([[pol(.15, a)[0], .3, pol(.15, a)[1]] for a in range(0, 361, 30)], .009, "chrome", sides=5), tube([[-.15, .3, 0], [.15, .3, 0]], .008, "chrome", sides=5), hit(.3, .72, .3, 0, 0, 0)]


# --- Furniture

def booth(vinyl, shell):
    """Two benches facing each other along x, their ends against a wall at -z."""
    q = []
    for sx in (-1, 1):
        q += [s(.5, .4, 1.14, sx * .68, .05, 0, shell, r=.02), b(.5, .1, 1.12, sx * .66, .4, 0, vinyl, r=.04), s(.12, .78, 1.14, sx * .9, .42, 0, vinyl, r=.045)]
        for i in range(5):
            q.append(b(.03, .66, .19, sx * .84, .48, -.45 + i * .225, vinyl, r=.014))
        # The end of the bench is a fin with a light in it.
        q += [fin(.62, 1.24, .035, sx * .68, .04, .59, shell, flip=sx < 0), fin(.52, 1.02, .04, sx * .68, .07, .592, "chrome", flip=sx < 0), fin(.48, .96, .045, sx * .68, .08, .593, vinyl, flip=sx < 0)] + bullet(.03, sx * .87, .62, .62)
    q += [slab([[-.31, -.56], [.31, -.56], [.31, .4], [.2, .54], [-.2, .54], [-.31, .4]], .72, .035, "#ecdcb6 r0.25"), tube([[-.31, .737, -.56], [-.31, .737, .4], [-.2, .737, .54], [.2, .737, .54], [.31, .737, .4], [.31, .737, -.56]], .018, "chrome", sides=6),
          lathe([[0, 0], [.2, 0], [.2, .015], [.04, .05], [.03, .1], [.03, .72], [0, .72]], 0, 0, 0, "chrome", sides=16), hit(.6, .75, 1.05, 0, 0, 0)]
    return q


BOOTH_SEATS = [{"at": [sx * .6, .5, z], "yaw": -90 * sx, "size": [.5, 1.0, .5]} for sx in (-1, 1) for z in (-.28, .27)]


def tub():
    return [lathe([[0, 0], [.27, 0], [.3, .05], [.31, .28], [0, .3]], 0, .14, 0, CORAL_VINYL, sides=18), b(.5, .1, .48, 0, .36, .02, MIDNIGHT, r=.045),
            slab(sector(.27, .35, 175, 365, 0, n=16), .3, .42, CORAL_VINYL), tube([[pol(.31, a)[0], .73, pol(.31, a)[1]] for a in range(175, 366, 19)], .035, CORAL_VINYL, sides=6),
            *splayed_legs(.46, .46, .17), hit(.62, .42, .6, 0, 0, 0)]


def cocktail_table():
    return [lathe([[0, 0], [.17, 0], [.17, .012], [.03, .05], [.022, .1], [.022, .6], [.06, .64], [0, .64]], 0, 0, 0, BRASS, sides=16), lathe([[0, 0], [.33, 0], [.34, .012], [.33, .026], [0, .026]], 0, .635, 0, "#ecdcb6 r0.25", sides=24),
            lathe([[.335, 0], [.345, .01], [.335, .02]], 0, .638, 0, "chrome", sides=24), b(.16, .001, .16, 0, .661, 0, CORAL, turn=[0, 45, 0]), hit(.55, .66, .55, 0, 0, 0)]


def screen_of_fins(n=6):
    """A low screen of fins on a planter's edge, along x."""
    w = n * .34
    q = [s(w + .06, .32, .22, 0, 0, 0, WALNUT, r=.02), b(w + .08, .02, .24, 0, .32, 0, BRASS), b(w, .02, .18, 0, .325, 0, "#2a1c16 r1")]
    for i in range(n):
        q.append(fin(.36, 1.0, .03, (i - (n - 1) / 2) * .34, .34, i % 2 * .003, [CORAL_VINYL, MIDNIGHT, "#2fa39b r0.45"][i % 3]))
        q += bullet(.024, (i - (n - 1) / 2) * .34 + .13, .72, .02)
    q.append(hit(w, 1.2, .12, 0, 0, 0))
    return q


def beads(w=1.7, strands=22):
    q = [b(w + .1, .06, .08, 0, 2.42, 0, BRASS), s(.07, 2.45, .09, -w / 2 - .05, 0, 0, WALNUT), s(.07, 2.45, .09, w / 2 + .05, 0, 0, WALNUT)]
    paints = [CORAL, "#d9a441 r0.35 m0.6", "#2fa39b r0.3", "#ecdcb6 r0.4"]
    for i in range(strands):
        x = (i - (strands - 1) / 2) * w / strands
        long = 1.45 + .4 * abs(math.sin(i * .72)) # A swag along the bottom.
        q.append(b(.003, long, .003, x, 2.42 - long, 0, "#d9a441 r0.4 m0.5"))
        for k in range(8):
            y = 2.36 - (k + .5 * (i % 2)) * long / 8.2
            q.append({**sph(.026, .034, .026, x, y, 0, paints[(k + i) % 4], sides=6)})
    return q


def stage():
    r, q = 3.7, []
    out = [[0, 0]] + [[-r * math.cos(math.radians(a)), -r * math.sin(math.radians(a))] for a in range(0, 91, 6)]
    q.append(slab(out, 0, .16, MIDNIGHT))
    q.append(slab([[x * .995, z * .995] for x, z in out], .16, .02, "maple"))
    q.append(tube([[x, .165, z] for x, z in out[1:]], .02, BRASS, sides=6))
    q.append(tube([[x * 1.004, .05, z * 1.004] for x, z in out[1:]], .012, "#ff5a42 g1.6", sides=6))
    for a in range(9, 90, 12):
        x, z = -r * math.cos(math.radians(a)), -r * math.sin(math.radians(a))
        q.append(lathe([[0, 0], [.035, 0], [.03, .04], [0, .05]], x * .98, .18, z * .98, "#ffc978 g2", sides=8))
    # Solid in strips, so that its edge is where it looks.
    n = 14
    for i in range(n):
        x1 = r * (i + 1) / n
        x0 = r * i / n
        deep = math.sqrt(max(r * r - ((x0 + x1) / 2) ** 2, .01))
        q.append(hit(r / n, .18, deep, -(x0 + x1) / 2, 0, -deep / 2))
    # A step up, since .18 is a lot in the dark.
    q += [s(.9, .09, .5, -1.64, 0, -3.42, WALNUT), b(.9, .012, .02, -1.64, .085, -3.665, BRASS)]
    # A curtain behind, in folds, across the corner's two walls.
    for wall_ in (0, 1):
        fold = []
        m = 44
        for i in range(m + 1):
            t = -.12 - (r - .25) * i / m
            fold.append([t, -.07 - .035 * math.cos(i * math.pi / 2 * 1.0)])
        back = [[p[0], -.02] for p in fold[::-1]]
        pts = fold + back
        q.append(slab(pts if wall_ == 0 else [[z, x] for x, z in pts][::-1], .2, 2.75, "#7c1a26 r0.85"))
    q += [b(3.6, .16, .16, -1.82, 2.92, -.09, WALNUT), b(.16, .16, 3.6, -.09, 2.92, -1.82, WALNUT)]
    for i in range(5):
        q += [starburst(.13 + .05 * (i % 2), .02, -.5 - i * .68, 2.1 + .25 * (i % 2), -.14, BRASS), starburst(.13 + .05 * (i % 2), .02, -.14, 2.1 + .25 * (i % 2), -.5 - i * .68, BRASS, turn=[0, 90, 0])]
    return q


def band_box():
    return [s(.44, .84, .26, 0, 0, -.02, WALNUT, r=.015), b(.46, .02, .28, 0, .84, -.02, BRASS), b(.38, .3, .02, 0, .48, .105, "#141c38 r0.5", r=.008), b(.36, .34, .012, 0, .08, .106, "#c9a45c r0.9"),
            *[b(.36, .008, .016, 0, .1 + i * .035, .108, WALNUT) for i in range(9)], *bullet(.02, -.15, .78, .11), *bullet(.02, .15, .78, .11), hit(.44, .84, .26, 0, 0, -.02)]


def smokes():
    q = [s(.86, 1.62, .34, 0, .1, 0, "#7c1e26 r0.35", r=.03), b(.82, .34, .05, 0, 1.42, .17, "#ffb878 g0.9", r=.02), b(.84, .46, .02, 0, 1.12, .165, "#141c38 r0.4"), b(.8, .03, .1, 0, 1.17, .2, "chrome"),
         b(.84, .02, .03, 0, 1.4, .18, "chrome"), b(.82, .16, .02, 0, .85, .17, "chrome"), b(.66, .2, .03, 0, .48, .165, "chrome", r=.01), b(.6, .15, .1, 0, .5, .15, "#17130f r0.6"), b(.6, .02, .12, 0, .48, .22, "chrome")]
    for sx in (-1, 1):
        q += [fin(.34, .55, .03, sx * .3, 1.72, 0, CORAL, flip=sx < 0), *bullet(.03, sx * .36, 1.86, .02), b(.05, .1, .3, sx * .36, 0, 0, "chrome")]
    return q


def phone_booth():
    q = [s(1.0, 2.35, .05, 0, 0, -.47, WALNUT), s(.05, 2.35, .95, -.5, 0, 0, WALNUT), s(.05, 2.35, .95, .5, 0, 0, WALNUT), s(1.06, .08, 1.0, 0, 2.32, 0, WALNUT), b(1.0, .02, .95, 0, 0, 0, "#ecdcb6 r0.5"),
         b(.95, .2, .06, 0, 2.12, .47, "#ffd9a0 g1.1"), b(.8, .025, .24, 0, .98, -.33, WALNUT), b(.88, 1.0, .012, 0, 1.08, -.44, "#c8452f r0.7"), b(.6, .02, .5, 0, 2.29, 0, "#ffe2b0 g1.2")]
    for x in (-.52, .52):
        q += [b(.03, 2.3, .04, x, 0, .48, BRASS), starburst(.16, .012, x * 1.03, 1.3, 0, BRASS, turn=[0, 90, 0])]
    for i in range(8):
        q.append(b(.012, .98, .01, -.38 + i * .108, 1.09, -.432, BRASS))
    return q


def phone():
    return [b(.24, .3, .09, 0, 0, 0, "#17130f r0.25", r=.02), b(.17, .1, .03, .02, .2, .045, "chrome", r=.01), lathe([[0, 0], [.055, 0], [.055, .012], [0, .014]], 0, .104, .05, "#ecdcb6 r0.4", sides=20, turn=[90, 0, 0]),
            b(.04, .02, .05, -.13, .19, .05, "chrome"), b(.04, .02, .05, -.13, .0, .05, "chrome"), tube([[-.12, .02, .05], [-.16, -.14, .06], [-.08, -.2, .06], [0, -.12, .04], [.02, 0, .03]], .006, "#17130f r0.5", sides=5)]


def wainscot(w=2.0):
    n = round(w / .25)
    q = [b(w, 1.1, .03, 0, 0, .015, MIDNIGHT), b(w, .05, .06, 0, 1.1, .03, CORAL_VINYL, r=.015), b(w, .1, .045, 0, 0, .022, WALNUT)]
    for i in range(n):
        q.append(b(w / n - .02, .9, .03, (i - (n - 1) / 2) * w / n, .14, .035, "#1c2648 r0.6", r=.013))
    return q


def fin_lamp():
    """A sconce: a pair of fins, back to back, and their lights."""
    q = [b(.1, .34, .03, 0, 0, .02, "chrome", r=.012)]
    for sx in (-1, 1):
        q += [fin(.34, .4, .03, sx * .2, 0, .05, CORAL_VINYL, flip=sx < 0), fin(.36, .43, .02, sx * .2, -.01, .045, "chrome", flip=sx < 0)] + bullet(.032, sx * .29, .16, .06)
    return q


def pendant():
    return [b(.006, .9, .006, 0, .3, 0, "#17130f r0.6"), lathe([[.03, .3], [.11, .02], [.13, 0], [.125, 0], [.1, .025], [.02, .29]], 0, 0, 0, CORAL_VINYL, sides=16), lathe([[0, 0], [.07, 0], [.08, .03], [.04, .1], [0, .12]], 0, .01, 0, "#ffd9a0 g2.2", sides=12), lathe([[.129, 0], [.135, .006], [.129, .012]], 0, 0, 0, "chrome", sides=16)]


# --- The Chuck Wagon

BLUE_ENAMEL, SKYBLUE, CANVAS = "#2b5f8a r0.35", "#8fc7c4 r0.6", "#efe2c4 r0.9"


def wheel(r, x, y, z, turn, mat=RED, spokes=10):
    """A wagon wheel in the x-y plane, before turning."""
    q = []
    def spin(px, py, pz):
        a = math.radians(turn)
        return [x + px * math.cos(a) + pz * math.sin(a), y + py, z - px * math.sin(a) + pz * math.cos(a)]
    q.append(tube([spin(r * math.cos(i * math.pi / 12), r * math.sin(i * math.pi / 12), 0) for i in range(25)], .032, mat, sides=6))
    for i in range(spokes):
        a = 2 * math.pi * i / spokes
        q.append(tube([spin(.07 * math.cos(a), .07 * math.sin(a), 0), spin(r * math.cos(a), r * math.sin(a), 0)], .015, "#d9a441 r0.5", sides=5))
    q.append(tube([spin(0, 0, -.06), spin(0, 0, .06)], .075, mat, sides=10))
    return q


def wagon():
    q = [s(5.3, .86, .8, 0, 0, 0, WALNUT, r=.01), b(5.34, .05, .86, 0, .87, 0, "#c9ccd0 r0.3 m0.7")]
    for i in range(9): # Boards along the front, like a wagon's bed.
        q.append(b(.56, .64, .02, -2.32 + i * .58, .14, .405, RED if i % 2 else "#8a1a22 r0.4"))
    q += [b(5.3, .035, .02, 0, .8, .41, BRASS), b(5.3, .035, .02, 0, .12, .41, BRASS), b(3.5, .075, .012, -.36, .845, .415, "#ecdcb6 r0.6")]
    # Tray rail
    for z in (.52, .6, .68):
        q.append(tube([[-2.6, .84, z], [2.6, .84, z]], .013, "chrome", sides=6))
    for x in (-2.4, -1.2, 0, 1.2, 2.4):
        q.append(b(.03, .04, .3, x, .8, .55, "chrome"))
    q.append(hit(5.3, .84, .32, 0, 0, .54))
    # Pans
    for i in range(10):
        x, z = -1.72 + (i % 5) * .68, (-.17 if i < 5 else .17)
        q += [b(.62, .012, .31, x, .918, z, "#e4e8ea r0.2 m0.8"), b(.56, .006, .25, x, .929, z, "#5a5f64 r0.4 m0.6")]
    q += [b(.44, .012, .3, 1.78, .92, .17, "#c9a45c r0.9"), b(.44, .012, .3, 1.78, .92, -.17, "#c9a45c r0.9")]
    # The glass over them and the lip that carries the cards
    for x in (-2.08, .32, 1.36):
        q.append(tube([[x, .92, .2], [x, 1.33, .2], [x, 1.52, -.05]], .012, "chrome", sides=6))
    q += [b(3.5, .05, .015, -.36, 1.31, .212, "#ecdcb6 r0.6"), b(3.44, .006, .3, -.36, 1.42, .08, "glass", turn=[37, 0, 0])]
    # The cover: hoops and canvas
    arch = [[.78 * math.cos(math.radians(a)), .72 * math.sin(math.radians(a))] for a in range(0, 181, 12)]
    shell = arch + [[x * .985, y * .98] for x, y in arch[::-1]]
    for x0, w in ((-1.55, 2.0), (.55, 2.0)):
        q.append(prism(shell, w + .1, x0, 2.12, .05, CANVAS, turn=[0, 90, 0]))
    for x in (-2.6, -1.55 + 1.05, .55 + 1.05):
        q.append(tube([[x, 2.12 + y, .05 - z] for z, y in [[p[0] * 1.02, p[1] * 1.02] for p in arch]], .022, WALNUT, sides=6))
    for x in (-2.6, 2.6):
        for z in (-.36, .36):
            q.append(s(.05, 1.22, .05, x, .92, z, WALNUT))
    for z in (-.72, .82):
        q.append(b(5.3, .06, .05, 0, 2.1, z, WALNUT))
    for x in (-2.6, 2.6):
        q.append(b(.05, .06, 1.6, x, 2.1, .05, WALNUT))
    # Lamps that keep it hot
    for x in (-1.72, -.36, 1.0, 2.42):
        q += [tube([[x, 2.12, 0], [x, 1.9, 0]], .008, "chrome", sides=5), lathe([[.13, 0], [.135, 0], [.05, .13], [.02, .15], [0, .15]], x, 1.76, 0, "chrome", sides=16), lathe([[0, 0], [.09, 0], [.05, .05], [0, .06]], x, 1.765, 0, "#ff8a4a g2.2", sides=12)]
    q += wheel(.5, -2.74, .52, .0, 90) + wheel(.5, 2.74, .52, .0, 90)
    return q


def sweets_counter():
    q = [s(3.0, .88, .62, 0, 0, 0, BLUE_ENAMEL, r=.015), b(3.04, .04, .66, 0, .88, 0, "#ecdcb6 r0.25"), b(3.0, .03, .015, 0, .8, .315, "chrome"), b(3.0, .1, .02, 0, 0, .3, INK)]
    for i in range(5):
        q.append(starburst(.13, .012, -1.2 + i * .6, .32, .318, "#ecdcb6 r0.5"))
    return q


def pie_case():
    q = [b(.62, .05, .62, 0, 0, 0, "chrome", r=.01), b(.62, .06, .62, 0, 1.06, 0, "chrome", r=.01), b(.5, .01, .5, 0, 1.05, 0, "#fff0d0 g1.6")]
    for sx in (-1, 1):
        for sz in (-1, 1):
            q.append(b(.025, 1.04, .025, sx * .29, .04, sz * .29, "chrome"))
        q.append(b(.004, 1.0, .56, sx * .3, .05, 0, "glass"))
    q += [b(.56, 1.0, .004, 0, .05, -.3, "glass"), hit(.6, 1.1, .6, 0, 0, 0), b(.4, .1, .02, 0, 1.12, .28, RED, r=.008), starburst(.09, .015, 0, 1.2, .28, BRASS)]
    return q


def urn():
    return [lathe([[0, 0], [.17, 0], [.17, .015], [.12, .06], [.1, .1], [.155, .16], [.165, .4], [.12, .5], [.04, .54], [.02, .6], [0, .61]], 0, 0, 0, "#c9ccd0 r0.2 m0.9", sides=24), tube([[0, .19, .15], [0, .19, .19], [0, .17, .195]], .012, "chrome", sides=6),
            b(.016, .06, .016, 0, .2, .175, "#17130f r0.4"), *[tube([[sx * .16, .36, 0], [sx * .21, .37, 0], [sx * .21, .27, 0], [sx * .163, .26, 0]], .01, BRASS, sides=6) for sx in (-1, 1)],
            cyl(.16, .008, 0, 0, .2, "#5a5f64 r0.5 m0.5"), hit(.3, .55, .3, 0, 0, 0)]


def soft_serve():
    return [b(.38, .3, .4, 0, .34, -.06, "#ecdcb6 r0.25", r=.03), b(.36, .36, .1, 0, 0, -.2, "#ecdcb6 r0.25", r=.02), b(.4, .03, .42, 0, 0, .0, "chrome", r=.01), b(.3, .008, .2, 0, .032, .1, "#5a5f64 r0.4 m0.6"), cyl(.05, .05, 0, .345, .13, "chrome"), cyl(.028, .03, 0, .325, .13, "chrome"),
            b(.32, .12, .01, 0, .48, .142, RED, r=.004), starburst(.05, .008, 0, .49, .15, "#ecdcb6 r0.5"), lathe([[0, 0], [.03, 0], [.1, .22], [.11, .23], [0, .23]], 0, .64, -.06, "#d49a52 r0.9", sides=14), lathe([[0, 0], [.12, 0], [.13, .05], [.09, .1], [.1, .13], [.05, .2], [.06, .22], [0, .3]], 0, .87, -.06, "#fff2dc r0.6 g0.25", sides=16), hit(.38, .64, .4, 0, 0, -.05)]


def table():
    q = [b(1.2, .035, .76, 0, .72, 0, "#c8452f r0.3", r=.012), b(1.21, .022, .77, 0, .726, 0, "chrome", r=.009)]
    for i in range(7): # Checks, in enamel
        for j in range(5):
            if (i + j) % 2 == 0:
                q.append(b(.15, .001, .13, -.45 + i * .15, .7555, -.26 + j * .13, "#ecdcb6 r0.35"))
    q += [lathe([[0, 0], [.26, 0], [.26, .015], [.05, .05], [.035, .1], [.035, .72], [0, .72]], 0, 0, 0, "chrome", sides=18), hit(1.15, .75, .7, 0, 0, 0)]
    q += condiments(0, .757, -.26)
    for x in (-.32, .32):
        for sz in (-1, 1):
            q += chair(x, sz * .72, 180 if sz > 0 else 0)
    return q


def chair(x, z, yaw):
    f = -1 if yaw == 180 else 1
    q = [b(.4, .06, .4, x, .42, z, "#1a6a6b r0.35", r=.025), b(.38, .28, .035, x, .62, z - f * .2, "#1a6a6b r0.35", r=.015), hit(.4, .48, .4, x, 0, z), hit(.36, .42, .05, x, .48, z - f * .2)]
    for sx in (-1, 1):
        q.append(tube([[x + sx * .17, 0, z + f * .18], [x + sx * .17, .42, z + f * .16], [x + sx * .17, .42, z - f * .16], [x + sx * .17, .86, z - f * .21]], .011, "chrome", sides=5))
        q.append(tube([[x + sx * .17, .42, z - f * .1], [x + sx * .17, 0, z - f * .19]], .011, "chrome", sides=5))
    return q


def condiments(x, y, z):
    return [b(.09, .13, .07, x, y, z, "chrome", r=.01), b(.06, .09, .002, x, y + .02, z + .036, "#ffffff r0.9"), *[lathe([[0, 0], [.018, 0], [.02, .05], [.014, .065], [0, .07]], x + sx * .085, y, z, m, sides=10) for sx, m in ((-1, "#e8eef0 r0.2"), (1, "#5a4a3a r0.4"))],
            lathe([[0, 0], [.024, 0], [.026, .1], [.01, .13], [.008, .16], [0, .16]], x + .15, y, z, "#b81a14 r0.25", sides=10)]


def mural(w=7.0):
    """A desert evening in cut-out layers, with a star the size of a mesa."""
    q = [b(w, 1.3, .02, 0, 0, .01, "#33204a r0.9 g0.12"), b(w, .62, .006, 0, 0, .024, "#8a2f4a r0.9 g0.2"), b(w, .4, .006, 0, 0, .028, "#d9582f r0.9 g0.35"), b(w, .24, .006, 0, 0, .032, "#f0a03a r0.9 g0.45")]
    q.append(starburst(.42, .008, 1.1, .1, .038, "#ffe2a0 r0.8 g1.1", points=12))
    def mesas(seed, low, high, mat, z):
        pts, x = [[-w / 2, 0]], -w / 2
        k = seed
        while x < w / 2 - .3:
            k = (k * 37 + 11) % 101
            top, wide = low + (high - low) * (k / 100), .35 + (k % 7) * .09
            pts += [[x, low * .4], [min(x + .12, w / 2), top], [min(x + .12 + wide, w / 2), top], [min(x + .3 + wide, w / 2), low * .4]]
            x += .5 + wide
        clean = []
        for p in pts + [[w / 2, low * .4], [w / 2, 0]]:
            if not clean or p[0] > clean[-1][0] + .001 or (p[0] >= clean[-1][0] and p != clean[-1]):
                clean.append(p)
        return prism(clean, .008, 0, 0, z, mat)
    q += [mesas(17, .22, .62, "#7a2a34 r0.9 g0.12", .044), mesas(53, .14, .36, "#4a1c34 r0.9 g0.08", .052), b(w + .1, .05, .07, 0, -.05, .035, WALNUT), b(w + .1, .05, .07, 0, 1.3, .035, WALNUT)]
    for x in (-2.6, -1.1, 2.5): # Saguaros
        q += [tube([[x, .05, .062], [x, .62, .062]], .03, "#1c3a34 r0.9", sides=6), tube([[x, .28, .062], [x - .13, .28, .062], [x - .13, .46, .062]], .02, "#1c3a34 r0.9", sides=6), tube([[x, .22, .062], [x + .12, .22, .062], [x + .12, .4, .062]], .02, "#1c3a34 r0.9", sides=6)]
    return q


def cactus_neon():
    """A saguaro with electrons."""
    G, O = "#12c04a g1.5", "#ff7a10 g1.5"
    q = [tube([[-.1, 0, .05], [-.1, .95, .05], [-.06, 1.04, .05], [0, 1.07, .05], [.06, 1.04, .05], [.1, .95, .05], [.1, 0, .05]], .013, G, sides=6),
         tube([[-.1, .4, .05], [-.3, .4, .05], [-.34, .44, .05], [-.34, .7, .05], [-.28, .75, .05], [-.22, .7, .05], [-.22, .53, .05], [-.1, .53, .05]], .012, G, sides=6),
         tube([[.1, .3, .05], [.3, .3, .05], [.34, .34, .05], [.34, .58, .05], [.28, .63, .05], [.22, .58, .05], [.22, .43, .05], [.1, .43, .05]], .012, G, sides=6)]
    for k in range(3):
        t, ring = math.pi * k / 3, []
        for i in range(25):
            a = 2 * math.pi * i / 24
            x, y = .62 * math.cos(a), .2 * math.sin(a)
            ring.append([x * math.cos(t) - y * math.sin(t), .56 + x * math.sin(t) + y * math.cos(t), .07])
        q += [tube(ring, .009, O, sides=5), sph(.06, .06, .06, ring[4 + k * 5][0], ring[4 + k * 5][1] - .03, .07, "#ff5a42 g2.4", sides=8)]
    return q


def wheel_lamp():
    q = [tube([[.55 * math.cos(i * math.pi / 12), 0.35, .55 * math.sin(i * math.pi / 12)] for i in range(25)], .035, WALNUT, sides=6), lathe([[0, 0], [.09, 0], [.1, .08], [.03, .16], [0, .16]], 0, .29, 0, WALNUT, sides=12)]
    for i in range(8):
        a = math.pi * i / 4
        q += [tube([[.08 * math.cos(a), .35, .08 * math.sin(a)], [.55 * math.cos(a), .35, .55 * math.sin(a)]], .016, WALNUT, sides=5), lathe([[0, 0], [.03, .015], [.035, .05], [.012, .09], [0, .09]], .55 * math.cos(a), .24, .55 * math.sin(a), "#ffd9a0 g2.2", sides=8)]
    for i in range(3):
        a = 2 * math.pi * i / 3
        q.append(tube([[.55 * math.cos(a), .37, .55 * math.sin(a)], [0, .78, 0]], .006, INK, sides=4))
    q.append(b(.012, .5, .012, 0, .76, 0, INK))
    return q


def cactus(h=1.3):
    q = [lathe([[0, 0], [.19, 0], [.24, .3], [.25, .34], [.22, .34], [0, .32]], 0, 0, 0, CORAL_VINYL, sides=24), hit(.4, h, .4, 0, 0, 0)]
    for i in range(10):
        a = i * 2.4
        q.append(sph(.05, .035, .05, .17 * math.cos(a), .32, .17 * math.sin(a), "#b8a888 r0.9", sides=6))
    return prop(q, models=[model("saguaro", 0, .31, 0, scale=rn((h - .3) / 1.0 * .89))], merge=True)


# --- The kitchen

def griddle():
    q = [s(2.4, .88, .76, .08, 0, 0, "#c9ccd0 r0.3 m0.8", r=.01), b(1.66, .045, .7, 0, .885, 0, "#3a3a3c r0.35 m0.7"), b(1.7, .1, .03, 0, .9, -.36, "#c9ccd0 r0.3 m0.8"), b(.6, .03, .7, .98, .885, 0, "maple"), b(1.6, .03, .06, 0, .885, .37, "#8d9094 r0.4 m0.7")]
    for i in range(3):
        q += [lathe([[0, 0], [.03, 0], [.03, .02], [.02, .035], [0, .036]], -.52 + i * .52, .72, .39, "#17130f r0.4", sides=12, turn=[90, 0, 0])]
    # Shelf with plates, and the hood
    q += [b(2.4, .03, .3, .08, 1.32, -.24, "chrome")] + [lathe([[0, 0], [.13, .012], [.125, .014], [0, .006]], -.8, 1.35 + i * .014, -.22, "#ecdcb6 r0.25", sides=16) for i in range(8)]
    q += [b(.36, .16, .24, .1, 1.35, -.22, "#d8c9a0 r0.9")] + [sph(.05, .06, .05, 0 + .055 * i, 1.46, -.17, "#f4ead2 r0.6", sides=8) for i in range(5)]
    q += [prism([[-.42, 0], [.42, 0], [.42, .1], [.12, .75], [-.42, .75]], 2.4, .08, 2.15, .02, "#c9ccd0 r0.3 m0.8", turn=[0, -90, 0]), b(1.6, .02, .3, 0, 2.14, .05, "#fff0d0 g1.1")]
    q += [b(.012, .3, .012, .62, 1.58, -.3, "chrome"), b(.5, .02, .03, .62, 1.62, -.3, "chrome")]
    return q


def dish_pit():
    q = [s(1.6, .82, .72, 0, 0, 0, "#c9ccd0 r0.3 m0.8"), b(1.6, .012, .72, 0, .82, 0, "#8d9094 r0.4 m0.7"), b(1.6, .1, .03, 0, .82, .35, "chrome", r=.01), b(1.6, .7, .02, 0, .82, -.36, "#c9ccd0 r0.35 m0.7"),
         b(.03, .1, .7, -.79, .82, 0, "chrome"), b(.03, .1, .7, .79, .82, 0, "chrome")]
    for i in range(9): # The rack
        q.append(tube([[-.6 + i * .15, .9, -.28], [-.6 + i * .15, .9, .2]], .005, "#2fa39b r0.4", sides=4))
    for z, y in ((-.28, .9), (.2, .9), (-.24, 1.14), (-.1, 1.14)):
        q.append(tube([[-.62, y, z], [.62, y, z]], .006, "#2fa39b r0.4", sides=4))
    # The sprayer's riser and spring
    q += [tube([[0, .84, -.3], [0, 1.85, -.3], [0, 1.95, -.24], [0, 1.95, 0], [0, 1.88, .12], [0, 1.72, .22], [0, 1.62, .28]], .012, "chrome", sides=6)]
    q += [tube([[.02 * math.cos(i * 1.3), 1.2 + i * .009, -.3 + .02 * math.sin(i * 1.3)] for i in range(70)], .003, "chrome", sides=4)]
    return q


def cooler():
    """A cold room 1.8 wide and 1.45 deep behind a doorway at the origin."""
    W = "#d5dad8 r0.4 m0.4"
    q = [s(.45, 2.3, .1, -.675, 0, 0, W), s(.45, 2.3, .1, .675, 0, 0, W), s(.9, .25, .1, 0, 2.05, 0, W), s(.06, 2.3, 1.5, -.87, 0, -.75, W), s(.06, 2.3, 1.5, .87, 0, -.75, W), b(1.8, .06, 1.6, 0, 2.3, -.75, W), b(1.7, .015, 1.5, 0, 0, -.75, "#8d9094 r0.5 m0.5"), b(1.7, 2.3, .02, 0, 0, -1.5, W)]
    for y in (.4, .95, 1.5):
        q += [b(1.66, .02, .36, 0, y, -1.28, "chrome"), b(1.66, .03, .02, 0, y, -1.1, "chrome")]
    q.append(hit(1.66, 1.9, .34, 0, 0, -1.3))
    for i in range(6): # Milk
        q += [lathe([[0, 0], [.045, 0], [.047, .14], [.02, .2], [.022, .23], [0, .23]], -.7 + .11 * i, .97, -1.25 + .06 * (i % 2), "#f4f4ee r0.25", sides=10), cyl(.046, .012, -.7 + .11 * i, 1.2, -1.25 + .06 * (i % 2), RED)]
    for i in range(4): # Jello waiting its turn, a ham, crates
        q.append(lathe([[0, 0], [.07, 0], [.06, .05], [.04, .08], [0, .08]], .15 + i * .18, .97, -1.26, ["#ff3a2a g0.3", "#2fd07a g0.3", "#ffb020 g0.3", "#2a9cff g0.3"][i], sides=10))
    q += [sph(.42, .24, .26, -.45, 1.52, -1.28, "#a85a50 r0.5", sides=12), b(.5, .22, .3, .35, 1.52, -1.28, "#b89058 r0.9"), b(.5, .3, .32, -.45, .42, -1.28, "#b89058 r0.9"), b(.45, .26, .3, .4, .42, -1.28, "#2fa39b r0.7")]
    return q


def pass_window():
    return [b(3.1, .05, .5, 0, 1.05, 0, "#c9ccd0 r0.3 m0.7"), b(3.0, 1.68, .1, 0, 2.08, 0, "hotel_kitchen_tile"), b(3.1, .06, .166, 0, 2.05, 0, WALNUT), *[b(.05, 1.0, .14, sx * 1.52, 1.07, 0, WALNUT) for sx in (-1, 1)],
            *[lathe([[.1, 0], [.105, 0], [.03, .12], [0, .13]], x, 1.86, 0, "chrome", sides=14) for x in (-.8, 0, .8)], *[lathe([[0, 0], [.06, 0], [.03, .04], [0, .05]], x, 1.865, 0, "#ff8a4a g1.8", sides=10) for x in (-.8, 0, .8)],
            *[lathe([[0, 0], [.13, .012], [.125, .014], [0, .006]], -1.1, 1.1 + i * .014, 0, "#ecdcb6 r0.25", sides=16) for i in range(12)]]


def gauge():
    return [s(.62, .86, .5, 0, 0, .27, WALNUT, r=.015), b(.66, .04, .54, 0, .86, .27, "#ecdcb6 r0.25"), b(.13, .62, .03, .07, .9, .11, "#f2ead2 r0.4 g0.15"), b(.03, .62, .03, 0, .9, .11, BRASS), b(1.3, 1.0, .03, 0, 1.65, .02, "#7c1e26 r0.4", r=.012), starburst(.12, .015, 0, .4, .53, BRASS)]


def tall_mike():
    return [lathe([[0, 0], [.15, 0], [.15, .015], [.03, .04], [0, .04]], 0, 0, 0, "#141418 r0.3", sides=20), cyl(.022, 1.4, 0, .03, 0, "chrome"), b(.1, .15, .06, 0, 1.43, .02, "chrome", r=.025), *[b(.085, .008, .066, 0, 1.455 + i * .022, .02, "#141418 r0.3") for i in range(5)], hit(.1, 1.5, .1, 0, 0, 0)]


def tip_stand():
    return [*[tube([[pol(.05, a)[0], .62, pol(.05, a)[1]], [pol(.17, a)[0], 0, pol(.17, a)[1]]], .012, WALNUT, sides=5) for a in (90, 210, 330)], lathe([[0, 0], [.16, 0], [.165, .012], [.16, .024], [0, .024]], 0, .62, 0, "#ecdcb6 r0.3", sides=20), hit(.26, .64, .26, 0, 0, 0)]


def tip_jar():
    return [lathe([[.055, 0], [.075, .02], [.078, .15], [.06, .18], [.062, .2]], 0, 0, 0, "glass", sides=18), b(.09, .05, .002, 0, .075, .079, "#f2ead2 r0.9")]


PROPS |= {
    "casino_lounge_bar": prop(bar(), lods=True, script="casino/lounge_bar"),
    "casino_lounge_backbar": prop(backbar(), lods=True),
    "casino_lounge_stool": prop(stool(), lods=True, seats=[{"at": [0, .79, 0], "yaw": 0, "size": [.44, 1.0, .44]}]),
    "casino_lounge_booth": prop(booth(CORAL_VINYL, MIDNIGHT), lods=True, seats=BOOTH_SEATS),
    "casino_lounge_tub": prop(tub(), lods=True, seats=[{"at": [0, .46, .02], "yaw": 0, "size": [.62, .9, .62]}]),
    "casino_lounge_round": prop(cocktail_table()),
    "casino_lounge_screen": prop(screen_of_fins(6)),
    "casino_lounge_beads": prop(beads(), lods=True),
    "casino_lounge_stage": prop(stage()),
    "casino_lounge_band_box": prop(band_box(), script="casino/lounge_band"),
    "casino_lounge_mic": prop(tall_mike(), script="casino/lounge_mic"),
    "casino_lounge_tip_stand": prop(tip_stand()),
    "casino_lounge_tips": prop(tip_jar(), script="casino/lounge_tips"),
    "casino_lounge_dice": prop([b(.44, .012, .34, 0, 0, 0, WALNUT, r=.005), b(.4, .003, .3, 0, .012, 0, FELT["night"])], script="casino/lounge_dice"),
    "casino_lounge_smokes": prop(smokes(), script="casino/lounge_smokes"),
    "casino_lounge_matches": prop([], script="casino/lounge_matches"),
    "casino_lounge_phone_booth": prop(phone_booth()),
    "casino_lounge_phone": prop(phone(), script="casino/lounge_phone"),
    "casino_lounge_lamp": prop([lathe([[0, 0], [.06, 0], [.062, .01], [.02, .03], [.014, .11], [.036, .12], [.036, .132], [0, .132]], 0, 0, 0, "chrome", sides=16), fin(.13, .1, .008, .03, .012, 0, "chrome")], script="casino/lounge_lamp"),
    "casino_lounge_wainscot": prop(wainscot(2.0), lods=True),
    "casino_lounge_wainscot_short": prop(wainscot(1.0)),
    "casino_lounge_fin_lamp": prop(fin_lamp()),
    "casino_lounge_pendant": prop(pendant()),
    # Level 62
    "casino_lounge_wagon": prop(wagon(), lods=True, script="casino/lounge_buffet"),
    "casino_lounge_sweets": prop(sweets_counter()),
    "casino_lounge_pies": prop(pie_case(), script="casino/lounge_pies"),
    "casino_lounge_urn": prop(urn(), script="casino/lounge_urn"),
    "casino_lounge_soft_serve": prop(soft_serve(), lods=True, script="casino/lounge_soft_serve"),
    "casino_lounge_jello": prop([hit(.28, .5, .28, 0, 0, 0)], script="casino/lounge_jello"),
    "casino_lounge_table": prop(table(), lods=True, script="casino/lounge_table", seats=[{"at": [x, .48, sz * .7], "yaw": 180 if sz > 0 else 0, "size": [.42, .9, .42]} for x in (-.32, .32) for sz in (-1, 1)]),
    "casino_lounge_wagon_booth": prop(booth("#1a6a6b r0.35", WALNUT) + condiments(0, .757, -.42), lods=True, script="casino/lounge_table", seats=BOOTH_SEATS),
    "casino_lounge_gauge": prop(gauge(), script="casino/lounge_gauge"),
    "casino_lounge_mural": prop(mural()),
    "casino_lounge_cactus_neon": prop(cactus_neon()),
    "casino_lounge_wheel_lamp": prop(wheel_lamp()),
    "casino_lounge_cactus": cactus(),
    "casino_lounge_cactus_small": cactus(1.0),
    "casino_lounge_griddle": prop(griddle(), script="casino/lounge_griddle"),
    "casino_lounge_dish_pit": prop(dish_pit(), script="casino/lounge_dish_pit"),
    "casino_lounge_cooler": prop(cooler(), script="casino/lounge_cooler"),
    "casino_lounge_pass": prop(pass_window()),
}


def at_bar(id, kind, a, r=3.72, y=1.09, turn=0, **k):
    """On the bar's top at an angle round it, facing the guests."""
    x, z = pol(r, a)
    return P(id, kind, BAR[0] + x, BAR[1] + z, round(90 - a + turn, 1), y, **k)


def lounge():
    p = [P("lounge_bar", "casino_lounge_bar", BAR[0], BAR[1] + INNER), P("lounge_backbar", "casino_lounge_backbar", 16.5, -14.84)]
    for i, a in enumerate(range(50, 121, 12)):
        x, z = pol(4.42, a)
        p.append(P(f"lounge_stool_{i}", "casino_lounge_stool", BAR[0] + x, BAR[1] + z, 270 - a))
    p += [at_bar("lounge_dice", "casino_lounge_dice", 62), at_bar("lounge_matches", "casino_lounge_matches", 113, 3.7), at_bar("lounge_book", "document", 107, 3.72, 1.095, text="casino_lounge/recipes"),
          at_bar("lounge_lamp_bar", "casino_lounge_lamp", 117.5, 3.7), at_bar("lounge_lamp_bar_east", "casino_lounge_lamp", 40, 3.7)]
    # The stage
    p += [P("lounge_stage", "casino_lounge_stage", 19.84, -5.08, 0), P("lounge_vibes", "radio_vibraphone", 17.05, -6.05, 12, .18), P("lounge_drums", "radio_drum_kit", 18.4, -6.55, 45, .18), P("lounge_bass", "radio_upright_bass", 19.0, -8.35, -50, .18),
          P("lounge_throne", "radio_stool", 19.0, -5.95, -135, .18), P("lounge_mic", "casino_lounge_mic", 17.55, -7.6, -40, .18), P("lounge_tip_stand", "casino_lounge_tip_stand", 16.35, -7.75), P("lounge_tips", "casino_lounge_tips", 16.35, -7.75, -40, .645),
          P("lounge_band_box", "casino_lounge_band_box", 15.72, -5.24, 180), P("lounge_set_list", "document", 15.72, -5.26, 176, .863, text="casino_lounge/setlist")]
    # Places to sit
    p += [P("lounge_booth_south", "casino_lounge_booth", 14.2, -5.72, 180), P("lounge_booth_east", "casino_lounge_booth", 19.22, -10.6, -90),
          P("lounge_lamp_south", "casino_lounge_lamp", 14.2, -5.3, 180, .757), P("lounge_lamp_east", "casino_lounge_lamp", 19.62, -10.6, -90, .757)]
    for i, (x, z, t) in enumerate(((13.9, -8.7, 20), (16.2, -9.6, -30))):
        p += [P(f"lounge_round_{i}", "casino_lounge_round", x, z), P(f"lounge_lamp_round_{i}", "casino_lounge_lamp", x, z - .1, 0, .662)]
        for k, a in enumerate((t, t + 180)):
            dx, dz = pol(.74, a)
            p.append(P(f"lounge_tub_{i}_{k}", "casino_lounge_tub", x + dx, z + dz, round(-90 - a, 1)))
    # The torn coaster
    p += [P("lounge_coaster_a", "document", 14.36, -5.72, 160, .757, text="casino_lounge/coaster_a"), P("lounge_coaster_b", "document", 8.38, -14.54, 12, 1.006, text="casino_lounge/coaster_b"), P("lounge_coaster_c", "document", 16.36, -9.46, 25, .663, text="casino_lounge/coaster_c")]
    # The way in
    p += [P("lounge_screen_north", "casino_lounge_screen", 11.6, -13.75, 90), P("lounge_beads", "casino_lounge_beads", 11.6, -11.7, 90), P("lounge_screen_middle", "casino_lounge_screen", 11.6, -9.6, 90),
          P("lounge_phone_booth", "casino_lounge_phone_booth", 8.62, -14.36), P("lounge_phone", "casino_lounge_phone", 8.62, -14.74, 0, 1.2), P("lounge_numbers", "document", 8.92, -14.775, 0, 1.38, text="casino_lounge/numbers", standing=True), P("lounge_smokes", "casino_lounge_smokes", 10.0, -14.78),
          sign("lounge_sign", 11.5, -6.7, -90, 2.5, "TAIL LIGHT", 2.6, .62, small="COCKTAILS   MUSIC", style="neon", ink="#ff6a4a"), sign("lounge_sign_bar", 16.5, -14.84, 0, 2.7, "TAIL LIGHT LOUNGE", 3.2, .5, style="neon", ink="#ff6a4a"),
          sign("lounge_sign_pit", 16.4, -4.9, 0, 2.55, "TAIL LIGHT LOUNGE", 3.4, .6, small="COCKTAILS   MUSIC", chase=2.0)]
    # Walls
    p += [P("lounge_wainscot_e", "casino_lounge_wainscot", 19.84, -12.75, -90), P("lounge_wainscot_e2", "casino_lounge_wainscot", 19.84, -10.75, -90), P("lounge_wainscot_e3", "casino_lounge_wainscot_short", 19.84, -9.25, -90),
          P("lounge_wainscot_n", "casino_lounge_wainscot", 12.7, -14.84), P("lounge_wainscot_s", "casino_lounge_wainscot", 15.2, -5.1, 180), P("lounge_wainscot_s2", "casino_lounge_wainscot_short", 13.7, -5.1, 180),
          P("lounge_fins_e", "casino_lounge_fin_lamp", 19.84, -12.6, -90, 1.75), P("lounge_fins_e2", "casino_lounge_fin_lamp", 19.84, -10.6, -90, 1.75), P("lounge_fins_n", "casino_lounge_fin_lamp", 12.7, -14.84, 0, 1.75), P("lounge_fins_s", "casino_lounge_fin_lamp", 14.2, -5.1, 180, 1.75)]
    for i, a in enumerate((46, 67, 88, 109)):
        x, z = pol(3.7, a)
        p.append(P(f"lounge_pendant_{i}", "casino_lounge_pendant", BAR[0] + x, BAR[1] + z, 0, 2.55))
    lights = [Lt("lounge_light_bar_w", 14.7, -12.9, 2.5, (.2, .2), 1.0, 5, WARM, panel=False), Lt("lounge_light_bar_e", 17.6, -12.9, 2.5, (.2, .2), 1.0, 5, WARM, panel=False), Lt("lounge_light_back", 16.0, -13.9, 3.1, (.2, .2), .8, 4.5, ROSE, panel=False),
              Lt("lounge_light_floor", 14.0, -8.6, 3.2, (.2, .2), 1.1, 6, ROSE, panel=False), Lt("lounge_light_east", 18.6, -10.4, 2.6, (.2, .2), .9, 4.5, WARM, panel=False), Lt("lounge_light_stage", 17.3, -7.4, 3.2, (.2, .2), 1.5, 5.5, "#ffb0a0", panel=False),
              Lt("lounge_light_booth", 14.2, -6.0, 2.4, (.2, .2), .8, 4, WARM, panel=False), Lt("lounge_light_passage", 9.2, -12.2, 2.0, (.2, .2), 1.1, 5.5, DUSK, panel=False)]
    walls = [wall("lounge_south", [12.9, -5], [20, -5], PAPER, height=3.75)]
    return p, lights, walls


def buffet():
    p = [P("lounge_wagon", "casino_lounge_wagon", 15.5, -11.4), P("lounge_pass", "casino_lounge_pass", 15.5, -11.92), P("lounge_sweets", "casino_lounge_sweets", 19.5, -8.75, -90),
         P("lounge_pies", "casino_lounge_pies", 19.5, -9.85, -90, .92), P("lounge_jello", "casino_lounge_jello", 19.5, -9.2, -90, .92), P("lounge_urn", "casino_lounge_urn", 19.5, -8.55, -90, .92), P("lounge_soft_serve", "casino_lounge_soft_serve", 19.55, -7.8, -90, .92)]
    p += [P("lounge_table_1", "casino_lounge_table", 13.6, -8.4), P("lounge_table_2", "casino_lounge_table", 16.3, -8.4)]
    p += [P("lounge_table_3", "casino_lounge_wagon_booth", 13.6, -5.72, 180), P("lounge_table_4", "casino_lounge_wagon_booth", 15.75, -5.72, 180),
          P("lounge_gauge", "casino_lounge_gauge", 18.4, -5.11, 180), P("lounge_club_rules", "document", 17.32, -5.105, 180, 1.5, text="casino_lounge/tall_plate", standing=True)]
    p += [P("lounge_mural", "casino_lounge_mural", 15.0, -5.1, 180, 2.05, scale=.7), P("lounge_neon_cactus", "casino_lounge_cactus_neon", 19.84, -7.9, -90, 2.15), P("lounge_wheel_1", "casino_lounge_wheel_lamp", 13.6, -8.4, 0, 2.5), P("lounge_wheel_2", "casino_lounge_wheel_lamp", 16.3, -8.4, 11, 2.5),
          P("lounge_cactus_1", "casino_lounge_cactus", 12.2, -11.3), P("lounge_cactus_2", "casino_lounge_cactus_small", 19.5, -6.7), P("lounge_menu", "document", 12.49, -12.55, -90, 1.5, text="casino_lounge/wagon_menu", standing=True),
          sign("lounge_wagon_sign", 12.5, -14.0, -90, 2.15, "CHUCK WAGON", 1.7, .95, letters=.33, small="ALL YOU CAN EAT\nALL NIGHT  99¢", chase=2.0), sign("lounge_wagon_sign_canvas", 15.2, -10.52, 0, 2.18, "ALL YOU CAN EAT, ALL NIGHT, 99¢", 3.6, .34, letters=.185, style="plain", ink="#ffe2a4"),
          sign("lounge_wagon_sign_poker", 16.2, -4.9, 0, 2.5, "CHUCK WAGON", 3.4, .7, small="ALL YOU CAN EAT   ALL NIGHT   99¢", chase=2.0)]
    p += [P("lounge_griddle", "casino_lounge_griddle", 14.05, -14.45), P("lounge_dish_pit", "casino_lounge_dish_pit", 16.5, -14.46), P("lounge_cooler", "casino_lounge_cooler", 18.92, -13.3)]
    lights = [Lt("lounge_wagon_light_a", 14.3, -10.4, 2.6, (.2, .2), 1.1, 5, WARM, panel=False), Lt("lounge_wagon_light_b", 17.0, -10.4, 2.6, (.2, .2), 1.1, 5, WARM, panel=False), Lt("lounge_wagon_light_c", 13.6, -7.6, 2.4, (.2, .2), 1.1, 5.5, WARM, panel=False), Lt("lounge_wagon_light_d", 16.3, -7.6, 2.4, (.2, .2), 1.1, 5.5, WARM, panel=False),
              Lt("lounge_wagon_light_e", 18.7, -6.6, 2.9, (.2, .2), 1.0, 5, WARM, panel=False), Lt("lounge_wagon_light_f", 10.0, -11.5, 3.2, (.2, .2), .9, 6, ROSE, panel=False), Lt("lounge_kitchen_light_a", 14.3, -13.3, 3.4, (1.2, .3), 1.2, 5, "#fff2dc"), Lt("lounge_kitchen_light_b", 17.0, -13.3, 3.4, (1.2, .3), 1.2, 5, "#fff2dc")]
    T = "hotel_kitchen_tile"
    walls = [wall("lounge_kitchen_west", [12.6, -15], [12.6, -11.9], T, [gap("way", 2.0, .95, 2.1)], height=3.75), wall("lounge_kitchen_a", [12.6, -11.9], [14.0, -11.9], T, height=3.75), wall("lounge_kitchen_pass", [14.0, -11.9], [17.0, -11.9], T, height=1.05),
             wall("lounge_kitchen_b", [17.0, -11.9], [20, -11.9], T, [gap("way", 1.9, 1.0, 2.1)], height=3.75), wall("lounge_wagon_south", [12.5, -5], [20, -5], PAPER, height=3.75)]
    return p, lights, walls


def place():
    a, b_ = lounge(), buffet()
    return {key: a[i] + on(1, *b_[i]) for i, key in enumerate(("props", "lights", "walls"))}


def v(name, level, x, z, yaw, pitch=-4, y=1.67, **k): return {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS += [v("enter", 61, 10.7, -6.4, -52), v("bar", 61, 13.4, -10.6, -50, -8), v("stage", 61, 14.6, -9.4, -140, -5), v("booths", 61, 12.4, -7.2, -90), v("passage", 61, 10.6, -9.2, 25), v("behind", 61, 16.1, -14.3, 180, -10),
          v("mixing", 61, 16.1, -13.9, 180, 0, station="Generated/Props/LoungeBar/Station", use=True, fov=60), v("dice", 61, 17.5, -11.6, 0, 0, station="Generated/Props/LoungeDice/Station", use=True, fov=42), v("phone", 61, 8.62, -13.6, 0, 0, station="Generated/Props/LoungePhone/Station", use=True, fov=55), v("smokes", 61, 10.0, -13.3, 0, -10), v("barclose", 61, 18.2, -11.0, 20, -18),
          v("wagon_enter", 62, 11.4, -6.6, -50), v("wagon_line", 62, 14.4, -9.9, -10, -18), v("wagon_dining", 62, 12.4, -10.2, -125, -4), v("wagon_sweets", 62, 17.8, -8.6, -90, -8), v("wagon_gauge", 62, 18.2, -7.4, 180, 0), v("wagon_kitchen", 62, 13.1, -12.6, -65, -8), v("wagon_pit", 62, 16.5, -13.2, 0, 0, station="Generated/Props/LoungeDishPit/Station", use=True),
          v("wagon_cooler", 62, 18.0, -12.4, -40, -5), v("wagon_soft", 62, 18.7, -7.8, -90, 0, station="Generated/Props/LoungeSoftServe/Station", use=True, fov=45), v("wagon_passage", 62, 10.3, -9.8, -40, 2)]
