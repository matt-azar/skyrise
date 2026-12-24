#!/usr/bin/env python3
"""Makes the sounds of the sea floor on the Moby Dick floor. Everything but the day is heard through water,
so it is dark, slow to start and long to die.

  tools/audio/moby_deep.py [NAME...]
"""
import sys

from synth import *


def wet(x, top=1400, seconds=2.2, amount=0.6):
    """Through a good deal of water."""
    return room(band(x, 35, top), seconds, amount, top)


def swell(seconds, low, high, period, seed_wait=0.0):
    t = times(seconds)
    return band(noise(seconds), low, high) * (0.55 + 0.45 * np.sin(2 * np.pi * (t + seed_wait) / period))


def loop_moby_deep_sea():
    long = 25.0
    t = times(long)
    x = swell(long, 28, 90, 12.5) * 5 + swell(long, 90, 260, 8.33, 2) * 0.9 + swell(long, 300, 700, 6.25, 1) * 0.12
    x += 0.10 * np.sin(2 * np.pi * 41.2 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 12.5)) + 0.05 * np.sin(2 * np.pi * 61.7 * t + 2 * np.sin(2 * np.pi * t / 25))
    x /= np.max(np.abs(x))
    for at, pitch in ((5.0, 178), (11.5, 141), (19.0, 206)): # Something calls, much too far off to know
        call = shape(sine(slide(pitch, pitch * 0.72, 2.6, 0.7), 2.6), 0.9, 1.2)
        x = x + mix(long, (at, call, 0.045))
    return seamless(x, 3.0), 0.5


def loop_moby_deep_whale():
    long = 21.0
    t = times(long)
    beat = lambda f, p: np.sin(2 * np.pi * f * t) * (0.6 + 0.4 * np.sin(2 * np.pi * t / p))
    x = beat(31, 9) + 0.7 * beat(46.5, 6) + 0.35 * beat(62, 4.5) + 0.12 * beat(93, 9)
    for i in range(12): # A heart the size of a pony
        at = 0.4 + i * 1.7
        x += mix(long, (at, decay(sine(slide(58, 36, 0.5), 0.5), 0.4, 0.03), 1.5), (at + 0.36, decay(sine(slide(50, 32, 0.45), 0.45), 0.35, 0.03), 0.9))
    return seamless(x + swell(long, 30, 120, 7) * 1.2, 1.0), 0.75


def loop_moby_deep_brit():
    """"A strange, grassy, cutting sound"."""
    long = 6.0
    x = silence(long)
    for i in range(46):
        n = dice.uniform(0.1, 0.3)
        x += mix(long, (dice.uniform(0, long - n), shape(band(noise(n), dice.uniform(700, 1500), dice.uniform(2200, 4200)), n * 0.4, n * 0.5), dice.uniform(0.3, 1)))
    return seamless(x, 0.8), 0.4


def loop_moby_deep_day():
    """Above: a light air, small water, nobody."""
    long = 16.0
    x = swell(long, 300, 1500, 7) * 0.35 + swell(long, 1500, 5000, 5) * 0.1
    for i in range(38): # Lapping
        n = dice.uniform(0.12, 0.35)
        f = dice.uniform(320, 900)
        x += mix(long, (dice.uniform(0, long - n), shape(sine(slide(f, f * 1.7, n), n) * 0.5 + band(noise(n), 500, 2500) * 0.7, n * 0.3, n * 0.6), dice.uniform(0.03, 0.12)))
    return seamless(x, 1.5), 0.4


def moby_deep_bell():
    x = ring(196, [(0.5, 0.9, 5.5), (1, 1, 5.0), (1.19, 0.6, 4.0), (1.5, 0.4, 3.0), (2.0, 0.4, 2.2), (2.66, 0.2, 1.2), (3.6, 0.12, 0.5)], 6.5)
    x *= 1 + 0.12 * np.sin(2 * np.pi * 1.7 * times(6.5))
    x[: int(0.02 * RATE)] *= np.linspace(0, 1, int(0.02 * RATE))
    return wet(mix(6.5, (0, x, 1), (0, decay(band(noise(0.2), 100, 900), 0.1), 0.7)), 2200, 3.0, 0.5), 0.8


def moby_deep_chain():
    x = silence(2.4)
    for i in range(17):
        at = 0.05 + 1.5 * (i / 17) ** 1.2 + dice.uniform(0, 0.04)
        x += mix(2.4, (at, ring(dice.uniform(260, 520), METAL, 0.5, 0.05), dice.uniform(0.3, 1) * (1 - 0.4 * i / 17)))
    x += mix(2.4, (1.5, decay(sine(slide(90, 48, 0.7), 0.7), 0.5, 0.01), 2.2))
    return wet(x, 1900, 1.8, 0.5), 0.75


