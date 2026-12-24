#!/usr/bin/env python3
"""Makes the sounds of the Merrow House's nursery, doll room and bathroom, like sounds.py.

  tools/audio/haunted_nursery.py            Make whatever is missing
  tools/audio/haunted_nursery.py haunted_nursery_tine   Make these again
"""
import sys

from synth import *


def tap(low, high, fade, loud=1.0):
    return decay(band(noise(max(0.04, fade * 5)), low, high), fade) * loud


def voiced(pitch, seconds, formants, breath=0.1):
    """A throat: a buzz at `pitch` (a number or a curve) through a few resonances."""
    n = int(seconds * RATE)
    curve = np.full(n, float(pitch)) if np.isscalar(pitch) else np.asarray(pitch)[:n]
    buzz = 2 * ((np.cumsum(curve) / RATE) % 1.0) - 1
    buzz = band(buzz, high=5200) + band(noise(seconds)[:n], 1500, 7000) * breath
    return sum(band(buzz, middle * (1 - wide), middle * (1 + wide)) * loud for middle, wide, loud in formants)


CHILD = [(560, 0.3, 1.0), (1500, 0.14, 0.45), (2900, 0.1, 0.4), (3900, 0.1, 0.2)]


def giggle(starts, high, falls):
    """Breathy little bursts, quick and uneven, each a little lower than the last."""
    placed = []
    for i, at in enumerate(starts):
        pitch = high * (1 - falls * i / len(starts)) * dice.uniform(0.97, 1.05)
        long = dice.uniform(0.07, 0.1)
        n = int(long * RATE)
        curve = pitch * (1 + 0.16 * np.sin(np.linspace(0.2, np.pi, n)))
        burst = voiced(curve, long, CHILD, 0.25) * np.sin(np.linspace(0, np.pi, n)) ** 0.7
        placed.append((at, shape(band(noise(0.07), 1800, 6500), 0.02, 0.03), 0.1))
        placed.append((at + 0.045, burst, dice.uniform(0.75, 1.0) * (1 - 0.45 * i / len(starts))))
    return room(mix(starts[-1] + 0.3, *placed), 1.0, 0.45, 5000)


def haunted_nursery_giggle_1():
    return giggle([0, 0.15, 0.29, 0.44, 0.6], 560, 0.25)


def haunted_nursery_giggle_2():
    return giggle([0, 0.13, 0.25, 0.37, 0.5, 0.64, 0.95, 1.08], 610, 0.3)


def haunted_nursery_giggle_3():
    return giggle([0, 0.17, 0.31, 0.44, 0.56, 0.69, 0.83, 0.98, 1.3, 1.46, 1.6], 640, 0.35)


def haunted_nursery_patter():
    """Small bare feet, running off across the boards."""
    steps = []
    at = 0.0
    for i in range(13):
        loud = 1.0 - i * 0.065
        steps.append((at, mix(0.2, (0, ring(150 + 14 * (i % 2), WOOD, 0.12), 0.8), (0, tap(200, 1600, 0.02), 0.8), (0.05, tap(500, 2500, 0.012), 0.2)), loud))
        at += dice.uniform(0.14, 0.17)
    return room(mix(at + 0.3, *steps), 0.7, 0.3, 3000)


def haunted_nursery_ball():
    """One bounce of a rubber ball on boards."""
    body = decay(sine(slide(210, 150, 0.2), 0.2), 0.09)
    return mix(0.3, (0, body, 1), (0, tap(300, 1800, 0.012), 0.6), (0.004, ring(130, WOOD, 0.15), 0.5))


def haunted_nursery_rock():
    """A rocker rolling over a board, which complains."""
    creak = voiced(slide(95, 140, 0.3), 0.3, [(620, 0.3, 1), (1500, 0.2, 0.4)], 0.02)
    return mix(0.6, (0, ring(120, WOOD, 0.2), 0.6), (0.03, shape(band(noise(0.35), 60, 340), 0.08, 0.2), 0.8), (0.12, shape(creak, 0.1, 0.15), 0.18))


