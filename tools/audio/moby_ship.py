#!/usr/bin/env python3
"""Makes the sounds of the Pequod at her wharf. Name some to make only those again."""
import sys

from synth import *


def groan(low, high, seconds, rough=18.0, curve=1.0):
    """Timber working: wood that sticks and slips, faster or slower, through the body of a plank."""
    t = times(seconds)
    rate = slide(low, high, seconds, curve) * (1 + 0.05 * np.sin(2 * np.pi * 1.3 * t + dice.uniform(0, 6)))
    phase = np.cumsum(rate) / RATE
    slip = np.zeros(len(t))
    hits = np.flatnonzero(np.diff(np.floor(phase + 0.13 * band(noise(seconds), high=rough))) > 0)
    slip[hits] = dice.uniform(0.4, 1.0, len(hits))
    body = silence(seconds)
    for pitch, loud, width in ((170, 1.0, 40), (320, 0.8, 60), (610, 0.45, 90), (1180, 0.2, 200)):
        body += band(slip, pitch - width, pitch + width) * loud
    return body


def loop_moby_ship_timber():
    out = silence(17)
    for start, long, low, high, loud in ((0.6, 2.8, 24, 38, 0.8), (4.8, 1.6, 44, 30, 0.45), (7.4, 3.4, 18, 29, 1.0), (12.2, 2.0, 33, 48, 0.5), (14.6, 1.4, 27, 22, 0.6)):
        x = shape(groan(low, high, long), 0.5, 0.8)
        i = int(start * RATE)
        out[i:i + len(x)] += x / (np.max(np.abs(x)) + 1e-9) * loud
    hum = band(noise(17), 40, 110) * 0.05
    return room(seamless(out + hum, 1.0), 0.9, 0.35, 2200, tail=False)


def loop_moby_ship_water():
    """Water with nowhere to go, between a hull and a row of piles."""
    long = 15
    t = times(long)
    out = band(noise(long), 220, 1300) * (0.10 + 0.05 * np.sin(2 * np.pi * t / 5))
    for _ in range(46):
        at, size = dice.uniform(0, long - 1.2), dice.uniform(0.25, 1)
        slap = shape(band(noise(0.7), 260 / size ** 0.4, 1900), 0.06, 0.5) * dice.uniform(0.1, 0.4)
        i = int(at * RATE)
        out[i:i + len(slap)] += slap
        for k in range(dice.integers(1, 5)): # Glugs under the wharf
            pitch = dice.uniform(260, 700)
            glug = decay(sine(slide(pitch, pitch * dice.uniform(1.3, 1.9), 0.09), 0.09), 0.06, 0.01) * dice.uniform(0.05, 0.2)
            j = i + int(dice.uniform(0.02, 0.5) * RATE)
            out[j:j + len(glug)] += glug[:max(0, len(out) - j)]
    return room(seamless(out, 1.0), 0.6, 0.25, 3000, tail=False)


def loop_moby_ship_wind():
    """Wind in the shrouds: a low rush, and each rope with a note of its own."""
    long = 19
    t = times(long)
    gust = np.clip(0.5 + 0.35 * np.sin(2 * np.pi * t / 6) + 0.25 * np.sin(2 * np.pi * t / 9.5 + 1), 0.05, 1.2)
    out = band(noise(long), 120, 700) * gust * 0.5
    air = noise(long)
    for pitch, period in ((410, 6.2), (545, 8.1), (690, 5.1), (905, 9.7)):
        swing = pitch * (1 + 0.012 * np.sin(2 * np.pi * t / period))
        whistle = band(air, pitch * 0.985, pitch * 1.015) * 5 + 0.03 * sine(swing, long)
        out += whistle * np.clip(gust * np.sin(2 * np.pi * t / period), 0, 1) ** 2 * 0.22
    return seamless(out, 2.0)


def loop_moby_ship_wake():
    """Water going by under the counter."""
    t = times(9)
    x = band(noise(9), 200, 2600) * (0.6 + 0.25 * np.sin(2 * np.pi * t / 3)) + band(noise(9), 50, 180) * 0.7
    return seamless(x, 1.5)


def loop_moby_ship_tiller():
    """The jawbone hauling at its rudder head."""
    return seamless(room(groan(20, 26, 8) + groan(31, 24, 8) * 0.6, 0.5, 0.2, 2000, tail=False), 1.0)


