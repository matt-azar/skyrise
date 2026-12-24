#!/usr/bin/env python3
"""Makes the sounds of the penthouse's kitchen and dining room."""
from synth import *

SMALL_BELL = [(1, 1, 1.3), (2.4, 0.5, 0.8), (3.9, 0.3, 0.45), (5.8, 0.18, 0.25)]


def loop_penthouse_kitchen_gas():
    return seamless(band(noise(4), 300, 3200) * (0.8 + 1.2 * np.abs(band(noise(4), high=12))) + band(noise(4), 60, 200) * 0.7, 0.5)


def loop_penthouse_kitchen_whistle():
    t = times(4)
    air = band(noise(4), 1800, 5200) * 0.35
    pitch = 1980 + 14 * np.sin(2 * np.pi * 0.5 * t) + band(noise(4), high=9) * 160
    wobble = 0.85 + 0.15 * np.sin(2 * np.pi * 11 * t)
    return seamless((sine(pitch, 4) * 0.6 + sine(pitch * 1.262, 4) * 0.35 + sine(pitch * 2.01, 4) * 0.08) * wobble + air, 0.5)


def penthouse_kitchen_ignite():
    clicks = [(i * 0.11, decay(band(noise(0.03), 2500, 9000), 0.012), 0.6) for i in range(3)]
    return mix(0.9, *clicks, (0.34, shape(band(noise(0.45), 90, 900) * np.linspace(1, 0, int(0.45 * RATE)) ** 1.5, 0.03, 0.1), 1.6))


def penthouse_kitchen_pot():
    return mix(0.5, (0, ring(410, METAL, 0.4), 0.7), (0, decay(band(noise(0.08), 200, 2500), 0.04), 0.8), (0.07, ring(430, METAL, 0.25), 0.25))


def penthouse_kitchen_china():
    return mix(0.4, (0, ring(2350, GLASS, 0.3), 0.6), (0.012, ring(3100, GLASS, 0.2), 0.3), (0, decay(band(noise(0.04), 600, 4000), 0.015), 0.5))


def penthouse_kitchen_drawer():
    slide_ = shape(band(noise(0.42), 180, 1500) * (0.6 + 0.4 * band(noise(0.42), high=30) * 8), 0.05, 0.1)
    return mix(0.65, (0, slide_, 0.5), (0.4, ring(170, WOOD, 0.2), 0.8), (0.41, decay(band(noise(0.06), 300, 2600), 0.03), 0.4))


def penthouse_kitchen_latch():
    return mix(0.45, (0, ring(700, METAL, 0.15), 0.6), (0.06, decay(sine(slide(130, 70, 0.2), 0.2), 0.12), 1), (0.05, decay(band(noise(0.15), 200, 1500), 0.07), 0.6))


def penthouse_kitchen_match():
    scrape = shape(band(noise(0.3), 2500, 9000) * np.linspace(0.3, 1, int(0.3 * RATE)), 0.02, 0.04)
    flare = shape(band(noise(0.8), 400, 5000) * np.linspace(1, 0, int(0.8 * RATE)) ** 2.5, 0.02, 0.2)
    return mix(1.2, (0, scrape, 0.6), (0.27, flare, 1.4))


def penthouse_kitchen_blow():
    return shape(band(noise(0.5), 250, 1900) * np.sin(np.linspace(0, np.pi, int(0.5 * RATE))) ** 1.5, 0.05, 0.1)


def penthouse_kitchen_pour():
    n = int(1.7 * RATE)
    gurgle = sine(slide(420, 900, 1.7) + band(noise(1.7), high=14) * 1500, 1.7) * (0.4 + np.abs(band(noise(1.7), high=16)) * 5)
    return shape(gurgle * 0.35 + band(noise(1.7), 900, 5000) * 0.25 * np.linspace(1, 0.6, n), 0.08, 0.25)


def penthouse_kitchen_cut():
    return mix(0.6, *[(i * 0.14, shape(band(noise(0.13), 700, 4500) * np.sin(np.linspace(0, np.pi, int(0.13 * RATE))), 0.01, 0.02), 0.8) for i in range(3)], (0.44, ring(260, WOOD, 0.1), 0.7))


def penthouse_kitchen_butter():
    return mix(0.6, *[(i * 0.2, shape(band(noise(0.17), 1500, 7000), 0.03, 0.08), 0.8) for i in range(3)])


def penthouse_kitchen_pop():
    return mix(0.7, (0, decay(band(noise(0.08), 300, 3000), 0.04), 1), (0.005, ring(560, METAL, 0.4), 0.7), (0.05, ring(1480, SMALL_BELL, 0.6), 0.35), (0.16, ring(330, METAL, 0.2), 0.3))


