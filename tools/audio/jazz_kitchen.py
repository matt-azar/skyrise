#!/usr/bin/env python3
"""Makes the sounds of Mrs. Tibbs's kitchen at the Lull.  tools/audio/jazz_kitchen.py [NAME...]"""
import sys

from synth import *

IRON_RING = [(1, 1, 0.22), (1.62, 0.7, 0.16), (2.41, 0.5, 0.1), (3.9, 0.35, 0.05)]


def pops(seconds, count, low, high, length=0.02):
    """Drops of water going off in hot fat."""
    out = silence(seconds)
    for _ in range(count):
        at = int(dice.uniform(0, seconds - length * 2) * RATE)
        burst = decay(band(noise(length), low, high), length * 0.6, 0.0005) * dice.uniform(0.15, 1) ** 2
        out[at:at + len(burst)] += burst
    return out


def loop_jazz_kitchen_gas():
    return seamless(band(noise(4), 250, 2400) * (0.7 + 1.0 * np.abs(band(noise(4), high=14))) + band(noise(4), 50, 170) * 0.8, 0.5)


def jazz_kitchen_ignite():
    scrape = shape(band(noise(0.2), 2500, 8000) * np.linspace(0.3, 1, int(0.2 * RATE)), 0.02, 0.04)
    puff = shape(band(noise(0.5), 70, 800) * np.linspace(1, 0, int(0.5 * RATE)) ** 1.6, 0.02, 0.1)
    return mix(0.9, (0, scrape, 0.5), (0.2, puff, 1.8), (0.2, decay(sine(slide(110, 60, 0.3), 0.3), 0.15), 0.6))


def loop_jazz_kitchen_fry_wet():
    """Raw chicken: a roar with fat bubbles in it."""
    roar = band(noise(5), 700, 7500) * (0.75 + 0.8 * np.abs(band(noise(5), high=18)) * 3)
    bubbles = sine(420 + band(noise(5), high=30) * 5000, 5) * np.abs(band(noise(5), high=26)) * 3
    return seamless(roar * 0.6 + bubbles * 0.35 + pops(5, 420, 1500, 9000) * 1.3, 0.6)


def loop_jazz_kitchen_fry_dry():
    """Nearly done: a thin high crackle, with quiet between."""
    return seamless(pops(5, 130, 3500, 13000, 0.012) * 1.4 + band(noise(5), 4000, 11000) * 0.05, 0.5)


def loop_jazz_kitchen_steam():
    return seamless(band(noise(4), 1800, 8000) * (0.6 + 0.6 * np.abs(band(noise(4), high=7)) * 5) + pops(4, 60, 1000, 5000) * 0.4, 0.5)


def jazz_kitchen_iron():
    return mix(0.6, (0, ring(520, IRON_RING, 0.4), 0.7), (0, decay(band(noise(0.08), 200, 3000), 0.04), 0.9), (0.06, ring(610, IRON_RING, 0.3), 0.3))


def jazz_kitchen_turn():
    grate = band(noise(0.55), 300, 2600) * (0.4 + np.abs(band(noise(0.55), high=35)) * 6)
    return mix(1.0, (0, shape(grate, 0.05, 0.1), 0.6), (0.52, ring(470, IRON_RING, 0.35), 0.9), (0.52, decay(band(noise(0.08), 150, 2500), 0.04), 0.9))


def loop_jazz_kitchen_beater():
    """A hand egg beater: teeth, wire and batter."""
    seconds, teeth = 2.4, silence(2.4)
    for i in range(int(seconds * 42)):
        click = decay(band(noise(0.012), 1800, 7000), 0.005) * (1 if i % 7 else 1.7)
        at = int(i / 42 * RATE)
        teeth[at:at + len(click)] += click[: len(teeth) - at]
    slap = band(noise(seconds), 150, 900) * (0.5 + 0.5 * np.sin(2 * np.pi * 7 * times(seconds)))
    return seamless(teeth * 0.7 + slap * 0.7 + sine(296, seconds) * 0.05, 0.2)


