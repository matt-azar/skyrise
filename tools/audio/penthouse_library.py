#!/usr/bin/env python3
"""Makes the sounds of the penthouse's library and study. Run it to make them all again,
or with names to make only those."""
import sys

from synth import *


def penthouse_library_tilt():
    scrape = shape(band(noise(0.22), 500, 3200) * np.linspace(0.3, 1, int(0.22 * RATE)), 0.03, 0.08)
    return mix(0.5, (0, scrape, 0.35), (0.2, ring(240, WOOD, 0.2), 0.7), (0.21, decay(band(noise(0.1), 200, 1500), 0.05), 0.4))


def penthouse_library_swing():
    t = times(2.6)
    rumble = band(noise(2.6), 40, 260) * np.sin(np.pi * t / 2.6) ** 0.7
    groan = band(np.sign(sine(slide(62, 88, 1.1), 1.1)), 250, 1400) * np.linspace(0, 1, int(1.1 * RATE)) * np.linspace(1, 0, int(1.1 * RATE)) ** 0.5
    return room(mix(3.0, (0, ring(150, WOOD, 0.3), 1.0), (0.02, ring(900, METAL, 0.3), 0.25), (0.15, rumble, 1.4), (0.5, groan, 0.10),
                    (2.6, decay(sine(slide(90, 50, 0.3), 0.3), 0.2), 0.8)), 0.8, 0.2)


def penthouse_library_roll():
    t = times(1.1)
    x = band(noise(1.1), 120, 1400) * np.sin(np.pi * t / 1.1) ** 0.6
    ticks = [(0.08 + i * 0.09, ring(1700 + 90 * (i % 3), METAL, 0.08), 0.14) for i in range(11)]
    return mix(1.2, (0, x, 0.8), *ticks)


def penthouse_library_drawer():
    x = shape(band(noise(0.32), 250, 2400) * (0.5 + 0.5 * np.linspace(1, 0, int(0.32 * RATE))), 0.05, 0.06)
    return mix(0.55, (0, x, 0.6), (0.3, ring(190, WOOD, 0.2), 0.9), (0.3, ring(2300, METAL, 0.1), 0.12))


def penthouse_library_globe():
    t = times(2.4)
    x = band(noise(2.4), 300, 1500) * np.exp(-t * 1.5) * (0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(9 * np.exp(-t * 0.9)) / RATE))
    return shape(x, 0.05, 0.3)


def penthouse_library_umbrella():
    return mix(0.6, (0, shape(band(noise(0.16), 300, 3000) * np.linspace(0.2, 1, int(0.16 * RATE)), 0.02, 0.03), 0.6),
               (0.15, decay(band(noise(0.3), 80, 900), 0.16), 1.2), (0.16, ring(1400, METAL, 0.2), 0.3))


def penthouse_study_key():
    return mix(0.16, (0, decay(band(noise(0.05), 900, 6500), 0.018), 0.7), (0.012, ring(520, WOOD, 0.1), 0.8), (0.014, ring(2600, METAL, 0.12), 0.22),
               (0.07, decay(band(noise(0.04), 600, 3000), 0.012), 0.25))


def penthouse_study_bell():
    return ring(2950, [(1, 1, 0.8), (2.76, 0.35, 0.3), (5.4, 0.15, 0.12)], 1.0)


def penthouse_study_return():
    ratchet = [(i * 0.018, decay(band(noise(0.02), 1200, 6000), 0.008), 0.45) for i in range(26)]
    whirr = shape(band(noise(0.47), 200, 1400), 0.05, 0.04)
    return mix(0.75, *ratchet, (0, whirr, 0.35), (0.48, ring(330, WOOD, 0.2), 1.0), (0.48, ring(1500, METAL, 0.25), 0.4))


def penthouse_study_paper():
    clicks = [(i * 0.03, decay(band(noise(0.02), 1500, 6000), 0.008), 0.5) for i in range(16)]
    return mix(0.75, *clicks, (0, shape(band(noise(0.6), 2500, 9000), 0.1, 0.25), 0.3))


