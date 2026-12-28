#!/usr/bin/env python3
"""Lays out the new Inferno, B10 to B18: one floor of nine stories round a shaft.

  tools/floors/inferno/build.py    Write the floor's data and rebuild its scenes

shell.py has the shaft, the stairs, the outer walls and the piers. Each level has a file of its
own, b10.py to b18.py, which may define:

  LOOK     Materials: "floor", "ceiling", "wall", "outer" (outer walls), "west" and "east" (floors of
           the rooms beside the elevator), "stairs" and "rail" (of the flight down from it)
  PROPS    Its own props, named inferno_b13_<name>. Any prop of another floor can be placed too
  PLACES, WALLS, LIGHTS   Ids start with b13_. Heights count from that level's floor
  VIEWS    ("name", (x, z), yaw, pitch, eye height or None, {more})

Edit these, not the JSON. `./play --finale --next` plays it.
"""
import importlib
import json
import subprocess
import sys
import traceback
from pathlib import Path

HERE, REPO = Path(__file__).resolve().parent, Path(__file__).resolve().parents[3]
sys.path[:0] = [str(HERE), str(REPO / "tools")]
sys.dont_write_bytecode = True
import floor_kit
import shell

FLOOR = "inferno"
areas, looks, broken = {}, {}, []
for number in shell.UP:
    if not (HERE / f"b{number}.py").exists():
        continue
    try:
        areas[number] = importlib.import_module(f"b{number}")
        looks[number] = getattr(areas[number], "LOOK", {})
    except Exception: # The other levels can still be built.
        traceback.print_exc()
        broken.append(f"b{number}")
rooms, walls, props, more = shell.build(looks)
lights = [light for number in shell.UP if number not in areas for light in floor_kit.on(shell.storey(number), *shell.plain_lights(number))]
views = [{"name": f"inferno_b{number}_{name}", "level": -number, "finale": True, "next": True, "at": [x, 1.67, z], "yaw": yaw, "pitch": pitch}
         for number in shell.UP for name, x, z, yaw, pitch in (("shaft", -4.0, 6.4, 205, -14), ("across", 0.0, 24.6, 0, -8))]
floor_kit.wprops("inferno", shell.PROPS, apart=True)
for number, module in areas.items():
    start = f"b{number}_"
    for item in [*getattr(module, "PLACES", []), *getattr(module, "WALLS", []), *getattr(module, "LIGHTS", [])]:
        assert item["id"].startswith(start), f"b{number}.py: {item['id']} must start with {start}"
    for name in getattr(module, "PROPS", {}):
        assert name.startswith("inferno_" + start), f"b{number}.py: {name} must start with inferno_{start}"
    floor_kit.wprops(f"inferno_b{number}", getattr(module, "PROPS", {}), apart=True)
    props += floor_kit.on(shell.storey(number), *getattr(module, "PLACES", []))
    walls += floor_kit.on(shell.storey(number), *[{"height": shell.HIGH[number], **item} for item in getattr(module, "WALLS", [])])
    lights += floor_kit.on(shell.storey(number), *getattr(module, "LIGHTS", []))
    for name, (x, z), yaw, pitch, *rest in getattr(module, "VIEWS", []):
        views.append({"name": f"inferno_b{number}_{name}", "level": -number, "finale": True, "next": True, "at": [x, rest[0] if rest and rest[0] else 1.67, z], "yaw": yaw, "pitch": pitch, **(rest[1] if len(rest) > 1 else {})})
floor_kit.wfloor(FLOOR, 4.7, rooms, walls, props, lights, None, 0.4, {"color": "#8a8f9c", "energy": 0.05}, **more)
data = REPO / f"data/floors/{FLOOR}.json"
data.write_text(data.read_text().replace('  "height"', '  "underground": true,\n  "height"', 1))
(REPO / f"data/finale/views/{FLOOR}.json").write_text("[\n" + ",\n".join("  " + json.dumps(view) for view in views) + "\n]\n")
status = subprocess.run([str(REPO / "scripts/generate"), *sys.argv[1:]]).returncode
if broken:
    print("NOT BUILT, because their files have errors:", ", ".join(broken), file=sys.stderr)
sys.exit(status or bool(broken))
