#!/usr/bin/env python3
"""Sculpts the machines, benches, loads and desks of the secret lab's hangar into art/models/lab_hangar/.

  ~/.cache/skyrise-tools/blender/bin/python tools/secret_lab/hangar_models.py              writes both files
  ... tools/secret_lab/hangar_models.py --look [NAME ...]    draws them to out/look/lab_hangar.jpg

lab_hangar.glb holds what stands still. tools/floors/lab_hangar.py puts it among the props' boxes with `sculpted`.
lab_hangar_moving.glb holds what the scripts hang on their pivots with MadeModel. Where both a model and a script
say where something is, such as a dial or a hinge, the model's file names the script.
"""
import importlib

from hangar_shapes import *

STILL, MOVING = {}, {}
for file in ("tractor", "stock", "benches", "gallery"):
    try:
        module = importlib.import_module("hangar_" + file)
    except ModuleNotFoundError:
        continue
    names = getattr(module, "THINGS", None)
    if file == "tractor":
        STILL["tractor"], MOVING["steering"] = module.tractor, module.steering
    else:
        STILL.update(names[0])
        MOVING.update(names[1])



def picture(nodes, out, columns, size):
    """Draws every thing alone, on one picture, from the side given as --from=x,y,z."""
    from PIL import Image, ImageDraw
    side = next(([float(v) for v in a[7:].split(",")] for a in sys.argv if a.startswith("--from=")), [.62, .55, 1.3])
    every, shots, spare = [t for things in nodes.values() for t in things], [], ROOT / "out/look/one.png"
    for name, things in nodes.items():
        for t in every:
            t.hide_render = t not in things
        spots = [t.matrix_world @ v.co for t in things for v in t.data.vertices]
        low, high = (Vector([pick(s[i] for s in spots) for i in range(3)]) for pick in (min, max))
        mid, far = (low + high) / 2, (high - low).length
        middle = (mid.x, mid.z, -mid.y)
        look(spare, [m + far * s for m, s in zip(middle, side)], middle, (size, size), 48)
        shot = Image.open(spare).convert("RGB")
        ImageDraw.Draw(shot).text((4, 4), f"{name} {high.x - low.x:.2f}x{high.z - low.z:.2f}x{high.y - low.y:.2f} {triangles(things)}t", "black")
        shots.append(shot)
    sheet = Image.new("RGB", (columns * size, -(-len(shots) // columns) * size))
    for i, shot in enumerate(shots):
        sheet.paste(shot, (i % columns * size, i // columns * size))
    sheet.save(out, quality=88)


start()
if "--look" in sys.argv:
    wanted = [a for a in sys.argv[sys.argv.index("--look") + 1:] if not a.startswith("--")]
    (ROOT / "out/look").mkdir(parents=True, exist_ok=True)
    picture({n: make() for n, make in {**STILL, **MOVING}.items() if not wanted or any(w in n for w in wanted)}, ROOT / "out/look/lab_hangar.jpg", 1 if len(wanted) == 1 else 4, 900 if len(wanted) == 1 else 480)
else:
    pack("art/models/lab_hangar", {"lab_hangar": {n: make() for n, make in STILL.items()}}, "The hangar's tractor, crane, loads, benches, desks and racks", "tools/secret_lab/hangar_models.py")
    start()
    pack("art/models/lab_hangar", {"lab_hangar_moving": {n: make() for n, make in MOVING.items()}}, "The hangar's tractor, crane, loads, benches, desks and racks", "tools/secret_lab/hangar_models.py")
