#!/usr/bin/env python3
"""Writes data/props/bowling_music.json: the jukebox, its wall box, and the lounge's little stage.

Then run scripts/generate. The moving parts are in game/props/bowling/.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

OXBLOOD, CREAM, BRASS, CHARCOAL = "#5c1a1c r0.25", "#efe2c6 r0.5", "#b08a3c r0.28 m1", "#23211f r0.6"
TEAL, TANGERINE, MUSTARD = "#1d6b6e r0.4", "#d4622a r0.4", "#d9a030 r0.45"
CHROME = "chrome"
SPRING = 1.02  # Where the jukebox's arch starts to curve.


def arch(radius, foot=0.06, steps=32):
    """Up the left side, over the top and down the right."""
    return [[-radius, foot]] + [[-radius * math.cos(math.pi * i / steps), SPRING + radius * math.sin(math.pi * i / steps)]
                                for i in range(steps + 1)] + [[radius, foot]]


def arch_trim(radius, z, thickness, foot=0.06):
    return tube([[x, y, 0] for x, y in arch(radius, foot)], thickness, CHROME, 0, 0, z, sides=8)


def turned_prism(points, height, x, y, z, material, solid=False):
    """A plan outline of [x, z] points, standing `height` tall."""
    shape = prism([[p[0], -p[1]] for p in points], height, x, y, z, material, turn=[-90, 0, 0], solid=solid)
    # Turned about its own middle, so sink it by the difference.
    tall = max(0.001, *(-p[1] for p in points))
    shape["at"][1] = rn(y + height / 2 - tall / 2)
    shape["at"][2] = rn(z - tall / 2)
    shape["size"][1] = rn(tall)
    return shape


def jukebox():
    shell = arch(0.475) + arch(0.36)[::-1]
    boxes = [
        hit(0.95, 1.36, 0.62, 0, 0, -0.03),
        s(0.9, 0.06, 0.6, 0, 0, -0.04, CHARCOAL),
        prism(shell, 0.54, 0, 0, -0.07, OXBLOOD),
        prism(arch(0.47), 0.03, 0, 0, -0.3315, "bowling_walnut"),
        # The box below the window, and the floor the works stand on.
        b(0.72, 0.84, 0.5, 0, 0.06, -0.07, OXBLOOD),
        b(0.72, 0.012, 0.5, 0, 0.9, -0.07, "#1b1a1c r0.35 m1"),
        # Kick plate.
        b(0.93, 0.075, 0.02, 0, 0.06, 0.21, CHROME, r=0.008),
    ]
    for radius, thick in ((0.466, 0.011), (0.374, 0.011)):
        boxes.append(arch_trim(radius, 0.203, thick, 0.13))
    # Three fins swept round each shoulder.
    for i in range(3):
        for side in (-1, 1):
            y = 0.86 + i * 0.05
            boxes.append(tube([[side * 0.47, y, 0.17], [side * 0.482, y + 0.012, 0.0], [side * 0.482, y + 0.045, -0.16], [side * 0.474, y + 0.1, -0.3]], 0.011, CHROME, sides=8))
    # Speaker: cloth behind chrome waves, with a lit slot at each side.
    boxes += [b(0.7, 0.44, 0.02, 0, 0.145, 0.188, "#3a2413 r0.95")]
    for i in range(9):
        y = 0.165 + i * 0.05
        dip = 0.05 * math.sin(math.pi * (i + 0.5) / 9)
        boxes.append(tube([[-0.355, y, 0], [-0.2, y, 0.008], [-0.09, y + dip * 0.2, 0.018], [0, y + dip, 0.024], [0.09, y + dip * 0.2, 0.018], [0.2, y, 0.008], [0.355, y, 0]],
                          0.0065, CHROME, 0, 0, 0.206, sides=8))
    # A boomerang badge in the middle of them.
    boxes += [prism([[-0.13, 0.05], [0, 0.135], [0.13, 0.05], [0.085, 0.055], [0, 0.095], [-0.085, 0.055]], 0.014, 0, 0.29, 0.24, BRASS),
              prism([[0, 0], [0.012, 0.03], [0.05, 0.036], [0.014, 0.046], [0, 0.1], [-0.014, 0.046], [-0.05, 0.036], [-0.012, 0.03]], 0.018, 0, 0.29, 0.24, CREAM)]
    # The sloping title board.
    slope = [[-0.05, 0], [0.1425, 0], [0.1525, 0.02], [0, 0.28], [-0.05, 0.28]]
    boxes.append(prism([[-x, y] for x, y in slope], 0.7, 0, 0.62, 0.2, OXBLOOD, turn=[0, 90, 0]))
    boxes += [
        tube([[-0.355, 0, 0], [0.355, 0, 0]], 0.012, CHROME, 0, 0.632, 0.352, sides=10),
        tube([[-0.355, 0, 0], [0.355, 0, 0]], 0.01, CHROME, 0, 0.902, 0.2, sides=10),
        *[tube([[side * 0.355, 0.632, 0.352], [side * 0.355, 0.902, 0.2]], 0.009, CHROME, sides=8) for side in (-1, 1)],
        hit(0.72, 0.28, 0.14, 0, 0.62, 0.28),
    ]
    # Behind the glass: a brass sunburst on teal.
    boxes.append(prism(arch(0.365, 0.9), 0.008, 0, 0, -0.304, "#12484b r0.5"))
    for i in range(13):
        angle = math.pi * (i + 0.5) / 13
        far = 0.34 if i % 2 else 0.24
        boxes.append(tube([[0.07 * math.cos(angle), 0.07 * math.sin(angle), 0], [far * math.cos(angle), far * math.sin(angle), 0]], 0.0025, BRASS, 0, 1.0, -0.296, sides=5))
    return prop(boxes, script="bowling/jukebox")


def wall_box():
    boxes = [
        s(0.25, 0.018, 0.13, 0, 0, 0, CHROME, r=0.007),
        b(0.23, 0.2, 0.085, 0, 0.018, -0.015, "#d8dadb r0.22 m1", r=0.02),
        prism([[-0.115, 0]] + arc(0, 0, 0.115, 180, 0, 16) + [[0.115, 0]], 0.085, 0, 0.2, -0.015, "#d8dadb r0.22 m1"),
        b(0.196, 0.176, 0.01, 0, 0.034, 0.027, CHARCOAL),
        *[tube([[side * 0.11, 0.03, 0.03], [side * 0.11, 0.2, 0.03]], 0.005, CHROME, sides=8) for side in (-1, 1)],
    ]
    for i in range(5):
        angle = math.radians(30 + 30 * i)
        boxes.append(tube([[0.035 * math.cos(angle), 0.035 * math.sin(angle), 0], [0.1 * math.cos(angle), 0.1 * math.sin(angle), 0]], 0.003, CHROME, 0, 0.215, 0.029, sides=6))
    return prop(boxes, script="bowling/jukebox_wall_box")


STAGE_WIDTH, STAGE_DEPTH, STAGE_TALL = 3.2, 2.5, 0.18


def stage_outline(inset=0.0, steps=28):
    """A straight back, short straight sides and a bow front, as [x, z] around the middle."""
    half, back, bend = STAGE_WIDTH / 2 - inset, -STAGE_DEPTH / 2, 0.0
    deep = STAGE_DEPTH / 2 - bend - inset
    return [[-half, back]] + [[-half * math.cos(math.pi * i / steps), bend + deep * math.sin(math.pi * i / steps)] for i in range(steps + 1)] + [[half, back]]


def stage():
    boxes = [
        turned_prism(stage_outline(0.03), STAGE_TALL - 0.03, 0, 0, 0, "bowling_walnut"),
        turned_prism(stage_outline(), 0.03, 0, STAGE_TALL - 0.03, 0, "maple"),
        tube([[x, 0, z] for x, z in stage_outline(-0.004)[1:-1]], 0.008, BRASS, 0, STAGE_TALL - 0.036, 0, sides=8),
        tube([[x, 0, z] for x, z in stage_outline(0.022)[1:-1]], 0.006, BRASS, 0, 0.02, 0, sides=8),
        # The curtain's frame.
        *[b(0.09, 2.42, 0.09, side * 1.53, STAGE_TALL, -1.18, "bowling_walnut", r=0.02) for side in (-1, 1)],
        hit(3.2, 2.42, 0.2, 0, STAGE_TALL, -1.16),
        b(3.24, 0.3, 0.2, 0, 2.42, -1.14, "bowling_walnut", r=0.03),
        b(3.26, 0.018, 0.215, 0, 2.44, -1.14, BRASS, r=0.006),
        b(3.26, 0.018, 0.215, 0, 2.684, -1.14, BRASS, r=0.006),
    ]
    # A slubbed curtain in soft uneven pleats, dark to light like a horizon at night.
    front, back = [], []
    for i in range(181):
        x = -1.49 + 2.98 * i / 180
        fold = 0.032 * math.sin(i * 0.72 + 0.6 * math.sin(i * 0.13)) + 0.008 * math.sin(i * 1.9)
        front.append([x, -1.15 + fold])
        back.append([x, -1.17 + fold])
    boxes.append(turned_prism(front + back[::-1], 2.24, 0, STAGE_TALL + 0.012, 0, "#6e2224 r0.95"))
    # A brass starburst hung on it.
    for i in range(16):
        angle = 2 * math.pi * i / 16
        far = (0.62, 0.32, 0.46, 0.32)[i % 4]
        boxes.append(tube([[0.07 * math.cos(angle), 0.07 * math.sin(angle), 0], [far * math.cos(angle), far * math.sin(angle), 0]], 0.011, BRASS, 0, 1.72, -1.07, sides=6))
        boxes.append(sph(0.06, 0.06, 0.06, far * math.cos(angle), 1.72 + far * math.sin(angle) - 0.03, -1.07, (TEAL, BRASS, TANGERINE, BRASS)[i % 4], 10))
    boxes.append(sph(0.2, 0.2, 0.07, 0, 1.62, -1.07, CREAM, 16))
    # Footlight shells along the bow. Their bulbs are in the script.
    for x, z, yaw in footlights():
        boxes.append(b(0.16, 0.085, 0.02, x, STAGE_TALL, z, BRASS, r=0.009, turn=[-14, yaw, 0]))
        boxes.append(b(0.15, 0.012, 0.07, x - 0.02 * math.sin(math.radians(yaw)), STAGE_TALL, z - 0.02 * math.cos(math.radians(yaw)), BRASS, turn=[0, yaw, 0]))
    return prop(boxes, script="bowling/stage")


def footlights():
    """[x, z, yaw] of six lights on the bow, leaving the middle clear for whoever sings."""
    found = []
    for degrees in (28, 45, 62, 118, 135, 152):
        a = math.radians(degrees)
        found.append((math.cos(a) * 1.5, math.sin(a) * 1.15, math.degrees(math.atan2(math.cos(a) * 1.15, math.sin(a) * 1.5))))
    return found


def microphone():
    boxes = [
        lathe([[0.001, 0], [0.15, 0], [0.155, 0.008], [0.15, 0.02], [0.05, 0.034], [0.022, 0.05], [0.018, 0.075], [0.001, 0.075]], 0, 0, 0, CHROME, solid=True),
        cyl(0.022, 0.85, 0, 0.07, 0, CHROME),
        cyl(0.034, 0.05, 0, 0.9, 0, "#c9ccd0 r0.3 m1"),
        cyl(0.015, 0.5, 0, 0.93, 0, CHROME),
        hit(0.05, 1.4, 0.05, 0, 0, 0),
    ]
    return prop(boxes, script="bowling/stage_microphone")


def dance_floor():
    """A sixteen-pointed star laid in wood. It stands 8 mm proud, too little to feel."""
    half, tall = 1.75, 0.008
    light, dark, warm = "maple", "bowling_walnut", "#8a5228 r0.42"
    boxes = [b(3.5, tall - 0.003, 3.5, 0, 0, 0, dark)]
    # Rays from the middle out to a circle, in turn long and short.
    rays, reach = 16, 1.42
    for i in range(rays):
        a, wide = 2 * math.pi * i / rays, math.pi / rays
        far = reach if i % 2 == 0 else reach * 0.72
        for side, wood in ((-1, light), (1, warm if i % 4 else TEAL.replace("0.4", "0.42"))):
            tip = [far * math.cos(a), far * math.sin(a)]
            hip = [reach * 0.34 * math.cos(a + side * wide), reach * 0.34 * math.sin(a + side * wide)]
            boxes.append(turned_prism(shift([[0, 0], tip, hip]), tall, *middle([[0, 0], tip, hip]), wood))
    ring = lambda r, n=64: [[r * math.cos(2 * math.pi * k / n), r * math.sin(2 * math.pi * k / n)] for k in range(n)]
    for i in range(64):
        a, c = 2 * math.pi * i / 64, 2 * math.pi * (i + 1) / 64
        quad = [[1.5 * math.cos(a), 1.5 * math.sin(a)], [1.6 * math.cos(a), 1.6 * math.sin(a)], [1.6 * math.cos(c), 1.6 * math.sin(c)], [1.5 * math.cos(c), 1.5 * math.sin(c)]]
        boxes.append(turned_prism(shift(quad), tall, *middle(quad), light if i % 2 else warm))
    for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        corner = [[x * 1.68, z * 1.68], [x * 1.18, z * 1.68], [x * 1.68, z * 1.18]]
        boxes.append(turned_prism(shift(corner), tall, *middle(corner), light))
    edge = 0.03
    for turn in range(4):
        long = turn % 2 == 0
        at = (0, (half - edge / 2) * (1 if turn == 0 else -1)) if long else ((half - edge / 2) * (1 if turn == 1 else -1), 0)
        boxes.append(b(3.5 if long else edge, tall + 0.001, edge if long else 3.5, at[0], 0, at[1], BRASS))
    return prop(boxes)


def middle(points):
    xs, zs = [p[0] for p in points], [p[1] for p in points]
    return (min(xs) + max(xs)) / 2, 0, (min(zs) + max(zs)) / 2


def shift(points):
    x, _, z = middle(points)
    return [[p[0] - x, p[1] - z] for p in points]


def drums():
    shell, hoop = "#1d6b6e r0.25", CHROME
    boxes = [hit(1.3, 0.75, 0.9, 0, 0, 0)]
    drum = lambda dia, h, x, y, z, turn=None: [cyl(dia, h, x, y, z, shell, turn=turn), cyl(dia + 0.02, 0.018, x, y + 0.004, z, hoop), cyl(dia + 0.02, 0.018, x, y + h - 0.022, z, hoop),
                                               cyl(dia - 0.01, 0.004, x, y + h - 0.002, z, "#ece6d8 r0.7")]
    legs = lambda x, z, y, spread, n=3, turn=0: [tube([[0, y, 0], [spread * math.cos(turn + 2 * math.pi * k / n), 0.008, spread * math.sin(turn + 2 * math.pi * k / n)]], 0.007, CHROME, x, 0, z, sides=6) for k in range(n)]
    # Kick drum on its side, facing the room (+Z).
    boxes += [cyl(0.52, 0.36, 0, 0.09, 0.05, shell, turn=[90, 0, 0]), cyl(0.545, 0.025, 0, 0.2575, 0.235, "#7a2430 r0.35", turn=[90, 0, 0]),
              cyl(0.545, 0.025, 0, 0.2575, -0.135, "#7a2430 r0.35", turn=[90, 0, 0]), cyl(0.5, 0.004, 0, 0.268, 0.2475, CREAM, turn=[90, 0, 0]), cyl(0.5, 0.004, 0, 0.268, -0.1475, CREAM, turn=[90, 0, 0])]
    boxes += [tube([[side * 0.24, 0.2, 0.18], [side * 0.36, 0.008, 0.26]], 0.007, CHROME, sides=6) for side in (-1, 1)]
    # Snare on its stand, to the drummer's left. The drummer sits at -Z and looks at +Z.
    boxes += drum(0.36, 0.14, 0.32, 0.5, -0.32) + [cyl(0.02, 0.4, 0.32, 0.1, -0.32, CHROME)] + legs(0.32, -0.32, 0.18, 0.24)
    boxes += [tube([[0.16 * math.cos(a), 0.498, 0.16 * math.sin(a)], [0, 0.42, 0]], 0.006, CHROME, 0.32, 0, -0.32, sides=6) for a in (0.4, 2.5, 4.6)]
    # Stands for the hi-hat and the ride. The cymbals are in the script.
    boxes += [cyl(0.018, 0.84, 0.66, 0.02, -0.12, CHROME)] + legs(0.66, -0.12, 0.22, 0.26, turn=0.5)
    boxes += [cyl(0.02, 0.7, -0.52, 0.02, 0.0, CHROME), tube([[-0.52, 0.7, 0.0], [-0.44, 1.0, 0.03]], 0.007, CHROME, sides=6)] + legs(-0.52, 0.0, 0.22, 0.27, turn=1.6)
    # The stool.
    boxes += [s(0.34, 0.07, 0.34, 0, 0.47, -0.72, "#5c1a1c r0.35", shape="cylinder"), cyl(0.35, 0.012, 0, 0.462, -0.72, CHROME), cyl(0.035, 0.36, 0, 0.11, -0.72, CHROME)] + legs(0, -0.72, 0.2, 0.22, turn=0.3)
    # Words on the front of the kick drum are in the script.
    return prop(boxes, script="bowling/stage_drums")


if __name__ == "__main__":
    wprops("bowling_music", {
        "bowling_jukebox": jukebox(),
        "bowling_wall_box": wall_box(),
        "bowling_stage": stage(),
        "bowling_microphone": microphone(),
        "bowling_dance_floor": dance_floor(),
        "bowling_drums": drums(),
    }, apart=True)
