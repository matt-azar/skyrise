#!/usr/bin/env python3
"""Makes the sounds of the jazz club's front, the shop and the foyer, in art/sounds.

  tools/audio/jazz_front.py          Make whatever is missing
  tools/audio/jazz_front.py NAME     Make these again
"""
import sys

from synth import *


def burst(seconds, low, high, fade, attack=0.002):
    return decay(band(noise(seconds), low, high), fade, attack)


def jazz_front_snip():
    """Long tailor's shears through cloth: a hiss that ends in a click."""
    hiss = band(noise(0.26), 2200, 9000) * np.linspace(0.3, 1, int(0.26 * RATE)) ** 1.5
    return mix(0.55, (0, shape(hiss, 0.03, 0.02), 0.5), (0, ring(3100, METAL, 0.2, 0.01), 0.05), (0.25, ring(2450, METAL, 0.28, 0.01), 0.3), (0.25, burst(0.06, 700, 6000, 0.02), 0.9))


def jazz_front_pull():
    """A bolt turning over twice on the counter as its cloth is drawn off."""
    out = shape(band(noise(0.7), 500, 4200), 0.1, 0.3) * 0.22
    return mix(0.75, (0, out, 1), (0.08, burst(0.2, 70, 420, 0.1), 1.0), (0.4, burst(0.2, 70, 420, 0.1), 0.8))


def jazz_front_fold():
    return mix(0.7, (0, shape(band(noise(0.35), 400, 3500), 0.12, 0.15), 0.4), (0.3, burst(0.25, 120, 1400, 0.09), 0.9))


def jazz_front_paper():
    """Brown paper off a roll, torn along the bar, and folded three times."""
    out = shape(band(noise(0.5), 700, 6000), 0.15, 0.1) * 0.4
    tear = band(noise(0.25), 1500, 9000) * (0.6 + 0.4 * np.sign(sine(90, 0.25)))
    parts = [(0, out, 1), (0.52, shape(tear, 0.01, 0.03), 0.9)]
    for i in range(3):
        start = 0.95 + i * 0.35
        for k in range(9):
            parts.append((start + dice.uniform(0, 0.24), burst(0.07, 900, 7000, dice.uniform(0.008, 0.04)), dice.uniform(0.2, 0.8)))
    return mix(2.1, *parts)


def jazz_front_string():
    out = shape(sine(slide(300, 900, 0.3), 0.3) * 0.06 + band(noise(0.3), 1800, 6000) * 0.25, 0.02, 0.05)
    return mix(0.6, (0, out, 1), (0.3, ring(420, WOOD, 0.15), 0.4), (0.32, burst(0.1, 900, 5000, 0.04), 0.5))


def loop_jazz_front_treadle():
    """A treadle sewing machine: twelve stitches, the belt and the iron rocker."""
    one = 0.125
    parts = []
    for i in range(12):
        t = i * one
        parts += [(t, ring(1300, METAL, 0.06, 0.02), 0.16), (t, burst(0.04, 500, 5000, 0.015), 0.7), (t + 0.06, burst(0.04, 300, 2200, 0.02), 0.45), (t + 0.06, ring(700, METAL, 0.05), 0.08)]
        if i % 3 == 0:
            parts.append((t + 0.02, burst(0.16, 60, 300, 0.09, 0.02), 1.0))
    return mix(12 * one, *parts) + band(noise(12 * one), 200, 900) * 0.03


def jazz_front_carrier():
    """A cash carrier shot along its wire: the spring, the hum, the stop at the far end."""
    n = 1.5
    hum = sine(slide(260, 420, n, 0.5), n) * 0.25 + band(noise(n), 900, 5200) * 0.35
    hum *= np.interp(times(n), [0, 0.12, 1.2, n], [0, 1, 0.55, 0.3])
    return mix(1.9, (0, ring(520, METAL, 0.4, 0.02), 0.5), (0, burst(0.1, 200, 3000, 0.04), 0.8), (0.03, hum, 0.6), (1.5, burst(0.12, 150, 1800, 0.05), 0.9), (1.5, ring(900, METAL, 0.3), 0.25))