def jazz_kitchen_sift():
    return mix(1.3, *[(i * 0.3, shape(band(noise(0.26), 1800, 8000) * np.sin(np.linspace(0, np.pi, int(0.26 * RATE))), 0.03, 0.05), 0.7) for i in range(4)],
               *[(i * 0.3 + 0.24, ring(1900, METAL, 0.08), 0.12) for i in range(4)])


def jazz_kitchen_egg():
    shell = pops(0.12, 14, 2500, 10000, 0.01)
    return mix(0.8, (0, ring(1500, WOOD, 0.08), 0.5), (0.02, shell, 1), (0.2, shell[::-1], 0.4), (0.42, decay(sine(slide(300, 120, 0.12), 0.12), 0.07), 0.7), (0.42, decay(band(noise(0.1), 200, 1500), 0.05), 0.5))


def jazz_kitchen_plate():
    return mix(0.5, (0, ring(1750, GLASS, 0.4), 0.6), (0.014, ring(2280, GLASS, 0.2), 0.3), (0, decay(band(noise(0.05), 300, 3000), 0.02), 0.6))


def jazz_kitchen_fork():
    return mix(0.6, (0, ring(3150, [(1, 1, 0.45), (2.7, 0.4, 0.2)], 0.5), 0.4), (0.03, ring(1900, GLASS, 0.2), 0.3), (0.12, shape(band(noise(0.14), 2500, 7000), 0.02, 0.05), 0.1))


def jazz_kitchen_crunch():
    return mix(0.75, (0, pops(0.2, 34, 900, 6500, 0.018), 1.2), (0.01, decay(band(noise(0.16), 400, 3000), 0.09), 0.6), (0.3, pops(0.18, 12, 700, 4000, 0.015), 0.5), (0.5, pops(0.18, 8, 600, 3000, 0.015), 0.35))


def jazz_kitchen_chop():
    return mix(0.3, (0, ring(210, WOOD, 0.15), 1), (0, decay(band(noise(0.05), 500, 4500), 0.02), 0.8), (0, ring(2700, METAL, 0.12), 0.08))


def jazz_kitchen_bell():
    return ring(2093, [(1, 1, 2.2), (2.01, 0.25, 1.2), (2.98, 0.5, 0.9), (5.3, 0.25, 0.4)], 2.4, 0.001) + mix(2.4, (0, ring(700, WOOD, 0.06), 0.5))


def jazz_kitchen_shutter():
    slats = [(i * 0.045, ring(330 + 14 * i, WOOD, 0.07), dice.uniform(0.4, 0.8)) for i in range(15)]
    return mix(1.1, (0, shape(band(noise(0.7), 150, 1300), 0.05, 0.1), 0.4), *slats, (0.7, ring(150, WOOD, 0.2), 1.1))


def loop_jazz_kitchen_percolator():
    """The blip in the glass knob, never quite even."""
    out, at = silence(6), 0.15
    while at < 5.6:
        n = dice.uniform(0.07, 0.12)
        out += mix(6, (at, shape(sine(slide(230, 620 * dice.uniform(0.85, 1.15), n), n), 0.01, 0.02), dice.uniform(0.5, 1)))
        at += dice.choice([0.16, 0.22, 0.4, 0.55])
    return seamless(out * 0.7 + band(noise(6), 200, 700) * 0.12, 0.3)


def loop_jazz_kitchen_grits():
    out = band(noise(5), 80, 300) * 0.08
    for _ in range(17):
        n = dice.uniform(0.05, 0.11)
        out += mix(5, (dice.uniform(0, 4.8), decay(sine(slide(130, 260 * dice.uniform(0.8, 1.3), n), n), n), dice.uniform(0.3, 1)))
    return seamless(out, 0.3)


