"""Furniture from tools/secret_lab/office_front.py and office_files.py, for lab_front.py and lab_files.py.

  from office_furniture import thing
  boxes = thing("counter")
"""
from floor_kit import b
import made_things


def thing(name, x=0, y=0, z=0, yaw=0, fit=(1, 1, 1), kit="lab_front"):
    """A piece of furniture among a prop's boxes, with its own origin at x, y, z. It is only seen: give it a `hit` as well."""
    scene, found = made_things._nodes(kit)
    return [{**b(1, 1, 1, x, y, z, "none", turn=[0, yaw, 0] if yaw else None, shape="model", scene=scene, only=node, fit=list(fit)), "size": [round(max(abs(high[i] - low[i]) * fit[i], .001), 5) for i in range(3)]} for node, low, high in found[name]]


def shelf_of(x0, x1, y, z, tall, seed, deep=.2, yaw=0, kinds=("book", "box", "carton")):
    """What fills an office's shelf from x0 to x1: books in runs, file boxes and cartons, no taller than `tall`."""
    import random
    pick, out, x = random.Random(seed), [], x0
    side = -1 if yaw == 180 else 1
    while x < x1 - .05:
        kind = pick.choice(kinds)
        if kind == "book":
            cover = pick.choice(("green", "gray", "brown", "buff", "red"))
            run = pick.randint(4, 8)
            for i in range(run):
                w, h = pick.uniform(.03, .05), min(tall - .03, pick.uniform(.23, .27))
                if x + w > x1:
                    break
                out += made_things.standing_book(w, h, deep * .95, x + w / 2, y, z + side * .02, cover, "bands" if i % 3 else "plain", yaw)
                x += w + .001
            x += pick.uniform(.03, .1)
            continue
        w = pick.uniform(.26, .4)
        if x + w > x1:
            break
        if kind == "box":
            out += made_things.file_box(w, min(tall - .03, pick.uniform(.22, .28)), deep * 1.25, x + w / 2, y, z, yaw + pick.uniform(-3, 3), pick.choice(("tan", "tan", "green", "gray")))
        else:
            out += made_things.carton(w, min(tall - .03, pick.uniform(.16, .26)), deep * 1.2, x + w / 2, y, z, yaw + pick.uniform(-4, 4), seed=pick.randrange(9))
        x += w + pick.uniform(.03, .12)
    return out