def moby_deep_windlass():
    """The pawls of the windlass, overhead, through planking and water."""
    x = silence(4.0)
    for i in range(7):
        at = 0.2 + i * 0.44 + dice.uniform(-0.02, 0.02)
        x += mix(4.0, (at, ring(130, WOOD, 0.4) + 0.5 * ring(310, METAL, 0.4), 1.0))
    x += mix(4.0, (0.2, shape(band(noise(3.2), 60, 240) * (0.5 + 0.5 * np.sin(2 * np.pi * 2.27 * times(3.2))), 0.3, 0.6), 0.8))
    return wet(x, 900, 2.5, 0.7), 0.75


def moby_deep_hull():
    pitch = slide(92, 61, 2.2, 0.6) * (1 + 0.05 * np.interp(times(2.2), np.linspace(0, 2.2, 30), dice.uniform(-1, 1, 30)))
    creak = np.sign(sine(pitch, 2.2)) * 0.4 + sine(pitch * 2.02, 2.2) * 0.3
    return wet(shape(band(creak, 60, 700), 0.3, 1.0), 800, 2.5, 0.7), 0.6


def moby_deep_rope():
    n = 0.9
    x = band(noise(n), 250, 1700) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 9 * times(n)))) * np.hanning(int(n * RATE))
    return wet(x, 1800, 0.8, 0.3), 0.45


def moby_deep_tug():
    x = mix(3.0, (0, decay(sine(slide(85, 34, 1.6, 0.5), 1.6), 1.6, 0.05), 2.0), (0.02, shape(band(noise(1.4), 120, 900), 0.05, 1.2), 0.8),
            (0.3, shape(sine(slide(60, 75, 2.0), 2.0) * (0.6 + 0.4 * np.sin(2 * np.pi * 11 * times(2.0))), 0.4, 1.2), 0.6))
    return wet(x, 900, 2.5, 0.6), 0.85


def moby_deep_rib():
    """A rib, rapped. Low, hollow and almost in tune. The prop shifts it for each."""
    x = ring(330, [(1, 1, 1.1), (2.76, 0.35, 0.4), (5.4, 0.12, 0.12)], 1.6)
    return wet(mix(1.6, (0, x, 1), (0, decay(band(noise(0.08), 300, 2500), 0.04), 0.6)), 2600, 1.8, 0.45), 0.65


def moby_deep_lid():
    pitch = slide(170, 240, 1.0) * (1 + 0.08 * np.interp(times(1.0), np.linspace(0, 1, 24), dice.uniform(-1, 1, 24)))
    x = mix(1.7, (0, shape(band(np.sign(sine(pitch, 1.0)), 200, 1600), 0.1, 0.4), 0.35), (1.05, decay(sine(slide(120, 70, 0.4), 0.4), 0.3), 1.0), (1.05, decay(band(noise(0.3), 100, 700), 0.2), 0.7))
    return wet(x, 1700, 1.2, 0.4), 0.6


def moby_deep_coins():
    x = silence(1.0)
    for i in range(14):
        x += mix(1.0, (dice.uniform(0, 0.5), ring(dice.uniform(1500, 4200), GLASS, 0.3, 0.05), dice.uniform(0.1, 0.5)))
    return wet(x, 4200, 0.8, 0.3), 0.4


def moby_deep_treadle():
    x = mix(2.4, (0, ring(105, WOOD, 0.4), 1.2), (0.05, shape(band(np.sign(sine(slide(95, 70, 0.7), 0.7)), 80, 600), 0.1, 0.3), 0.35), (0.62, ring(180, WOOD, 0.3), 1.0),
            (0.66, decay(band(noise(0.25), 300, 1600), 0.15), 0.5), (1.55, ring(140, WOOD, 0.3), 0.6))
    return wet(x, 1500, 1.4, 0.5), 0.65


def moby_deep_weave():
    """A row laid: thousands of very small things, and a chord out of them."""
    long = 5.5
    x = silence(long)
    chord = [48, 55, 60, 64, 67, 71, 74, 79]
    for i in range(150):
        at = dice.uniform(0, 4.6) ** 1.0
        note = hertz(chord[min(int(at / 4.6 * 8 + dice.uniform(-1, 1.4)), 7) if at > 0.6 else 0] + 12)
        x += mix(long, (at, decay(sine(note, 0.7), 0.6, 0.012), dice.uniform(0.02, 0.1)))
    for k, note in enumerate(chord[:5]):
        x += mix(long, (k * 0.5, shape(sine(hertz(note), 3.0) * (1 + 0.2 * np.sin(2 * np.pi * 3 * times(3.0))), 1.0, 1.8), 0.07))
    return wet(x, 3000, 2.5, 0.6), 0.6


