#!/usr/bin/env python3
"""Lays out the security floor on levels 47 to 50, one file here for each room.

  tools/floors/security/build.py    Write the floor's data and rebuild its scenes
"""
import sys,importlib,subprocess
from pathlib import Path
here=Path(__file__).parent; repo=Path(__file__).resolve().parents[3]
sys.path[:0]=[str(repo/'tools'),str(repo/'tools/floors'),str(here)]; sys.dont_write_bytecode=True
import floor_kit as k, base
props=dict(base.PROPS); places=list(base.PLACES); lights=list(base.LIGHTS); views=list(base.VIEWS)
for file in sorted(here.glob("room_*.py")):
    m=importlib.import_module(file.stem)
    for key in m.PROPS: assert key not in props,key
    props.update(m.PROPS); places+=m.PLACES; lights+=getattr(m,"LIGHTS",[]); views+=getattr(m,"VIEWS",[])
places.sort(key=lambda p:p["kind"]!="sec_net")  # Props come in one by one, and most ask for the net.
k.wprops("security",props,apart=True)
k.wfloor("security",base.H,base.ROOMS,base.WALLS,places,lights,wells=base.WELLS,stairs=base.STAIRS,decks=base.DECKS,rails=base.RAILS,light_detail=0.7,faint_light={"color": "#a9b0bf", "energy": 0.12})
for i,name in enumerate(("Building security","Building security, second tier","Building security, the Eye","Building security, lamp deck")):
    k.stop(47+i,name,"security",i)
k.views(views,"security_")
sys.exit(subprocess.run([str(repo/'scripts/generate')]).returncode)