def haunted_nursery_spring():
    """Boing, with a rattle after."""
    out = silence(1.1)
    for ratio, loud in ((1, 1), (2.02, 0.5), (3.1, 0.35), (4.7, 0.2)):
        wobble = 1 + 0.12 * np.exp(-times(1.1) * 3) * np.sin(2 * np.pi * 13 * times(1.1))
        out += decay(sine(170 * ratio * wobble, 1.1), 0.7 / ratio ** 0.4) * loud
    return mix(1.2, (0, out, 0.8), (0, tap(400, 5000, 0.03), 0.9), (0.02, ring(480, WOOD, 0.2), 0.6))


def haunted_nursery_tine():
    """One tooth of a music box comb, the A above middle C's own octave up."""
    return mix(1.8, (0, ring(880, [(1, 1, 1.3), (2.0, 0.12, 0.6), (5.4, 0.22, 0.12), (6.27, 0.12, 0.3), (12.2, 0.05, 0.05)], 1.8), 1), (0, tap(2500, 9000, 0.004), 0.25))


def haunted_nursery_clunk():
    return mix(0.35, (0, ring(300, METAL, 0.3), 0.5), (0, tap(200, 2500, 0.02), 1), (0.05, ring(210, WOOD, 0.15), 0.8))


def haunted_nursery_block():
    return mix(0.2, (0, ring(820, WOOD, 0.14), 0.9), (0, tap(900, 5000, 0.008), 0.6))


def haunted_nursery_blocks():
    """A dozen wooden blocks falling over."""
    return mix(0.95, *[(0.6 * dice.random() ** 1.4, mix(0.2, (0, ring(dice.uniform(620, 1150), WOOD, 0.14), 0.9), (0, tap(900, 5000, 0.008), 0.5)), dice.uniform(0.3, 1)) for _ in range(19)])


def haunted_nursery_claps():
    """A small audience, some of it in gloves."""
    claps = []
    for _ in range(9):
        at, every = dice.uniform(0, 0.5), dice.uniform(0.21, 0.3)
        glove = dice.random() < 0.5
        while at < 2.6:
            claps.append((at, tap(180, 900, 0.02) if glove else tap(700, 3200, 0.014), dice.uniform(0.25, 0.7) * min(1, (2.9 - at) / 1.2)))
            at += every * dice.uniform(0.92, 1.08)
    return room(mix(3.0, *claps), 0.9, 0.4, 3500)


def haunted_nursery_whistle():
    """A tin engine's whistle: two reeds and a good deal of air."""
    def toot(seconds):
        x = sine(1180, seconds) + 0.8 * sine(1485, seconds) + 0.3 * sine(2360, seconds) + band(noise(seconds), 1500, 5000) * 0.35
        return shape(x, 0.03, 0.08)
    return room(mix(1.1, (0, toot(0.22), 1), (0.32, toot(0.6), 1)), 0.6, 0.2)


def haunted_nursery_clink():
    return mix(0.4, (0, ring(2700, GLASS, 0.4), 0.8), (0, tap(3000, 9000, 0.004), 0.3))


def haunted_nursery_ting():
    """The toy telephone's one bell."""
    return mix(1.2, *[(i * 0.075, ring(1900, BELL, 0.9), 0.8 - i * 0.07) for i in range(6)])


def haunted_nursery_mama():
    """The bellows in a doll's chest."""
    n = 0.95
    t = times(n)
    mouth = np.clip(np.sin(2 * np.pi * (t / 0.46) - 0.7), 0, 1) ** 0.6
    pitch = 390 + 45 * np.sin(2 * np.pi * t / 0.46) - 60 * t
    hum = voiced(pitch, n, [(420, 0.3, 1)], 0.02)
    loud = voiced(pitch, n, [(1050, 0.25, 1), (1700, 0.15, 0.6), (3000, 0.1, 0.25)], 0.05)
    return shape(hum * 0.5 * (1 - 0.5 * mouth) + loud * mouth, 0.05, 0.12) + shape(band(noise(n), 800, 3000), 0.1, 0.3) * 0.02


