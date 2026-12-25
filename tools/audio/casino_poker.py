#!/usr/bin/env python3
"""Makes the card room's sounds. Name some to make only those again."""
import sys

from synth import *


def flick(pitch=2200, seconds=0.05):
    """One card's edge leaving a thumb."""
    return decay(band(noise(seconds), pitch * 0.6, pitch * 1.7), seconds * 0.8, 0.001)


def chip(pitch=2600):
    return decay(band(noise(0.09), 1500, 6000), 0.03) * 0.5 + ring(pitch, [(1, 1, 0.05), (1.7, 0.6, 0.03), (2.9, 0.3, 0.02)], 0.09)


def casino_poker_flicker():
    """A lamp that loses its nerve for a moment."""
    buzz = np.sign(sine(120, 0.7)) * 0.4 + band(noise(0.7), 900, 4000) * 0.3
    gate = np.repeat(dice.integers(0, 2, 14), int(0.05 * RATE))[: len(buzz)]
    return mix(0.9, (0, band(buzz * gate, 200, 5000), 0.5), *[(t, flick(3000, 0.02), 0.7) for t in (0, 0.1, 0.25, 0.5)])


def casino_poker_ember():
    """A slow pull on a cigar: soft crackle."""
    x = shape(band(noise(1.1), 700, 2600), 0.4, 0.5) * 0.25
    pops = [(float(dice.uniform(0.1, 0.95)), flick(float(dice.uniform(1500, 5000)), 0.012), float(dice.uniform(0.3, 0.9))) for _ in range(26)]
    return mix(1.2, (0, x, 1.0), *pops)


def casino_poker_dollar():
    """A silver dollar spinning on felt over wood, faster as it falls."""
    out, t, gap = [], 0.0, 0.085
    while t < 1.5:
        out.append((t, ring(3900 + float(dice.uniform(-60, 60)), METAL, 0.16), 0.5 * (1 - t / 2.2)))
        t += gap
        gap = max(gap * 0.95, 0.018)
    return mix(1.8, *out)


def casino_poker_hook():
    return mix(0.5, (0, ring(2100, METAL, 0.3), 0.7), (0.07, ring(2650, METAL, 0.25), 0.5), (0.02, band(noise(0.25), 300, 1200) * np.linspace(1, 0, int(0.25 * RATE)), 0.15))


def casino_poker_bridge():
    """The pack bows and falls together."""
    return mix(0.8, *[(0.02 + 0.52 * (i / 52) ** 0.8, flick(1500 + i * 16, 0.03), 0.4 + 0.4 * i / 52) for i in range(52)], (0.6, decay(band(noise(0.1), 200, 900), 0.06), 0.8))


def casino_poker_flick():
    return mix(0.3, (0, flick(2600, 0.04), 1.0), (0.02, shape(band(noise(0.22), 1200, 5000), 0.02, 0.18) * 0.35, 1.0))


def casino_poker_hat():
    """A card landing in felt."""
    return mix(0.35, (0, decay(band(noise(0.15), 120, 700), 0.1), 1.0), (0.01, flick(1500, 0.04), 0.4))


def casino_poker_collapse():
    return mix(1.0, *[(float(dice.uniform(0, 0.6)) ** 1.3, flick(float(dice.uniform(1000, 3200)), 0.05), float(dice.uniform(0.3, 0.9))) for _ in range(30)])


def casino_poker_machine():
    """The shuffler: a lever, rollers and a great many cards."""
    motor = shape(np.sign(sine(slide(70, 130, 1.8), 1.8)) * 0.15 + band(noise(1.8), 300, 1500) * 0.2, 0.15, 0.25)
    cards = [(0.3 + i * 0.03, flick(float(dice.uniform(1700, 2500)), 0.03), 0.5) for i in range(50)]
    return mix(2.4, (0, ring(500, METAL, 0.2), 0.6), (0.15, motor, 0.8), *cards, (2.05, ring(700, METAL, 0.2), 0.5))


def casino_poker_stack():
    """Sixty chips finding their places."""
    return mix(1.9, *[(0.12 + 1.5 * i / 60 + float(dice.uniform(0, 0.012)), chip(float(dice.uniform(2300, 3000)) + i * 6), float(dice.uniform(0.35, 0.7))) for i in range(60)])


def casino_poker_spill():
    return mix(1.0, *[(0.05 + 0.75 * float(dice.uniform(0, 1)) ** 1.5, chip(float(dice.uniform(1900, 3100))), float(dice.uniform(0.3, 0.8))) for _ in range(60)])


for name, made in list(globals().items()):
    if name.startswith("casino_") and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.7, quality=1)
            print("made", name)