def moby_deep_pens():
    x = silence(3.0)
    for i, note in enumerate((69, 76, 81, 83, 88)):
        x += mix(3.0, (i * 0.09, decay(sine(hertz(note), 2.2) + 0.15 * sine(hertz(note) * 2.01, 2.2), 1.8, 0.05), 0.5 - i * 0.07))
    return wet(x, 3500, 2.5, 0.6), 0.45


def moby_deep_shell():
    """Hold it to your ear: Manhattan, very small."""
    long = 5.5
    x = swell(long, 200, 900, 5.5) * 0.35
    for at, f, n, loud in ((0.7, 415, 0.16, 0.5), (0.95, 415, 0.42, 0.6), (2.5, 349, 0.5, 0.35), (3.7, 466, 0.12, 0.45), (3.9, 466, 0.12, 0.45), (4.1, 466, 0.3, 0.4)):
        horn = sum(sine(f * r * k, n) / k for r in (1, 1.26) for k in (1, 2, 3, 4, 5))
        x += mix(long, (at, shape(horn, 0.02, 0.06), loud * 0.22))
    x += mix(long, (1.4, shape(sine(slide(1350, 1500, 0.5), 0.5) + 0.3 * band(noise(0.5), 1000, 3000), 0.05, 0.15), 0.12)) # A doorman's whistle
    x = band(x, 350, 1500) # A shell's voice
    return shape(room(x, 0.5, 0.6, 2000), 0.5, 0.9), 0.5


def moby_deep_crab():
    x = silence(1.9)
    for at in (0.05, 0.12, 0.2, 0.62, 0.74, 0.9, 1.02, 1.18, 1.3):
        x += mix(1.9, (at + dice.uniform(0, 0.02), ring(dice.uniform(900, 1700), WOOD, 0.1), dice.uniform(0.4, 1)))
    return wet(x, 3600, 0.6, 0.3), 0.45


def moby_deep_wick():
    return wet(mix(0.8, (0, ring(1400, METAL, 0.15), 0.4), (0.12, shape(band(noise(0.4), 300, 1500), 0.02, 0.35), 0.5), (0.2, shape(sine(slide(300, 700, 0.12), 0.12), 0.02, 0.05), 0.3)), 2600, 0.6, 0.3), 0.4


def moby_deep_gas():
    return wet(mix(1.4, (0, shape(band(noise(0.5), 1200, 3500), 0.1, 0.1), 0.35), (0.5, decay(sine(slide(160, 60, 0.4), 0.4), 0.3, 0.01), 1.4), (0.5, shape(band(noise(0.8), 200, 900), 0.02, 0.7), 0.6)), 2400, 1.0, 0.3), 0.5


def moby_deep_breath():
    """He lets a little go, a long way down inside."""
    long = 5.0
    t = times(long)
    x = shape(band(noise(long), 40, 170), 1.2, 2.6) * 1.6 + shape(sine(slide(44, 33, long), long), 1.0, 2.5) * 1.1
    for i in range(16):
        f = dice.uniform(120, 420)
        x += mix(long, (dice.uniform(0.8, 3.6), shape(sine(slide(f, f * 1.9, 0.12), 0.12), 0.02, 0.07), 0.12))
    return wet(x, 700, 3.0, 0.5), 0.8


def moby_deep_clicks():
    """A sperm whale's coda: five, and two."""
    long = 3.0
    x = silence(long)
    for at in (0.0, 0.26, 0.52, 0.78, 1.04, 1.62, 1.8):
        x += mix(long, (at + 0.05, decay(band(noise(0.05), 400, 3800), 0.014, 0.0005), 1), (at + 0.058, decay(band(noise(0.05), 300, 2500), 0.02, 0.0005), 0.5))
    return wet(x, 3500, 3.2, 0.8), 0.7


def moby_deep_squid():
    """"With a low sucking sound"."""
    long = 5.0
    x = shape(band(noise(long), 50, 300), 2.0, 2.4)
    for i in range(24):
        f = dice.uniform(70, 170)
        x += mix(long, (dice.uniform(0.5, 4.2), shape(sine(slide(f, f * 0.55, 0.3), 0.3), 0.12, 0.05), 0.25))
    return wet(x, 600, 3.0, 0.7), 0.55


def moby_deep_let_go():
    x = shape(band(noise(3.0), 150, 1100), 0.15, 2.6) * 0.5
    for i in range(40):
        f = dice.uniform(300, 1100)
        at = 2.4 * dice.uniform(0, 1) ** 1.8
        x += mix(3.0, (at, shape(sine(slide(f, f * 1.8, 0.09), 0.09), 0.01, 0.05), dice.uniform(0.05, 0.25)))
    return wet(x, 2200, 1.5, 0.4), 0.5