def moby_ship_tiller():
    return room(mix(1.4, (0, shape(groan(34, 18, 1.2), 0.04, 0.5) * 6, 1), (0.05, ring(120, WOOD, 0.4), 0.9)), 0.6, 0.25, 2400)


def moby_ship_creak(which):
    low, high, long = ((26, 52, 1.5), (60, 31, 1.1), (19, 33, 2.2))[which]
    return room(shape(groan(low, high, long), 0.12, 0.5), 1.1, 0.4, 2600)


def moby_ship_creak_0(): return moby_ship_creak(0)
def moby_ship_creak_1(): return moby_ship_creak(1)
def moby_ship_creak_2(): return moby_ship_creak(2)


def moby_ship_bell():
    """Cast bronze, a hand and a half across. It carries."""
    parts = [(0.5, 0.35, 5.5), (1, 1, 4.6), (1.183, 0.55, 3.0), (1.506, 0.35, 2.4), (2, 0.7, 2.6), (2.514, 0.25, 1.4), (2.662, 0.2, 1.2), (3.01, 0.3, 1.0), (4.17, 0.2, 0.6), (5.43, 0.14, 0.4), (6.8, 0.1, 0.25)]
    x = ring(742, parts, 5.5) + 0.35 * ring(744.6, parts[:5], 5.5)
    x[:int(0.03 * RATE)] += decay(band(noise(0.03), 1500, 7000), 0.012) * 1.2
    return room(x, 1.8, 0.2, 5000)


def moby_ship_canvas():
    """A sail falls open: a long rustle, a clap, and it fills."""
    t = times(1.9)
    rustle = band(noise(1.9), 300, 3800) * np.clip(t * 3, 0, 1) * np.exp(-np.clip(t - 0.8, 0, 9) * 5) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 9 * t + 2 * np.sin(17 * t))))
    clap = decay(band(noise(0.5), 60, 900), 0.22) + decay(sine(slide(95, 48, 0.5), 0.5), 0.28) * 0.9
    flap = decay(band(noise(0.3), 150, 1600), 0.12)
    return room(mix(2.4, (0, rustle, 0.6), (0.85, clap, 1), (1.18, flap, 0.45), (1.42, flap, 0.25)), 1.0, 0.25, 3500)


def moby_ship_match():
    t = times(0.9)
    return room(shape(band(noise(0.9), 1800, 9000) * (np.exp(-t * 14) + 0.25 * np.exp(-((t - 0.3) / 0.16) ** 2)), 0.004, 0.3) + shape(band(noise(0.9), 200, 900), 0.2, 0.4) * 0.12, 0.3, 0.1)


def moby_ship_wick():
    """A breath, and the little tin door."""
    return room(mix(0.8, (0, shape(band(noise(0.22), 300, 2200), 0.05, 0.12), 0.7), (0.34, ring(1650, METAL, 0.2), 0.25), (0.40, ring(1240, METAL, 0.2), 0.2)), 0.3, 0.12)


def moby_ship_maul():
    """A top-maul on the end of an iron rod."""
    x = ring(523, [(1, 1, 1.3), (2.76, 0.8, 0.8), (5.4, 0.6, 0.45), (8.93, 0.35, 0.25)], 1.6, 0.002)
    x[:int(0.05 * RATE)] += decay(band(noise(0.05), 300, 5000), 0.02) * 1.6
    return room(x, 0.9, 0.2)


def moby_ship_tap():
    x = ring(1870, [(1, 1, 0.35), (2.3, 0.6, 0.2), (4.1, 0.3, 0.1)], 0.5)
    x[:int(0.01 * RATE)] += decay(band(noise(0.01), 2000, 9000), 0.004)
    return room(x, 0.5, 0.15, 7000)


def moby_ship_needle_out():
    return room(mix(0.7, (0, shape(band(noise(0.12), 2500, 8000), 0.02, 0.06), 0.2), (0.12, ring(2900, GLASS, 0.3), 0.4), (0.3, ring(3350, GLASS, 0.3), 0.4)), 0.3, 0.12, 8000)


def moby_ship_needle_spin():
    """The new needle goes round and round, quivering, and settles."""
    t = times(4.6)
    turns = np.cumsum(9 * np.exp(-t * 0.8)) / RATE
    hum = sine(slide(2100, 1880, 4.6), 4.6) * (0.3 + 0.7 * np.abs(np.sin(2 * np.pi * turns))) * np.exp(-t * 0.9)
    return room(shape(hum + band(noise(4.6), 3000, 7000) * 0.05 * np.exp(-t), 0.05, 0.8), 1.0, 0.3, 8000)


