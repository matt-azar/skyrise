"""The Moon's surface around the base: what the base looks like from outside, Supper Hill and the
Earthrise, the Earth set, and the things to be found. Most of it is made by game/props/moon/surface_*.gd.
Run moon_base.py, not this.
"""
from moon_kit import *


def scripted(name, **k): return prop([], script=f"moon/surface_{name}", **k)


def director():
    """A folding chair of canvas and wood. The name goes on the back in place()."""
    wood, canvas = "#b8894f r0.6", "#24282b r0.95"
    boxes = [hit(.56, .46, .44, 0, 0, 0)]
    for z in (-.18, .18):
        boxes += [tube([[-.27, .02, z], [.27, .47, z]], .014, wood), tube([[.27, .02, z], [-.27, .47, z]], .014, wood)]
    for x in (-.29, .29):
        boxes += [b(.035, .03, .46, x, 0, 0, wood, .008), b(.03, .5, .03, x, .46, -.19, wood, .006), b(.03, .2, .03, x, .46, .19, wood, .006),
                  b(.055, .022, .46, x, .66, 0, wood, .008), b(.03, .03, .42, x, .45, 0, wood, .006)]
    boxes += [b(.56, .012, .4, 0, .455, 0, canvas), b(.6, .2, .014, 0, .74, -.19, canvas, .005)]
    return prop(boxes, script="moon/surface_dark", seats=[{"at": [0, .47, .02], "size": [.6, .9, .6]}])


PROPS = {
    "moon_surface_base": scripted("base"),
    "moon_surface_hill": scripted("hill"),
    "moon_surface_trail": scripted("trail"),
    "moon_surface_set": scripted("set"),
    # The furniture on the set, apart so that it can be sat in.
    "moon_surface_sofa": prop([hit(1.8, .42, .75, 0, 0, -.1), hit(1.8, .75, .22, 0, 0, -.4)], models=[model("sofa_02")], script="moon/surface_dark",
                              seats=[{"at": [-0.36, 0.42, 0.05], "size": [0.72, 0.8, 0.7]}, {"at": [0.36, 0.42, 0.05], "size": [0.72, 0.8, 0.7]}]),
    "moon_surface_lounge": prop([hit(.8, .4, .7, 0, 0, .05), hit(.8, 1.0, .2, 0, 0, -.45)], models=[model("mid_century_lounge_chair")], script="moon/surface_dark",
                                seats=[{"at": [0, 0.42, 0.05], "size": [0.8, 0.9, 0.8]}]),
    "moon_surface_director": director(),
    "moon_surface_well": scripted("well"),
    "moon_surface_house": scripted("house"),
    "moon_surface_hatch": scripted("hatch"),
    "moon_surface_canyon": scripted("canyon"),
    "moon_surface_finds": scripted("finds"),
}
SET = (-123, -80, 225)


def on_set(id, kind, x, z, yaw=0, y=0.0, **k):
    """Something on the Earth set, by the set's own coordinates."""
    a = math.radians(SET[2])
    wx, wz = SET[0] + x * math.cos(a) + z * math.sin(a), SET[1] - x * math.sin(a) + z * math.cos(a)
    return P(id, kind, wx, wz, (SET[2] + yaw) % 360, y=rn(ground(SET[0], SET[1]) + y), **k)


def place():
    props = [
        P("surface_base", "moon_surface_base", 0, 0),
        P("surface_trail", "moon_surface_trail", 0, 0),
        O("surface_hill", "moon_surface_hill", 34, 118),
        O("surface_set", "moon_surface_set", *SET),
        on_set("surface_sofa", "moon_surface_sofa", -1.0, -1.55, 0, 0.06), on_set("surface_lounge", "moon_surface_lounge", 1.9, -1.2, -42, 0.06),
        on_set("surface_director", "moon_surface_director", -0.75, 5.75, 172), on_set("surface_script_chair", "moon_surface_director", -1.65, 5.45, 158), on_set("surface_visitor_chair", "moon_surface_director", 1.35, 5.8, 190),
        on_set("surface_script", "document", -1.62, 5.4, 158, 0.475, text="moon_surface/script"),
        on_set("surface_props_note", "document", 0.28, 0.38, 20, 0.492, text="moon_surface/magazine"),
        O("surface_well", "moon_surface_well", 150, 72),
        O("surface_house", "moon_surface_house", 70, -96),
        O("surface_hatch", "moon_surface_hatch", -9, -27, 0),
        O("surface_canyon", "moon_surface_canyon", 0, -177, 180),
        P("surface_finds", "moon_surface_finds", 0, 0),
    ]
    return {"props": props}


