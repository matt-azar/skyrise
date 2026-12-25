"""What the 25 levels of the finale share. See game/finale/finale.gd.

inferno.py, purgatorio.py and paradiso.py each write their levels with `level()`.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

FINALE = json.loads((R / "data/building.json").read_text())["finale"]
WITH_ELEVATOR = [-10, -18, 80, 87, 95]


def entry(level):
    return next(e for e in FINALE if e["level"] == level)


def beside(level, step):
    """The level before (-1) or after (1), if the player can walk there. The elevator joins
    the Inferno to Purgatorio, and nobody walks back from Paradiso."""
    order = [e["level"] for e in FINALE]
    i = order.index(level) + step
    if not 0 <= i < len(order) or {level, order[i]} == {-18, 80} or (level, step) == (87, -1):
        return None
    return order[i]


def gate(level, step, at, yaw, y=0, **more):
    """The way on (step 1) or back (-1). It faces `yaw`: 0 is south, 90 east."""
    to = beside(level, step)
    assert to is not None, f"nobody walks from {level} by {step}"
    return P("on" if step > 0 else "back", "finale_gate", at[0], at[1], yaw, y or None, leads_to=to, **more)


def elevator_core(material):
    """The walls around the elevator, for WITH_ELEVATOR."""
    return [wall("core_south", [-1.9, 1.3], [1.9, 1.3], material, [gap("elevator", 1.9, 1.2, 2.2)]),
            wall("core_north", [-1.9, -1.4], [1.9, -1.4], material),
            wall("core_west", [-1.9, -1.4], [-1.9, 1.3], material),
            wall("core_east", [1.9, -1.4], [1.9, 1.3], material)]


def around(rect, material, ways=None, **more):
    """Four walls around a rectangle [west, north, east, south]. `ways` has openings by side."""
    w, n, e, s_ = rect
    ways = ways or {}
    return [wall("north", [w, n], [e, n], material, ways.get("north"), **more), wall("south", [w, s_], [e, s_], material, ways.get("south"), **more),
            wall("west", [w, n], [w, s_], material, ways.get("west"), **more), wall("east", [e, n], [e, s_], material, ways.get("east"), **more)]


def level(number, height, rooms, walls, props, lights, kinds=None, **more):
    """Writes one level: its floor, and `kinds`, the props that only it has."""
    id = entry(number)["floor"]
    if number < 0:
        more["underground"] = True
    wprops(id, kinds or {}, apart=True)
    flat = {k: more.pop(k) for k in list(more) if not isinstance(more[k], list)}
    wfloor(id, height, rooms, walls, props, lights, **more)
    if flat:
        path = R / f"data/floors/{id}.json"
        path.write_text(path.read_text().replace(f'  "id": "{id}",\n', f'  "id": "{id}",\n' + "".join(f"  {json.dumps(k)}: {json.dumps(v)},\n" for k, v in flat.items()), 1))


def plain(number, floor, wall_, ceiling, light, height=7.0, size=(-18, -12, 18, 12)):
    """A bare room to stand in for a level until it is built."""
    west, north, east, south = size
    walls = around(size, wall_)
    if number in WITH_ELEVATOR:
        walls += elevator_core(wall_)
    props = [P("act", "finale_stand_in", 0, 7, 180)]
    if beside(number, -1) is not None:
        props.append(gate(number, -1, (west + 1.6, 0), 90))
    if beside(number, 1) is not None:
        props.append(gate(number, 1, (east - 1.6, 0), -90))
    lights = [Lt(f"light_{i}", x, z, height - 0.4, (0.4, 0.4), 2.2, 14, light, panel=False) for i, (x, z) in enumerate([(-10, -6), (10, -6), (-10, 7), (10, 7), (0, 8)])]
    level(number, height, [room("hall", list(size), floor, ceiling)], walls, props, lights)
