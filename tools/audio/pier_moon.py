#!/usr/bin/env python3
"""Makes the sounds of A Trip to the Moon, with its music box waltz. Name some to make only those again."""
import sys

from synth import *

BEAT = 0.56
# The waltz, in F: eight bars a line, notes of (beats, MIDI number) with 0 for a rest.
TUNE = [
    [(2, 72), (1, 77), (2, 81), (1, 79), (2, 77), (1, 74), (3, 72), (2, 70), (1, 74), (2, 79), (1, 77), (2, 76), (1, 74), (3, 72)],
    [(2, 72), (1, 77), (2, 81), (1, 84), (2, 82), (1, 81), (3, 79), (2, 82), (1, 85), (1, 84), (1, 82), (1, 80), (2, 81), (1, 79), (3, 77)],
    [(1, 81), (1, 81), (1, 81), (1, 81), (1, 79), (1, 77), (2, 79), (1, 76), (3, 72), (1, 82), (1, 82), (1, 82), (1, 82), (1, 81), (1, 79), (2, 81), (1, 77), (3, 74)],
    [(2, 72), (1, 77), (2, 81), (1, 84), (2, 85), (1, 82), (2, 80), (1, 77), (2, 84), (1, 81), (2, 79), (1, 76), (3, 77), (2, 0), (1, 72)],
]
F, FA, DM, BB, GM, C, BBM, A = (53, 69, 72), (57, 65, 72), (50, 65, 69), (46, 65, 70), (43, 62, 70), (48, 64, 70), (46, 61, 65), (45, 64, 69)
CHORDS = [[F, FA, DM, F, BB, GM, C, F], [F, FA, BB, GM, BBM, BBM, C, F], [F, DM, C, A, GM, GM, F, DM], [F, FA, BBM, BBM, F, C, F, C]]


def _tooth(note, loud):
    """One steel tooth of the comb. The one for high A is bent."""
    f, t = hertz(note), times(2.6)
    off = 0.985 if note == 81 else 1 + dice.uniform(-0.0012, 0.0012)
    x = np.sin(2 * np.pi * f * off * t) * np.exp(-t * (1.6 + f / 900))
    x += 0.35 * np.sin(2 * np.pi * f * off * 2.003 * t) * np.exp(-t * 4) + 0.16 * np.sin(2 * np.pi * f * off * 5.42 * t) * np.exp(-t * 13)
    tick = decay(band(noise(0.02), 2500, 9000), 0.008) * 0.25
    x[: len(tick)] += tick
    return shape(x * loud * (0.55 if note == 81 else 1), 0.001, 0.2)


def loop_pier_moon_box():
    beats = 96
    long = int(beats * BEAT * RATE)
    out = np.zeros(long * 2)
    slack = lambda b: b + 0.05 * np.sin(2 * np.pi * b / 32) # The spring runs down and is caught again.

    def pin(b, note, loud):
        i, x = int(max(slack(b) + dice.uniform(-0.008, 0.012), 0) * BEAT * RATE), _tooth(note, loud)
        out[i:i + len(x)] += x[: len(out) - i]

    b = 0
    for line in TUNE:
        for length, note in line:
            if note:
                pin(b, note, 0.9)
                if length >= 2 and note > 78:
                    pin(b + 0.5 * length, note + 12, 0.10)
            b += length
    for i, (low, mid, high) in enumerate(c for line in CHORDS for c in line):
        pin(i * 3, low + 12, 0.42)
        for k in (1, 2):
            pin(i * 3 + k, mid, 0.2)
            pin(i * 3 + k, high, 0.18)
    out = out[:long] + out[long:]
    works = np.maximum(np.sin(2 * np.pi * 11 * np.arange(long) / RATE), 0) ** 30 * band(noise(long / RATE + 0.01)[:long], 2500, 7000) * 0.02
    return echo_loop(band(out, 180, 7500) + works, 1.0, 0.22)


