#!/usr/bin/env python3
"""Lays out Halflight 108.3 on level 52, one file here for each room.

  tools/floors/radio/build.py    Write the floor's data and rebuild its scenes
"""
import sys,importlib,subprocess
from pathlib import Path
here=Path(__file__).parent; repo=Path(__file__).resolve().parents[3]
sys.path[:0]=[str(repo/'tools'),str(here),str(here.parent)]; sys.dont_write_bytecode=True
import floor_kit as k, base
props=dict(base.PROPS); places=list(base.PLACES); lights=list(base.LIGHTS); views=list(base.VIEWS)
for name in ("control","phone","library","news","transmitter","drama","live","decor"):
    m=importlib.import_module(name)
    for key in m.PROPS: assert key not in props,key
    props.update(m.PROPS); places+=m.PLACES; lights+=m.LIGHTS; views+=m.VIEWS
k.wprops("radio",props, apart=True); k.wfloor("radio",base.H,base.ROOMS,base.WALLS,places,lights,"radio_walnut")
floor=repo/"data/floors/radio.json"; floor.write_text(floor.read_text().replace('  "baseboard"','  "walls_hide": true,\n  "baseboard"',1))
k.stop(52,"Radio station","radio"); k.views(views,"radio_") if views else None
sys.exit(subprocess.run([str(repo/'scripts/generate')]).returncode)