def loop_moby_ship_reel():
    """A dry wooden spindle, and line jumping off it."""
    long = 4
    out = band(noise(long), 700, 3200) * 0.12
    for i in range(int(long * 14)):
        tick = decay(ring(dice.uniform(260, 330), WOOD, 0.08), 0.05) * dice.uniform(0.4, 1)
        j = int((i / 14 + dice.uniform(0, 0.008)) * RATE)
        out[j:j + len(tick)] += tick[:len(out) - j] * 0.6
    return seamless(out, 0.5)


def moby_ship_heave():
    return room(mix(1.0, (0, shape(band(noise(0.5), 250, 1800), 0.18, 0.25), 0.5), (0.1, ring(210, WOOD, 0.3), 0.6)), 0.4, 0.15)


def moby_ship_plop():
    drop = decay(sine(slide(210, 520, 0.16, 0.6), 0.16), 0.13, 0.01)
    return room(mix(1.1, (0, decay(band(noise(0.7), 300, 3800), 0.35), 0.7), (0.05, drop, 0.8), (0.24, decay(sine(slide(420, 760, 0.08), 0.08), 0.07, 0.01), 0.3)), 0.7, 0.25)


def moby_ship_nip():
    return room(mix(0.6, (0, decay(band(noise(0.2), 500, 3000), 0.09), 0.7), (0.05, ring(190, WOOD, 0.3), 1)), 0.4, 0.15)


def moby_ship_knot():
    return room(mix(0.4, (0, ring(410, WOOD, 0.2), 0.9), (0, decay(band(noise(0.08), 900, 4000), 0.03), 0.4)), 0.3, 0.12)


def moby_ship_snap():
    """Old line, long heat and wet, and all that sea on the end of it."""
    crack = decay(band(noise(0.25), 500, 9000), 0.05) * 1.4
    hum = decay(sine(slide(300, 90, 0.7, 0.4), 0.7), 0.4) * 0.6
    whip = shape(band(noise(0.4), 1500, 6000), 0.15, 0.2) * 0.35
    return room(mix(1.6, (0, shape(groan(70, 130, 0.5), 0.1, 0.02) * 3, 0.7), (0.5, crack, 1), (0.5, hum, 1), (0.55, whip, 1), (0.95, decay(band(noise(0.3), 200, 1500), 0.1), 0.4)), 1.0, 0.3)


def moby_ship_line():
    """A rope under strain, thumbed."""
    t = times(0.9)
    twang = sum(np.sin(2 * np.pi * 74 * k * t * (1 - 0.01 * t)) * np.exp(-t * (4 + k * 2.4)) / k for k in range(1, 8))
    return room(mix(1.0, (0, twang, 0.8), (0, shape(groan(48, 36, 0.6), 0.05, 0.3) * 4, 0.5)), 0.5, 0.2, 2500)


def moby_ship_yard():
    return room(mix(1.9, (0, shape(groan(22, 34, 1.4), 0.15, 0.5) * 4, 1), (1.25, ring(88, WOOD, 0.5), 1), (1.27, decay(band(noise(0.2), 80, 500), 0.12), 0.5)), 1.2, 0.35, 2200)


def moby_ship_tooth():
    return room(mix(0.4, (0, ring(880, [(1, 1, 0.07), (2.4, 0.6, 0.04), (4.6, 0.3, 0.02)], 0.2), 1), (0.09, ring(930, [(1, 1, 0.05), (2.4, 0.5, 0.03)], 0.2), 0.6)), 0.3, 0.1)


def moby_ship_block():
    """A pulley aloft turning over once."""
    return room(mix(0.9, (0, shape(groan(90, 62, 0.5), 0.05, 0.2) * 3, 0.6), (0.42, ring(340, WOOD, 0.2), 1), (0.55, ring(300, WOOD, 0.2), 0.5)), 1.1, 0.35, 3500)


if __name__ == "__main__":
    made = [n for n, f in globals().items() if callable(f) and (n.startswith("moby_ship_") or n.startswith("loop_moby_ship_")) and n != "moby_ship_creak"]
    for name in sys.argv[1:] or made:
        save(name, globals()[name](), 0.6 if name.startswith("loop") else 0.75)
        print(name)
