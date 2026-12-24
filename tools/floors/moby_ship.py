"""The Pequod herself, on levels 55 and 56: hull, spars, rigging, sails, boats, water, quay, sky and snow.

Her shapes come from tools/assets/moby_ship_meshes.py, which also says where her sides are. Everything
here counts from x 0, z 9.4, the middle of the deck.
"""
from moby_kit import *

sys.path.insert(0, str(R / "tools/assets"))
import moby_ship_meshes as ship

MID = 9.4
AT = ship.MASTS


def glb(name, *at, **k):
    x, y, z = at or (0, 0, 0)
    return {"scene": f"res://art/models/moby_ship/{name}.glb", "at": [rn(x), rn(y), rn(z)], **k}


def sides():
    """What keeps people aboard: boxes along both bulwarks and the stern, and deck out to them."""
    out = []
    xs = [ship.STERN, -16.2, -15.2, ship.SQUARE, ship.GANGWAY[0], ship.GANGWAY[1], 0, ship.TURN, 9.2, 10.2, 11.1, 11.9, 12.6, 13.2, 13.7, 14.1, 14.35, 14.5]
    for s in (-1, 1):
        for a, c in zip(xs, xs[1:]):
            if s < 0 and a == ship.GANGWAY[0]:
                continue
            za, zc = float(ship.half(a)), float(ship.half(c))
            long = math.hypot(c - a, zc - za)
            n = (-(zc - za) / long * 0.14, (c - a) / long * 0.14)
            # As tall as a rail with teeth on it, and down to the deck's underside.
            out.append(b(long + 0.1, 1.45, 0.24, (a + c) / 2 + n[0], -0.2, ((za + zc) / 2 + n[1]) * s, "none", solid=True, turn=[0, -math.degrees(math.atan2((zc - za) * s, c - a)), 0]))
    out.append(hit(0.3, 1.6, 6.2, ship.STERN - 0.17, -0.2, 0))
    cuts = [ship.STERN, -16.6, -16.0, -15.4, -14.8, -14.2, -13.6]
    for a, c in zip(cuts, cuts[1:]):
        out.append(hit(c - a, 0.2, 2 * float(ship.half(a)), (a + c) / 2, -0.2, 0))
    cuts = [8.3, 9.2, 10.0, 10.8, 11.5, 12.2, 12.8, 13.4, 13.9, 14.3]
    for a, c in zip(cuts, cuts[1:]):
        out.append(hit(c - a, 0.2, 2 * float(ship.half(c)) + 0.1, (a + c) / 2, -0.2, 0))
    return out


def spars():
    """Masts to walk into, tops to stand on, and the plank between the gallery and the main top."""
    out = []
    for name, x in AT.items():
        out += [hit(0.46, 4.5, 0.46, x, 0, 0), hit(0.3, 4.5, 0.3, x + 0.33, 4.6, 0)]
        for w, d in ((1.96, 0.7), (0.7, 1.96), (1.44, 1.44)):
            out.append(hit(w, 0.12, d, x, 4.48, 0))
        if name != "mizzen":
            out.append(hit(0.16, 0.95, 1.6, x - 0.62, 0, 0))
        for side in (-0.95, 0.95): # The tops' rails
            out.append(hit(0.06, 0.85, 1.2, x + side, 4.6, 0))
    long, slope = 5.03, math.degrees(math.atan2(0.4, 5.0))
    out.append(b(0.8, 0.08, long, AT["main"], 4.335, -3.4, "none", solid=True, turn=[-slope, 0, 0]))
    for x in (-0.44, 0.44):
        out.append(b(0.06, 1.1, long - 0.5, AT["main"] + x, 4.4, -3.6, "none", solid=True, turn=[-slope, 0, 0]))
    return out


PROPS = {
    "moby_ship_hull": prop(sides(), models=[glb("hull"), glb("deck")], merge=False),
    "moby_ship_spars": prop(spars(), models=[glb("plank"), *[glb(f"{kind}_{m}") for m in AT for kind in ("mast", "rig")]], merge=False),
}


def place():
    here = lambda id, kind, x=0, z=0, yaw=0, y=None, **k: P(id, kind, x, MID + z, yaw, y, **k)
    return {"props": on(WHARF, here("ship_hull", "moby_ship_hull"), here("ship_spars", "moby_ship_spars")),
            "lights": lights()}


def lights():
    dusk = [Lt(f"ship_dusk_{i}", x, z, y, (0.2, 0.2), e, r, DUSK, panel=False) for i, (x, z, y, e, r) in enumerate((
        (-14, 13.0, 7.6, 0.9, 11), (-4, 13.0, 7.8, 0.9, 11), (5, 13.0, 7.8, 0.9, 11), (14.5, 12.0, 7.6, 0.9, 11), (-9, 5.2, 7.4, 0.7, 10), (3, 5.2, 7.4, 0.7, 10), (15, 5.4, 7.2, 0.7, 10)))]
    return on(WHARF, *dusk)


def V(name, level, x, y, z, yaw, pitch=0): return {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch}


VIEWS = [
    V("first", 55, 0, 1.67, 2.0, 180, 3), V("first_up", 56, 0, 1.67, 2.2, 180, -8),
    V("quarter", 55, -18.6, 1.67, 3.0, 235, 0), V("bow", 55, 18.8, 1.67, 3.0, 128, 4),
    V("deck_aft", 55, 11.5, 1.67, 9.0, 90, 4), V("deck_fore", 55, -16.4, 1.67, 9.9, 275, 6),
    V("side", 55, -9.8, 1.67, 3.6, 215, -12), V("top", 56, 0.6, 2.05, 8.9, 220, -20), V("gallery_west", 56, -17, 1.67, 2.6, 240, -14),
]