def jazz_front_hatch():
    """A small steel shutter, slid back."""
    slip = band(noise(0.22), 700, 5000) * np.linspace(0.4, 1, int(0.22 * RATE))
    return mix(0.6, (0, shape(slip, 0.02, 0.02), 0.5), (0.21, ring(640, METAL, 0.35, 0.02), 0.7), (0.21, burst(0.06, 200, 3000, 0.03), 1.0))


def jazz_front_bolts():
    """Two steel bolts drawn, then the weight of the door."""
    slam = lambda p: mix(0.4, (0, burst(0.05, 200, 3500, 0.02), 1), (0, ring(p, METAL, 0.35, 0.02), 0.6), (0.01, burst(0.2, 50, 220, 0.1), 0.8))
    creak = shape(sine(slide(105, 88, 0.8) * (1 + 0.03 * np.sin(2 * np.pi * 31 * times(0.8))), 0.8), 0.15, 0.4) * 0.14
    return room(mix(1.9, (0, slam(310), 0.8), (0.33, slam(270), 1), (0.8, creak, 1), (0.8, shape(band(noise(0.9), 60, 260), 0.2, 0.5), 0.4)), 0.5, 0.15)


def jazz_front_steel_shut():
    return room(mix(0.9, (0, burst(0.4, 45, 260, 0.2), 1.2), (0, ring(180, METAL, 0.7, 0.02), 0.5), (0.02, burst(0.08, 300, 3000, 0.03), 0.8), (0.3, ring(420, METAL, 0.3), 0.35)), 0.5, 0.2)


def jazz_front_shelves():
    """A wall of shelves coming round on a pivot, with everything on it."""
    n = 1.9
    roll = band(noise(n), 40, 190) * np.interp(times(n), [0, 0.25, 1.5, n], [0, 1, 0.8, 0])
    parts = [(0, ring(230, WOOD, 0.3), 0.9), (0, burst(0.08, 300, 2500, 0.03), 0.6), (0.05, roll, 1.1)]
    for _ in range(16):
        parts.append((dice.uniform(0.2, 1.6), ring(dice.uniform(300, 900), WOOD, 0.12), dice.uniform(0.04, 0.16)))
    creak = shape(sine(slide(330, 270, 0.7) * (1 + 0.02 * np.sin(2 * np.pi * 23 * times(0.7))), 0.7), 0.2, 0.3) * 0.06
    return mix(n + 0.3, *parts, (0.4, creak, 1), (n - 0.05, burst(0.15, 60, 400, 0.07), 0.8))


def jazz_front_knock():
    """Knuckles on steel: two, a rest, and one."""
    one = lambda: mix(0.35, (0, burst(0.06, 120, 900, 0.03), 1), (0, ring(205, METAL, 0.3, 0.02), 0.5))
    return room(mix(1.1, (0, one(), 0.9), (0.2, one(), 1), (0.62, one(), 1)), 0.4, 0.15)


def jazz_front_tag():
    """A brass tag put down on a counter, settling."""
    parts, t = [], 0.0
    for i in range(9):
        parts.append((t, ring(4100, METAL, 0.2, 0.015), 0.6 * 0.72 ** i))
        t += 0.09 * 0.78 ** i
    return mix(0.8, *parts)


def jazz_front_tip():
    """A quarter dropped in a glass dish."""
    parts, t = [], 0.0
    for i in range(12):
        parts += [(t, ring(5200, METAL, 0.18, 0.02), 0.35 * 0.8 ** i), (t, ring(2100, GLASS, 0.35), 0.4 * 0.75 ** i)]
        t += 0.1 * 0.82 ** i
    return mix(1.0, *parts)