def loop_penthouse_kitchen_tick():
    tick = decay(band(noise(0.03), 1800, 6000), 0.01)
    return mix(1.0, *[(0.02 + i * 0.25, tick, 1 if i % 2 else 0.7) for i in range(4)]) + band(noise(1.0), 90, 140) * 0.02


def penthouse_kitchen_espresso():
    hiss = shape(band(noise(3.4), 1200, 7000) * (0.7 + 0.3 * np.abs(band(noise(3.4), high=8)) * 4), 0.5, 0.8)
    drip = sine(slide(300, 200, 2.6) + band(noise(2.6), high=20) * 900, 2.6) * np.abs(band(noise(2.6), high=22)) * 4
    return mix(4.2, (0, ring(300, METAL, 0.3), 0.7), (0.15, hiss, 0.6), (0.9, shape(drip, 0.2, 0.4), 0.5), (3.7, ring(260, METAL, 0.4), 0.6))


def penthouse_kitchen_steam():
    return shape(band(noise(1.5), 2200, 10000) * (0.8 + 0.4 * band(noise(1.5), high=25) * 5), 0.06, 0.5)


def loop_penthouse_kitchen_mixer():
    t = times(3)
    gears = sum(np.sin(2 * np.pi * f * t + k) * w for k, (f, w) in enumerate(((100, 1), (200, 0.6), (301, 0.4), (600, 0.35), (902, 0.2))))
    return seamless(gears * (0.8 + 0.2 * np.sin(2 * np.pi * 8 * t)) * 0.4 + band(noise(3), 500, 3500) * 0.2, 0.3)


def loop_penthouse_kitchen_shaft():
    t = times(4)
    rope = band(noise(4), 60, 260) * 2.2 + np.sin(2 * np.pi * 49 * t) * 0.3
    creak = sum(mix(4, (s, shape(sine(slide(p, p * 1.15, 0.3) + band(noise(0.3), high=30) * 300, 0.3), 0.08, 0.1), 0.16)) for s, p in ((0.9, 340), (2.4, 290), (3.1, 410)))
    return seamless(rope + creak, 0.4)


def penthouse_kitchen_tube():
    """A breath, and the small whistle at the far end."""
    whistle = sine(1250 + band(noise(0.8), high=12) * 200, 0.8)
    return mix(1.5, (0, shape(band(noise(0.6), 300, 2200), 0.15, 0.2), 0.7), (0.55, shape(band(whistle, high=1800), 0.05, 0.2), 0.3))


def penthouse_kitchen_buzzer():
    buzz = np.sign(sine(118, 0.5)) * 0.5 + band(noise(0.5), 800, 3000) * 0.3
    return mix(1.0, (0, shape(band(buzz, 200, 3500), 0.01, 0.03), 0.8), (0.52, ring(900, METAL, 0.2), 0.7), (0.53, ring(300, WOOD, 0.1), 0.6))


def penthouse_kitchen_gong():
    """The low notes come at once and the shimmer blooms after."""
    seconds = 9.0
    t = times(seconds)
    out = decay(band(noise(seconds), 60, 700), 0.12) * 0.8
    for i in range(46):
        pitch = 62 * (1 + i * 0.46) ** 1.12 * dice.uniform(0.985, 1.015)
        bloom = 1 - np.exp(-t / (0.02 + 0.012 * i))
        fade = np.exp(-t / max(3.6 - i * 0.062, 0.5))
        out += np.sin(2 * np.pi * pitch * t * (1 + 0.004 * np.exp(-t * 3)) + dice.uniform(0, 6)) * bloom * fade / (1 + i * 0.13) * dice.uniform(0.5, 1)
    return shape(room(out, 1.6, 0.18, tail=False), 0.002, 1.5)


def penthouse_kitchen_bell():
    strikes = [(i * 0.1 + dice.uniform(0, 0.015), ring(2790, SMALL_BELL, 1.4, 0.001), 0.6 - 0.05 * i) for i in range(6)]
    return mix(2.2, *strikes)


def penthouse_kitchen_dome():
    return mix(1.6, (0, ring(1180, [(1, 1, 1.4), (2.76, 0.5, 0.9), (5.4, 0.25, 0.4)], 1.5), 0.6), (0, decay(band(noise(0.1), 2000, 8000), 0.04), 0.25))


def penthouse_kitchen_chair():
    grind = sine(slide(150, 128, 0.55) + band(noise(0.55), high=60) * 260, 0.55) * (0.4 + np.abs(band(noise(0.55), high=45)) * 6)
    return mix(0.8, (0, shape(grind + band(noise(0.55), 150, 1100) * 0.6, 0.04, 0.1), 0.8), (0.55, ring(140, WOOD, 0.15), 0.6))


def main():
    made = {name: function for name, function in globals().items() if name.startswith(("penthouse_", "loop_penthouse_"))}
    for name, function in made.items():
        save(name, function(), 0.7, 1)


if __name__ == "__main__":
    main()