def v(name, x, z, yaw, pitch=0, up=1.67, **k):
    return {"name": name, "at": [x, rn(ground(x, z) + up), z], "yaw": yaw, "pitch": pitch, **k}


def on_view(name, x, z, yaw, pitch=0, up=1.67, **k):
    a = math.radians(SET[2])
    wx, wz = SET[0] + x * math.cos(a) + z * math.sin(a), SET[1] - x * math.sin(a) + z * math.cos(a)
    return {"name": name, "at": [rn(wx), rn(ground(SET[0], SET[1]) + up), rn(wz)], "yaw": SET[2] + yaw, "pitch": pitch, **k}


def moment(t):
    return {"name": f"rise_{t:02d}", "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/SurfaceHill/Card", "call": ["show_moment", t]}


VIEWS = [
    v("base_south", -3, 25, 0, 6), v("base_southwest", -31, 22, -55, 4), v("base_west", -34, -4, -90, 4), v("base_north", 4, -30, 180, 5), v("base_northwest", -28, -24, -130, 5),
    v("base_east", 32, -6, 90, 4), v("base_high", -30, 38, -38, -22, 22), v("base_port", -13, 11.5, 15, 8), v("base_inside", 0, 0, 180, 0),
    {"name": "port_out", "at": [-10, 1.6, 5.2], "yaw": 180, "pitch": 2}, {"name": "port_lab", "at": [0.6, 1.6, -10], "yaw": 5, "pitch": 0},
    v("hill_up", 26, 96, 200, 6), v("hill_chairs", 30.5, 121.5, -40, -10), v("hill_behind", 34, 113.5, 180, -8), v("hill_near", 35.4, 120.3, 25, -18), v("hill_seventh", 37.9, 120.2, 25, -20, 1.4),
    v("trail", 1, 19, 190, -8),
    on_view("set_film", 0.35, 3.85, 0, -4, 1.42, fov=46), on_view("set_back", 5.5, -6.5, 145, -2), on_view("set_side", -6.5, 1.5, -80, 0), on_view("set_wide", -3.6, 7.8, -22, -2, 2.0), on_view("set_sofa", -0.7, -1.4, 218, -8, 1.2), on_view("set_phone", 0.3, 1.5, 0, -35, 1.5),
    on_view("set_behind", 0.6, 7.2, -4, -8),
    v("well_top", 119, 72, -90, -22), v("well_bottom", 146.4, 74.2, -58, -10), {"name": "well_dark", "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/SurfaceWell/Book", "call": ["show_dark", True]},
    v("house_front", 72.5, -86.5, 12, 6), v("house_far", 50, -78, -48, 2), v("house_through", 70, -92.5, 0, 8), v("house_box", 71.6, -87.6, 0, -18),
    v("hatch", -9.6, -25.2, -10, -32), v("hatch_feet", -14.6, -30.6, -115, -30), v("canyon", 0, -174.6, 0, -8), v("canyon_side", 7, -183, 40, 2), v("canyon_down", 2, -195, 160, 8),
    v("marker", -3.0, 19.2, 165, -8), v("cairn", 44.2, -45.2, 8, -20), v("wrench", -22, -13.9, 20, -45), v("initials", 24.2, 96.6, 8, -30), v("hopscotch", 9.7, 34.5, -28, -30),
    moment(6), moment(14), moment(22), moment(33), moment(48), moment(58), moment(76), moment(87),
]