def jazz_kitchen_mill():
    grind = band(noise(1.1), 350, 3800) * (0.4 + np.abs(band(noise(1.1), high=28)) * 7)
    return mix(1.3, (0, shape(grind, 0.08, 0.2), 0.7), *[(dice.uniform(0, 1), decay(band(noise(0.03), 900, 5000), 0.012), dice.uniform(0.4, 1)) for _ in range(22)])


def jazz_kitchen_grinder():
    creak = sine(slide(310, 360, 1.0) + band(noise(1.0), high=40) * 500, 1.0) * (0.3 + np.abs(band(noise(1.0), high=22)) * 4)
    return mix(1.2, (0, shape(creak, 0.1, 0.2), 0.25), (0, shape(band(noise(1.0), 120, 900), 0.1, 0.2), 0.6), (0.98, ring(620, IRON_RING, 0.2), 0.25))


def jazz_kitchen_scrub():
    return mix(1.0, *[(i * 0.22, shape(band(noise(0.2), 900, 5200) * np.sin(np.linspace(0, np.pi, int(0.2 * RATE))), 0.03, 0.05), 0.8 - 0.1 * (i % 2)) for i in range(4)],
               (0.1, sine(slide(350, 700, 0.7) + band(noise(0.7), high=15) * 1600, 0.7) * np.abs(band(noise(0.7), high=15)) * 3, 0.3))


def jazz_kitchen_latch():
    return mix(0.5, (0, ring(430, METAL, 0.2), 0.7), (0.05, decay(sine(slide(120, 65, 0.22), 0.22), 0.13), 1.1), (0.04, decay(band(noise(0.15), 200, 1400), 0.07), 0.6))


def jazz_kitchen_swing():
    creak = sine(slide(205, 250, 0.5) + band(noise(0.5), high=35) * 280, 0.5) * (0.3 + np.abs(band(noise(0.5), high=25)) * 5)
    air = shape(band(noise(0.8), 60, 420), 0.15, 0.4)
    return mix(1.2, (0, air, 0.9), (0.03, shape(creak, 0.08, 0.15), 0.2), (0.75, decay(band(noise(0.15), 60, 500), 0.08), 0.5))


def jazz_kitchen_pat():
    return mix(0.6, *[(at, mix(0.18, (0, decay(sine(slide(170, 90, 0.12), 0.12), 0.06), 0.9), (0, decay(band(noise(0.12), 200, 2200), 0.05), 0.6)), loud) for at, loud in ((0, 1), (0.19, 0.8), (0.35, 0.6))])


def jazz_kitchen_ice():
    return mix(0.8, (0, ring(1500, GLASS, 0.2), 0.4), (0, pops(0.2, 26, 1800, 9000, 0.015), 1.3), (0.3, ring(2600, GLASS, 0.15), 0.25), (0.42, ring(2100, GLASS, 0.15), 0.18))


def jazz_kitchen_rope():
    out = silence(2.4)
    for i in range(9):
        out += mix(2.4, (i * 0.24, shape(sine(slide(260, 300, 0.12) + band(noise(0.12), high=30) * 400, 0.12), 0.03, 0.04), 0.12), (i * 0.24, shape(band(noise(0.2), 90, 600), 0.05, 0.08), 0.6))
    return mix(2.8, (0, out, 1), (2.2, ring(130, WOOD, 0.25), 1.1))


def jazz_kitchen_chalk():
    return mix(0.9, *[(i * 0.17, shape(band(noise(0.12), 1700, 6500) * (0.5 + np.abs(band(noise(0.12), high=60)) * 4), 0.01, 0.03), 0.6) for i in range(5)], (0, ring(900, WOOD, 0.05), 0.4))



if __name__ == "__main__":
    for name, function in list(globals().items()):
        if name.startswith(("jazz_kitchen_", "loop_jazz_")) and (len(sys.argv) < 2 or name in sys.argv[1:]):
            save(name, function(), 0.7, 1)