def haunted_nursery_foot():
    """A small wet foot on tile."""
    return mix(0.3, (0, tap(250, 1800, 0.03), 1), (0.05, tap(1200, 6500, 0.03), 0.35), (0.09, tap(1800, 7000, 0.015), 0.2))


def haunted_nursery_pipes():
    """Old plumbing, clearing its throat."""
    knocks = [(at, ring(pitch, [(1, 1, 0.3), (2.4, 0.6, 0.2), (4.1, 0.4, 0.1), (6.3, 0.2, 0.06)], 0.5), loud) for at, pitch, loud in ((0, 190, 1), (0.21, 190, 0.8), (0.4, 184, 0.9), (0.98, 196, 0.5), (1.12, 190, 0.7))]
    groan = voiced(slide(62, 48, 1.8), 1.8, [(240, 0.4, 1), (560, 0.2, 0.5)], 0.0)
    return room(mix(2.4, *knocks, (0.45, shape(groan, 0.5, 0.7), 0.5)), 1.0, 0.35, 1800)


def haunted_nursery_heart():
    """Somebody's heart, in a jar or not."""
    beat = mix(0.6, (0, decay(sine(slide(68, 44, 0.25), 0.25), 0.14, 0.012), 1), (0.24, decay(sine(slide(80, 50, 0.2), 0.2), 0.1, 0.01), 0.7))
    return mix(3.8, *[(i * 0.92, beat, 1) for i in range(4)])


def loop_haunted_nursery_train():
    """Clockwork, and four wheels over the joints in the rails."""
    n = 3.2
    ticks = [(i * 0.05, tap(2500, 8000, 0.004), dice.uniform(0.1, 0.2)) for i in range(63)]
    joints = [(k * 0.4 + d, mix(0.08, (0, ring(1500, METAL, 0.08), 0.35), (0, tap(600, 4000, 0.01), 0.7)), 0.8) for k in range(8) for d in (0, 0.09)]
    roll = band(noise(n), 300, 1800) * 0.05
    return seamless(roll + mix(n, *ticks, *joints), 0.4)


def loop_haunted_nursery_marble():
    """A glass marble in a wooden gutter."""
    n = 3.0
    wave = 0.7 + 0.3 * sine(6.3, n)
    return seamless(band(noise(n), 500, 1700) * wave * 0.5 + band(noise(n), 2600, 5200) * wave * 0.15, 0.6)


def loop_haunted_nursery_hum():
    """A tin top, humming a chord."""
    n = 4.0
    x = sum(sine(pitch * (1 + 0.004 * sine(0.5, n)), n) * loud for pitch, loud in ((392, 1), (494, 0.7), (587, 0.5), (1176, 0.1)))
    return seamless(x * (0.85 + 0.15 * sine(8, n)) + band(noise(n), 400, 2500) * 0.08, 1.0)


def loop_haunted_nursery_clockwork():
    """Something with a great many small wheels."""
    n = 3.0
    ticks = [(i * 0.125, mix(0.05, (0, ring(2100 if i % 2 else 1750, METAL, 0.04), 0.4), (0, tap(1500, 7000, 0.006), 0.8)), 0.7) for i in range(24)]
    return seamless(band(noise(n), 250, 1400) * 0.07 * (1 + 0.5 * sine(16, n)) + mix(n, *ticks), 0.5)


def loop_haunted_nursery_purr():
    n = 4.0
    breath = 0.6 + 0.4 * sine(0.5, n)
    return seamless(band(noise(n), 60, 420) * (0.5 + 0.5 * np.sign(sine(25, n))) * breath + band(noise(n), 500, 1500) * 0.05 * breath, 1.0)


if __name__ == "__main__":
    made = {n: f for n, f in list(globals().items()) if n.startswith(("haunted_", "loop_haunted_")) and callable(f)}
    for name in sys.argv[1:] or [n for n in made if not (OUT / f"{n}.ogg").exists()]:
        save(name, made[name](), 0.6, 1 if name.startswith("loop") else 2)
        print(name)
