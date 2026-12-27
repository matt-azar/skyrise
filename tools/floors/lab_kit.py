"""What the parts of the secret lab share when they are laid out: materials, colors and heights.

  from lab_kit import *      (which brings in all of floor_kit too)
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *
import made_things

H, TALL, GALLERY = 3.5, 7.2, 3.0 # Rooms, the hangar, and the control gallery's floor

# Materials fixed to the world: for rooms, walls and things that never move
FLOOR, WALL, CONCRETE, APRON = "lab_floor", "lab_wall", "lab_concrete", "lab_apron"
CEILING = "lab_ceiling"
DRAB, BROWN = "#b3a88c r0.9", "lab_lino" # The front office only
# Paint for anything. Those with names are worn a little, by tools/assets/lab_paint.py
IVORY, SAND, STONE = "lab_ivory", "lab_sand", "lab_stone" # Enamel: cabinets, consoles, benches
ALUMINUM, STEEL, DARK = "lab_aluminum", "lab_steel", "lab_black"
RUBBER, BAKELITE = "#1a1a1b r0.9", "#17130f r0.35"
MAGENTA, YELLOW = "#a81f6b r0.5", "#e0b01c r0.5" # Warnings, and nothing else
PAPER, GLASS = "#e6dfc9 r0.9", "glass"
OFF_AMBER, AMBER, GREEN, RED = "#4a3412 r0.3", "#ffb347 g2", "#7dffa0 g2", "#ff4a3a g2" # Lamps and dials
VIOLET = "#b9a2ff g2" # Only what came with the craft
# Light: fluorescent tubes, the hangar's floodlights, desk lamps, and the craft
TUBE, FLOOD, WARM, STRANGE = "#eef0e0", "#ffe6bd", "#ffd09a", "#b9a2ff"
DOOR = "lab_door"


from made_things import bent, carton, file_box, parcel, seat, standing_book, stored


def door(id, at, w=0.95, h=2.1, mat=DOOR): return {"id": id, "kind": "door", "at": at, "width": w, "height": h, "material": mat}
def window(id, at, w=1.1, h=1.2, sill=0.95): return {**gap(id, at, w, h), "kind": "window", "sill": sill}
def tubes(id, x, z, y=H, e=1.0, r=6.0, rep=None, yaw=None): return Lt(id, x, z, y - 0.02, (1.25, 0.32), e, r, TUBE, rep=rep, yaw=yaw, mat="lab_tubes")
def desk_glow(id, x, z, y=1.5, e=0.7, r=3.5, c=WARM): return Lt(id, x, z, y, (0.2, 0.2), e, r, c, panel=False)


def made(name, *at, kit="lab_things", **more):
    """Something from tools/secret_lab/soft_things.py, among a prop's boxes. See tools/floors/made_things.py."""
    return made_things.made(name, *at, kit=kit, **more)
