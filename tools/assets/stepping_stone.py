#!/usr/bin/env python3
"""Shapes the greenhouse's stepping stone, a worn slab .62 m wide.

    python3 tools/assets/stepping_stone.py [--look]     # writes art/models/stepping_stone/
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from white_room_table import *  # noqa: F403
from white_room_table import field, grain, mix


def slab():
    """An uneven round of limestone, its edge split and its top hollowed by feet, .045 high."""
    def spot(u, v):
        a = math.tau * u
        way = Vector((math.cos(a), math.sin(a), 0))
        reach = .29 * (1 + .1 * math.sin(a * 2 + .6) + .06 * math.sin(a * 3 + 2) + .045 * noise.noise(way * 2.6) + .025 * noise.noise(way * 7))
        # From the foot up the split edge, over a worn corner, and in to the middle.
        r, y = [(1.0, 0), (1.012, .008), (.985, .017), (1.0, .026), (.978, .034), (.95, .0395), (.9, .042), (.76, .0425), (.55, .041), (.32, .039), (.12, .038), (0, .038)][round(v * 11)]
        side = min(1, max(0, (r - .9) / .1))
        x, z = way.x * reach * r, way.y * reach * r
        chip = .02 * side * noise.noise(Vector((way.x * 9, way.y * 9, y * 60)))
        return x * (1 + chip), max(0, y + (.0035 * noise.noise(Vector((x, z, 0)) / .11) + .0012 * noise.noise(Vector((x, z, 3)) / .03)) * (y > .01)), z * (1 + chip)
    stone = field(52, 11, spot, "#ffffff r0.75", close=True, flip=True)
    def look_(p, c):
        base = mix("#bdb6a4", "#8f8a7a", 1.3 * grain(p, .09) - .15 + .35 * (grain(p, .012, 2) - .5))
        edge = math.hypot(p.x, p.z) > .25 or p.y < .03
        return base.lerp(Vector(kit._linear("#6c7650")), max(0, grain(p, .06, 5) - .45) * (1.6 if edge else .5))
    return shade([tint(stone, look_)], .05, .45)


if __name__ == "__main__":
    start()
    nodes = {"stepping_stone": slab()}
    if "--look" in sys.argv:
        sheet_of(nodes, ROOT / "out/look/stepping_stone.jpg", 1, 420)
    else:
        pack("art/models/stepping_stone", nodes, "A worn stepping stone", "tools/assets/stepping_stone.py")