def penthouse_study_dial():
    """One hole of the dial running back, played once for each count."""
    return mix(0.09, (0, decay(band(noise(0.03), 900, 4500), 0.012), 0.8), (0.004, ring(1250, METAL, 0.07), 0.35))


def loop_penthouse_study_tone():
    t = times(2.0)
    return np.sin(2 * np.pi * 350 * t) * 0.5 + np.sin(2 * np.pi * 440 * t) * 0.5 + band(noise(2.0), 400, 2500) * 0.02


def penthouse_study_ringing():
    t = times(1.6)
    x = (np.sin(2 * np.pi * 420 * t) * (0.6 + 0.4 * np.sin(2 * np.pi * 40 * t))) * 0.6
    return band(shape(x, 0.02, 0.05) + band(noise(1.6), 400, 2500) * 0.02, 300, 3000)


def penthouse_study_receiver():
    return mix(0.3, (0, decay(band(noise(0.06), 300, 3000), 0.025), 0.8), (0.03, ring(700, METAL, 0.2), 0.3), (0.05, ring(260, WOOD, 0.15), 0.8))


def penthouse_study_pip():
    return shape(sine(1000, 0.6), 0.01, 0.02)


def loop_penthouse_study_hiss():
    x = band(noise(4.0), 700, 6000) * 0.25
    x += band((dice.random(len(x)) > 0.9998) * 1.0, 700, 5000) * 5
    return seamless(x + band(noise(4.0), 60, 140) * 0.35, 0.5)


def penthouse_study_ticker():
    x = [(i * 0.062 + 0.012 * dice.random(), decay(band(noise(0.03), 1100, 6500), 0.012), 0.5 + 0.5 * dice.random()) for i in range(38)]
    x += [(i * 0.062, ring(1900, METAL, 0.05), 0.12) for i in range(38)]
    return mix(2.6, *x, (0, shape(band(noise(2.4), 150, 700), 0.1, 0.2), 0.3))


def penthouse_study_tap():
    return mix(0.25, (0, ring(1850, GLASS, 0.2), 0.5), (0, decay(band(noise(0.03), 500, 3000), 0.012), 0.8), (0.03, ring(3100, METAL, 0.1), 0.12))


def penthouse_study_tumbler():
    return mix(0.12, (0, decay(band(noise(0.03), 700, 3500), 0.01), 0.7), (0.003, ring(880, METAL, 0.08), 0.35))


def penthouse_study_vault():
    t = times(0.9)
    return room(mix(1.6, (0, ring(210, METAL, 0.5), 0.8), (0.0, decay(band(noise(0.1), 100, 1500), 0.06), 1.0),
                    (0.3, band(noise(0.9), 80, 500) * np.sin(np.pi * t / 0.9), 0.6), (1.2, ring(140, METAL, 0.4), 0.5)), 0.6, 0.2)


def penthouse_study_city():
    """The dome lighting up again: a far-off party, all in bells."""
    notes = [(0, 72), (0.35, 76), (0.6, 79), (0.95, 83), (1.3, 86), (1.55, 79), (1.9, 88), (2.4, 84), (2.9, 91), (3.5, 95)]
    chimes = [(at, ring(hertz(note), [(1, 1, 1.1), (2.76, 0.18, 0.3)], 1.6), 0.4) for at, note in notes]
    murmur = band(noise(5.2), 250, 900) * (0.6 + 2.5 * np.abs(band(noise(5.2), high=5)))
    return room(mix(5.4, *chimes, (0, shape(murmur, 1.5, 2.0), 0.35)), 1.2, 0.4, 5000)


LOUDNESS = {"penthouse_study_key": 0.6, "loop_penthouse_study_tone": 0.25, "penthouse_study_ringing": 0.35, "loop_penthouse_study_hiss": 0.25,
            "penthouse_library_globe": 0.4, "penthouse_study_pip": 0.3}

if __name__ == "__main__":
    for name, make in list(globals().items()):
        if "penthouse_" in name and callable(make) and (len(sys.argv) < 2 or name in sys.argv[1:]):
            save(name, make(), LOUDNESS.get(name, 0.7))
            print("made", name)
