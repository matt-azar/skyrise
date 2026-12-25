#!/usr/bin/env python3
"""What stands on a round foot: the posts of the line, the sign at its end and the number machine.

  blender-python tools/waiting/models/posts.py [folder for pictures]
"""
from parts import *

FOOT = [(0, .0), (.168, 0), (.172, .004), (.172, .011), (.168, .017), (.15, .0245), (.11, .034), (.07, .043), (.045, .05), (.037, .056), (.0345, .064), (.0345, .072), (.029, .076)]


def foot(finish=CHROME):
    return [lathe(FOOT, finish, sides=28, crease=30)]


def post():
    """A belt post: a weighted foot, a tube and a head with a slot for a belt on each side."""
    dark = "#3a342c r0.32 m0.8"
    made = foot()
    made.append(lathe([(.029, .07), (.029, .895), (.033, .9), (.033, .908)], CHROME, sides=20))
    made.append(lathe([(.033, .9), (.0365, .903), (.0365, .984), (.033, .99), (.033, .996), (.0365, 1.0), (.0365, 1.012), (.031, 1.024), (.018, 1.031), (0, 1.033)], dark, sides=20, crease=25))
    for k in range(4):
        made += place([box((.009, .064, .006), (0, .912, .0345), dark, r=.0015, steps=1), box((.0045, .054, .004), (0, .917, .0365), HOLE.replace("r0.9", "r0.32 m0.8"))], (0, 0, 0), (0, 90 * k, 0))
        made += place([box((.007, .062, .007), (s * .0075, .913, .0345), dark, r=.002, steps=1) for s in (-1, 1)], (0, 0, 0), (0, 90 * k, 0))
    return made


def placard():
    """A sign in a frame with round corners, on a pole."""
    made = foot()
    made.append(lathe([(.029, .07), (.022, .08), (.0125, .084), (.0125, .985)], CHROME, sides=16))
    made.append(loft([ring(.09, .04, .015, .965), ring(.1, .044, .016, .972), ring(.1, .044, .016, .988), ring(.07, .034, .012, .998)], CHROME))
    made.append(box((.424, .324, .021), (0, 1.008, 0), BLACK, r=.002, steps=1))
    outline = rounded(.446, .346, .022, 0, 1.17, 4)
    made.append(cut_out(outline, .03, CHROME, r=.004, holes=[rounded(.418, .318, .012, 0, 1.17, 4)]))
    return made


def dispenser():
    """The red machine: a round drum for the roll, a face that slopes, and a dark beak where the paper hangs out."""
    made = [lathe([(0, 0), (.198, 0), (.203, .004), (.203, .013), (.197, .02), (.17, .029), (.12, .039), (.075, .05), (.05, .059), (.042, .07), (.036, .085)], CHROME, sides=32, crease=30)]
    made.append(lathe([(.034, .07), (.034, .885), (.045, .89), (.052, .9), (.052, .925), (.03, .93)], CHROME, sides=20))

    def slice_(z, w, low, high, r):
        return [(x, y, z) for x, y in rounded(w, high - low, r, 0, (low + high) / 2, 6)]
    body = [slice_(-.083, .15, 1.0, 1.17, .06), slice_(-.08, .19, .975, 1.195, .07), slice_(-.068, .218, .955, 1.215, .075), slice_(-.045, .234, .938, 1.228, .078), slice_(0, .24, .932, 1.232, .08),
            slice_(.045, .238, .934, 1.231, .078), slice_(.066, .228, .944, 1.222, .072), slice_(.076, .214, .957, 1.21, .064), slice_(.0795, .19, .975, 1.195, .052)]
    made.append(loft(body, RED, crease=60))
    made += [lathe([(.052, 0), (.052, .003), (.047, .006), (.018, .006), (.016, .0085), (0, .009)], "#8f3422 r0.3", (s * .1185, 1.1, -.005), (0, 0, -90 * s), sides=24) for s in (-1, 1)]
    made.append(box((.243, .0012, .11), (0, 1.081, -.004), "#6e2517 r0.3"))
    # The beak: two lips with a gap, and teeth to tear on.
    made.append(loft([face(.12, .066, .02, .058, 0, .975), face(.108, .054, .016, .085, 0, .972), face(.092, .04, .012, .1, 0, .967), face(.088, .036, .01, .1025, 0, .967)], BLACK))
    made.append(box((.064, .01, .004), (0, .957, .1015), HOLE))
    teeth = [(-.03 + .06 * k / 20, .0 if k % 2 else .004) for k in range(21)]
    made.append(cut_out([(-.033, .014), *teeth, (.033, .014)][::-1], .0012, CHROME, (0, .957, .1045)))
    # A plate behind the words, with a raised edge.
    made.append(frame(.196, .056, [(0, 0), (.0015, .0012), (.004, .0012), (.005, .0003)], "#9c3a26 r0.3", (0, 1.14, .0797), filled=True))
    return made


if __name__ == "__main__":
    folder = pictures()
    if folder:
        start()
        post()
        place(placard(), (.6, 0, 0))
        place(dispenser(), (1.2, 0, 0))
        see(folder + "/posts.png", (1.5, 1.5, 2.4), (.6, .6, 0), (900, 700), 45)
        see(folder + "/posts_head.png", (.15, 1.15, .5), (0, .96, 0), (500, 500), 60)
        see(folder + "/dispenser.png", (1.45, 1.35, .7), (1.2, 1.07, 0), (600, 600), 60)
    for name, make in (("post", post), ("placard", placard), ("dispenser", dispenser)):
        start()
        export(name, {name: make()})