def loop_pier_moon_water():
    """A wooden channel with slow water in it."""
    t = times(9)
    low = band(noise(9), 90, 420) * (0.6 + 0.3 * np.sin(2 * np.pi * t / 4) + 0.2 * np.sin(2 * np.pi * t / 1.6))
    drops = silence(9)
    for _ in range(70):
        f = dice.uniform(420, 1500)
        n = dice.uniform(0.03, 0.09)
        blip = decay(sine(slide(f, f * dice.uniform(1.15, 1.7), n), n), n, 0.004)
        i = int(dice.uniform(0, 8.8) * RATE)
        drops[i:i + len(blip)] += blip[: len(drops) - i] * dice.uniform(0.05, 0.3)
    return seamless(low + room(drops, 0.5, 0.4, tail=False) + band(noise(9), 800, 2600) * 0.05)


def loop_pier_moon_wheel():
    """The mill wheel: paddles going in and coming out, and a dry axle."""
    t = times(9)
    wash = band(noise(9), 200, 1800) * (0.25 + np.maximum(np.sin(2 * np.pi * t), 0) ** 2)
    axle = np.maximum(np.sin(2 * np.pi * 24 * t), 0) ** 14 * np.maximum(np.sin(2 * np.pi * t / 4), 0) ** 6 * band(noise(9), 420, 760)
    return seamless(wash * 0.6 + axle * 1.3 + band(noise(9), 60, 160) * 0.5)


def loop_pier_moon_gears():
    """Clockwork that has been oiled too many times."""
    t = times(6)
    out = band(noise(6), 100, 380) * 0.12
    for i in range(24):
        for k, (f, loud) in enumerate(((1500, 0.5), (2100, 0.25))):
            tick = decay(ring(f * dice.uniform(0.96, 1.04), METAL, 0.05), 0.03) + decay(band(noise(0.05), 1500, 6000), 0.012)
            i0 = int((i * 0.25 + k * 0.09) * RATE)
            out[i0:i0 + len(tick)] += tick[: len(out) - i0] * loud
    return seamless(out + 0.15 * np.maximum(np.sin(2 * np.pi * 7 * t), 0) ** 10 * band(noise(6), 700, 1500))


def _bump(pitch):
    knock = ring(pitch, WOOD, 0.3) + decay(sine(slide(pitch * 0.55, pitch * 0.4, 0.3), 0.3), 0.14)
    slosh = shape(band(noise(0.9), 250, 1500), 0.12, 0.6) * 0.18
    return room(mix(1.2, (0, knock, 1), (0.09, ring(pitch * 1.3, WOOD, 0.2), 0.3), (0.05, slosh, 1)), 0.5, 0.25)


def pier_moon_bump_0():
    return _bump(150)


def pier_moon_bump_1():
    return _bump(118)


def pier_moon_lamp():
    """A big knife switch somewhere behind the cloth, and the lamps it feeds."""
    buzz = np.tanh(sine(120, 0.7) * 4) * 0.12 + band(noise(0.7), 2000, 6000) * 0.05
    return room(mix(1.0, (0, ring(420, METAL, 0.15), 0.6), (0.01, decay(band(noise(0.06), 300, 3000), 0.03), 1), (0.05, shape(buzz, 0.02, 0.5), 0.8)), 0.6, 0.25)


def pier_moon_lever():
    return room(mix(0.9, (0, decay(band(noise(0.3), 400, 1600), 0.25, 0.08), 0.4), (0.3, ring(260, METAL, 0.4), 0.9), (0.31, ring(140, WOOD, 0.2), 0.9)), 0.5, 0.2)


def pier_moon_oil():
    """A long-nosed can, squeezed twice."""
    pop = lambda: mix(0.2, (0, ring(700, METAL, 0.06), 0.5), (0.02, shape(band(noise(0.13), 1500, 5000), 0.01, 0.1), 0.35))
    return mix(0.9, (0, pop(), 1), (0.42, pop(), 0.9))


for name, made in list(globals().items()):
    if name.startswith(("pier_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
