#!/usr/bin/env python3
"""Lays out Personne, the restaurant on level 3, from one file here for each room or trade.

  tools/floors/restaurant/build.py    Write the floor's data and rebuild its scenes

kit.py has the colors and curves, shell.py the rooms, walls and shared furniture. Each other
file has PROPS, PLACES (what stands on the floor), LIGHTS and VIEWS, and may have WALLS.
Ids and prop names start with the file's name: "bar_stool" stands on the floor, "rest_bar_stool"
is the prop.
"""
import importlib
import subprocess
import sys
import traceback
from pathlib import Path

HERE, REPO = Path(__file__).resolve().parent, Path(__file__).resolve().parents[3]
sys.path[:0] = [str(REPO / "tools"), str(HERE)]
sys.dont_write_bytecode = True
import floor_kit
import shell

LEVEL, FLOOR = 3, "restaurant"
places, lights, walls, views, broken = list(shell.PLACES), list(shell.LIGHTS), list(shell.WALLS), list(shell.VIEWS), []
floor_kit.wprops("restaurant", shell.PROPS, apart=True)
for path in sorted(HERE.glob("*.py")):
    area = path.stem
    if area in ("build", "kit", "shell"):
        continue
    try:
        module = importlib.import_module(area)
    except Exception: # The other rooms can still be built.
        traceback.print_exc()
        broken.append(area)
        continue
    for item in [*module.PLACES, *module.LIGHTS, *getattr(module, "WALLS", [])]:
        assert item["id"].startswith(area + "_"), f"{path.name}: {item['id']} must start with {area}_"
    for name in module.PROPS:
        assert name.startswith(f"rest_{area}_"), f"{path.name}: {name} must start with rest_{area}_"
    floor_kit.wprops(f"restaurant_{area}", module.PROPS, apart=True)
    places += module.PLACES
    lights += module.LIGHTS
    walls += getattr(module, "WALLS", [])
    views += [{**view, "name": f"restaurant_{area}_{view['name']}", "level": LEVEL} for view in module.VIEWS]
floor_kit.wfloor(FLOOR, shell.H, shell.ROOMS, walls, places, lights, "rest_wood")
data = REPO / f"data/floors/{FLOOR}.json"
data.write_text(data.read_text().replace('  "baseboard"', '  "walls_hide": true,\n  "baseboard"', 1))
floor_kit.stop(LEVEL, "Personne, restaurant", FLOOR)
if views:
    floor_kit.views(views, "restaurant_")
status = subprocess.run([str(REPO / "scripts/generate"), *sys.argv[1:]]).returncode
if broken:
    print("NOT BUILT, because their files have errors:", ", ".join(broken), file=sys.stderr)
sys.exit(status or bool(broken))