def jazz_front_clink():
    """Bottles in a crate that is marked as thread."""
    parts = []
    for _ in range(11):
        parts.append((dice.uniform(0, 0.5), ring(dice.uniform(1500, 2900), GLASS, 0.35), dice.uniform(0.2, 0.7)))
    return mix(1.0, (0, burst(0.2, 100, 900, 0.09), 0.6), *parts)


def jazz_front_sweep():
    a = shape(band(noise(0.42), 900, 6500), 0.12, 0.2) * 0.6
    return mix(0.95, (0, a, 1), (0.47, a[::-1], 0.8))


def jazz_front_wind():
    """Seven turns of a clock's key."""
    parts = []
    for i in range(7):
        for k in range(5):
            parts.append((i * 0.24 + k * 0.026, ring(1900, METAL, 0.05, 0.03), 0.3 + 0.1 * (k == 4)))
            parts.append((i * 0.24 + k * 0.026, burst(0.02, 900, 6000, 0.008), 0.5))
    return mix(1.9, *parts)


def jazz_front_knob():
    """A vending knob: drawn out, let go, and something drops."""
    return mix(1.0, (0, shape(band(noise(0.2), 400, 2800), 0.03, 0.02), 0.3), (0.2, ring(820, METAL, 0.2), 0.35), (0.42, burst(0.05, 200, 3500, 0.02), 1), (0.42, ring(560, METAL, 0.3), 0.4), (0.62, burst(0.1, 150, 1500, 0.04), 0.8), (0.7, burst(0.1, 200, 2200, 0.03), 0.35))


def jazz_front_spin():
    """A wire rack turning, slower and slower."""
    parts, t, gap = [], 0.0, 0.055
    while t < 1.7:
        parts.append((t, ring(2600, METAL, 0.05, 0.05), 0.25))
        parts.append((t, burst(0.02, 1500, 7000, 0.008), 0.25))
        t += gap
        gap *= 1.13
    return mix(1.9, *parts)


def loop_jazz_front_wall():
    """The band through a wall: twelve bars in F, mostly the bass and the drummer's foot."""
    tempo, beats = 126, 48
    chords = [5, 10, 5, 5, 10, 10, 5, 2, 7, 0, 5, 0] # The root of each bar: F7, B flat 7, D7, G minor, C7.
    walk, comp = [], []
    for i, root in enumerate(chords):
        after = chords[(i + 1) % 12]
        low = root + 24 + (12 if root < 5 else 0)
        aim = after + 24 + (12 if after < 5 else 0)
        for k, note in enumerate((low, low + (3 if root in (2, 7) else 4), low + 7, aim + (1 if aim < low + 7 else -1))):
            walk.append((i * 4 + k, note, 0.92, 0.9))
        third = 3 if root in (2, 7) else 4
        for when in ((0.66, 0.35), (2.5, 0.5), (3.66, 0.3)) if i % 2 else ((1.5, 0.5), (2.66, 0.3)):
            for step in (third, 10, 14):
                comp.append((i * 4 + when[0], root + 48 + step, 0.3, when[1]))
    x = play(bass, walk, tempo, beats) * 0.9 + play(piano, comp, tempo, beats) * 0.35
    beat = 60 / tempo
    n = len(x)
    for i in range(beats):
        for start, sound in ((i * beat, kick(0.35)), (i * beat, brush(0.1, 0.15)), ((i + 0.66) * beat, brush(0.06, 0.1 if i % 2 else 0))):
            at = int(start * RATE)
            m = min(len(sound), n - at)
            x[at:at + m] += sound[:m]
    return band(echo_loop(x, 0.9, 0.3, 900), None, 420, 2)


if __name__ == "__main__":
    made = {name: f for name, f in list(globals().items()) if callable(f) and name.startswith(("jazz_front_", "loop_jazz_front_"))}
    for name, f in made.items():
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, f())
            print(name)
