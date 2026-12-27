"""The Pequod herself, on levels 55 and 56: hull, spars, rigging, sails, boats, water, quay, sky and snow.

Her shapes come from tools/assets/moby_ship_meshes.py, which also says where her sides are. Everything
here counts from x 0, z 9.4, the middle of the deck.
"""
from moby_kit import *

sys.path.append(str(R / "tools/assets")) # After this folder, which has files of the same names.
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


S = "moby/ship_"
SEA_FLOOR = -1.47


def bed():
    """The basin's bottom, under the opaque water. It leaves out the middle of the hull, where the
    companionway goes down to the hold."""
    box_ = lambda x0, z0, x1, z1: b(x1 - x0, 0.05, z1 - z0, (x0 + x1) / 2, SEA_FLOOR, (z0 + z1) / 2, "#050a09 r0.95")
    return [box_(-20, -5.1, 20, -3.6), box_(-20, 3.6, 20, 5.7), box_(-20, -3.6, -13, 3.6), box_(8, -3.6, 20, 3.6)]


PROPS = {
    "moby_ship_hull": prop(sides(), models=[glb("hull"), glb("deck"), glb("beard")], merge=False),
    "moby_ship_spars": prop(spars(), models=[glb("plank"), *[glb(f"{kind}_{m}") for m in AT for kind in ("mast", "rig")]], merge=False),
    "moby_ship_quay": prop(bed(), models=[glb("quay")], merge=False),
    "moby_ship_davits": prop([], models=[glb("davits")], script=S + "boats"),
    "moby_ship_sails": prop([], script=S + "sails"),
    "moby_ship_water": prop([], script=S + "water"),
    "moby_ship_name": prop([], script=S + "name"),
    "moby_ship_air": prop([], script=S + "air"),
    "moby_ship_wigwam": prop([
        *[b(0.62, 2.0, 0.1, 0.9 * math.cos(math.radians(a)), 0, 0.9 * math.sin(math.radians(a)), "none", solid=True, turn=[0, 90 - a, 0]) for a in range(65, 300, 36)],
        hit(0.54, 0.44, 0.52, -0.30, 0, 0)], models=[glb("wigwam")], merge=False,
        seats=[{"at": [-0.27, 0.46, 0], "yaw": 90, "size": [0.6, 0.9, 0.6]}]),
    "moby_ship_helm": prop([hit(0.4, 1.0, 0.72, 2.9, 0, 0), hit(1.5, 0.75, 0.34, 0.6, 0, 0), hit(0.9, 0.7, 0.2, 1.7, 0.4, 0)], script=S + "helm"),
    "moby_ship_bell": prop([], script=S + "bell"),
    "moby_ship_log": prop([], script=S + "log"),
    "moby_ship_lamp": prop([], script=S + "lamp"),
    "moby_ship_pins": prop([], script=S + "pins"),
}


def on_rail(x, s, out=0.07, up=0.07):
    p = ship.side(ship.np.array([x]), s, out, 0.0)[0]
    return float(p[0]), float(p[2]), ship.RAIL + float(ship.sheer(x)) + up


def place():
    here = lambda id, kind, x=0, z=0, yaw=0, y=None, **k: P(id, "moby_ship_" + kind, x, MID + z, yaw, y, **k)
    items = [here("ship_" + k, k) for k in ("hull", "spars", "quay", "davits", "sails", "water", "name", "air")]
    items += [here("ship_wigwam", "wigwam", -8.0, 1.80), here("ship_helm", "helm", -16.45), here("ship_bell", "bell", AT["mizzen"] + 0.2),
              here("ship_log", "log", -16.72, 1.75, -90)]
    for i, (x, s, first) in enumerate(((7.0, -1, 0), (-0.35, 1, 2), (-12.0, -1, 4), (6.4, 1, 6))):
        px, pz, y = on_rail(x, s)
        items.append(here(f"ship_pins_{i + 1}", "pins", px, pz, 0 if s < 0 else 180, y, first=first))
    for i, (x, s, shines) in enumerate(((-6.95, -1, True), (-13.4, 1, False), (2.4, 1, False), (9.3, -1, False))):
        px, pz, y = on_rail(x, s)
        items.append(here(f"ship_lamp_rail_{i + 1}", "lamp", px, pz, -90 if s < 0 else 90, y - 0.01, shines=shines))
    items += [here("ship_lamp_companion", "lamp", -5.3, 0, 0, 3.72, hung="line", line=1.15), here("ship_lamp_bow", "lamp", 11.6, 0, 0, 3.72, hung="line", line=1.1),
              here("ship_lamp_stern", "lamp", -17.58, 0.55, 0, 1.63, hung="crook", shines=True)]
    return {"props": on(WHARF, *items), "lights": lights()}


def lights():
    dusk = [Lt(f"ship_dusk_{i}", x, z, y, (0.2, 0.2), e, r, DUSK, panel=False) for i, (x, z, y, e, r) in enumerate((
        (-14, 13.4, 7.0, 2.2, 12), (-4, 13.4, 7.2, 2.2, 12), (5, 13.4, 7.2, 2.2, 12), (14.5, 12.6, 7.0, 2.2, 12), (-9, 5.0, 7.2, 1.6, 11), (3, 5.0, 7.2, 1.6, 11), (15, 5.4, 7.0, 1.6, 11)))]
    return on(WHARF, *dusk)


def V(name, level, x, y, z, yaw, pitch=0): return {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch}


def use(name, prop, station): return {**V(name, 55, 0, 1.67, 2.0, 180), "station": f"Generated/Props/{prop}/{station}", "use": True}


VIEWS = [
    V("first", 55, 0, 1.67, 2.0, 180, 3), V("first_up", 56, 0, 1.67, 2.2, 180, -8),
    V("quarter", 55, -17.0, 1.67, 3.0, 235, 0), V("bow", 55, 18.8, 1.67, 3.0, 128, 4),
    V("deck_aft", 55, 11.5, 1.67, 9.0, 90, 4), V("deck_fore", 55, -13.0, 1.67, 11.0, 290, 6),
    V("side", 55, -9.8, 1.67, 3.6, 215, -12), V("boats", 55, 0.5, 1.67, 11.2, 200, -14), V("gallery_west", 56, -17, 1.67, 2.6, 240, -14),
    V("stern", 55, -16.9, 1.67, 3.9, 205, -14), V("wigwam", 55, -4.0, 1.67, 12.3, 70, 0), V("helm_place", 55, -13.0, 1.67, 10.6, 60, -12),
    V("name", 55, -19.2, 1.67, 7.5, 230, -10), V("deck_up", 55, -4.5, 1.67, 7.2, 245, 32), use("steer", "ShipHelm", "Station"), use("compass", "ShipHelm", "Binnacle"), use("log", "ShipLog", "Station"),
]