def moby_deep_draw():
    return wet(mix(1.0, (0, shape(band(noise(0.45), 300, 2200), 0.08, 0.2), 0.7), (0.35, ring(720, METAL, 0.6), 0.35)), 2600, 1.0, 0.35), 0.45


def moby_deep_plant():
    return wet(mix(1.0, (0, decay(band(noise(0.3), 120, 1300), 0.16), 1), (0.02, decay(sine(slide(130, 70, 0.3), 0.3), 0.2), 1), (0.03, ring(640, METAL, 0.5), 0.2)), 2000, 0.9, 0.35), 0.5


def loop_moby_deep_dress():
    """One breath in a helmet: air hisses in through the valve and leaves in bubbles."""
    long = 5.4
    t = times(long)
    inward = np.interp(t, [0, 0.15, 0.5, 1.5, 1.9, long], [0, 0, 1, 0.8, 0, 0])
    x = band(noise(long), 900, 3800) * inward * 0.32 + band(noise(long), 250, 700) * inward * 0.2
    x += mix(long, (0.14, ring(1450, METAL, 0.08, 0.02), 0.05), (1.92, ring(1150, METAL, 0.08, 0.02), 0.05))
    x += band(noise(long), 160, 620) * np.interp(t, [0, 2.3, 2.6, 4.2, 4.7, long], [0, 0, 0.5, 0.3, 0, 0])
    for i in range(46): # Bubbles
        f = dice.uniform(190, 720)
        n = dice.uniform(0.05, 0.13)
        x += mix(long, (2.4 + 2.1 * dice.uniform(0, 1) ** 1.3, shape(sine(slide(f, f * 1.7, n), n), n * 0.2, n * 0.6), dice.uniform(0.06, 0.24)))
    return room(x, long, 0.12, 2600)[: int(long * RATE)] * np.interp(t, [0, 0.05, long - 0.1, long], [0, 1, 1, 0]), 0.5


def moby_deep_flood():
    """Water comes into the lock."""
    long = 3.0
    t = times(long)
    x = band(noise(long), 120, 2600) * np.interp(t, [0, 0.12, 1.2, 2.3, long], [0, 1, 0.75, 0.35, 0]) + mix(long, (0, decay(ring(210, METAL, 0.6), 0.4), 0.8))
    for i in range(50):
        f = dice.uniform(160, 700)
        x += mix(long, (dice.uniform(0.1, 2.6), shape(sine(slide(f, f * 1.8, 0.09), 0.09), 0.01, 0.06), dice.uniform(0.1, 0.4)))
    return x, 0.6


def moby_deep_pump():
    """A beam pump takes it out again."""
    long = 3.0
    t = times(long)
    x = band(noise(long), 90, 900) * (0.25 + 0.75 * np.abs(np.sin(np.pi * 2.1 * t))) * np.interp(t, [0, 0.2, 2.3, long], [0, 1, 0.7, 0])
    for i in range(6):
        x += mix(long, (0.05 + i * 0.476, ring(150, METAL, 0.3, 0.12), 0.5))
    return x + mix(long, (2.2, shape(band(noise(0.7), 300, 2400), 0.1, 0.5), 0.5)), 0.55


def moby_deep_hatch():
    """An iron door on dogs, turned by a wheel."""
    long = 1.6
    x = mix(long, (0.0, shape(band(noise(0.35), 500, 2600), 0.05, 0.25), 0.25), (0.02, ring(420, METAL, 0.2, 0.1), 0.35), (0.3, ring(118, METAL, 0.9, 0.35), 1.0), (0.3, decay(band(noise(0.3), 60, 500), 0.14), 0.9))
    return room(x, long, 0.25, 2500), 0.6


def moby_deep_dress():
    """A helmet goes on its collar and is turned an eighth to lock."""
    long = 1.4
    x = mix(long, (0.0, shape(band(noise(0.5), 200, 1500), 0.15, 0.3), 0.35), (0.42, ring(310, METAL, 0.4, 0.12), 0.7), (0.62, shape(band(noise(0.25), 700, 2600), 0.04, 0.15), 0.3), (0.86, ring(270, METAL, 0.3, 0.1), 0.8))
    return room(x, long, 0.15, 3000), 0.55


if __name__ == "__main__":
    names = sys.argv[1:] or [n for n in list(globals()) if "moby_deep_" in n]
    for name in names:
        x, peak = globals()[name]()
        save(name, x, peak, 2)
        print(name, round(len(x) / RATE, 1), "s")
