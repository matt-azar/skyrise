#!/usr/bin/env python3
"""Makes the sounds of the cloister and the chapter house: art/sounds/cathedral_cloister_*.ogg.

  python3 tools/audio/cathedral_cloister.py
"""
from synth import *


def windlass():
    out = silence(4.4)
    for i in range(22): # Pawl on a wooden ratchet, and the axle's complaint
        knock = ring(dice.uniform(310, 350), WOOD, 0.2) * dice.uniform(0.7, 1)
        out = out + mix(4.4, (i * 0.2, knock, 0.5))
    t = times(4.4)
    groan = band(sine(150 + 14 * np.sin(2 * np.pi * t * 0.9), 4.4) * np.abs(np.sin(2 * np.pi * t * 0.9)) ** 3 + 0.4 * noise(4.4) * np.abs(np.sin(2 * np.pi * t * 0.9)) ** 6, 120, 1400)
    return seamless(out + groan * 0.16, 0.4)


def plop(pitch, seconds=0.16):
    return decay(sine(slide(pitch, pitch * 2.1, seconds, 0.6), seconds), seconds, 0.004)


def splash():
    body = decay(band(noise(1.2), 300, 3200), 0.7, 0.01) + decay(band(noise(1.2), 60, 300), 0.3) * 1.4
    drops = mix(1.2, *[(dice.uniform(0.15, 1.0), plop(dice.uniform(400, 900)), dice.uniform(0.1, 0.3)) for _ in range(9)])
    return room(body * 0.8 + drops, 2.2, 0.9, 2200)


def drips():
    return room(mix(1.6, *[(s, plop(dice.uniform(620, 1100)), l) for s, l in ((0.0, 0.8), (0.22, 0.5), (0.31, 0.6), (0.72, 0.5), (1.2, 0.35))]), 1.8, 0.7, 3500)


def chirp(kind):
    out = silence(1.5)
    n = [5, 3, 7][kind]
    for i in range(n):
        f = [3600, 4300, 3100][kind] * dice.uniform(0.93, 1.08)
        long = [0.09, 0.16, 0.055][kind]
        note = sine(slide(f, f * [0.8, 1.25, 1.12][kind], long, 0.7) + 160 * np.sin(2 * np.pi * 34 * times(long)), long)
        out += mix(1.5, (i * long * [1.35, 1.5, 1.6][kind], shape(note, 0.006, long * 0.4), 0.5 + 0.4 * dice.random()))
    return room(out, 1.1, 0.25, 6000)


def flutter():
    out = silence(0.8)
    for i in range(13):
        out += mix(0.8, (i * 0.047 + dice.uniform(0, 0.006), decay(band(noise(0.05), 250, 2600), 0.03, 0.004), 0.9 - i * 0.05))
    return out


def handbell():
    return ring(1180, [(0.5, 0.15, 1.0), (1, 1, 1.6), (2.0, 0.3, 0.9), (2.76, 0.35, 0.6), (4.1, 0.2, 0.3), (5.4, 0.12, 0.15)], 2.0, 0.002)


def pebble_box():
    hits = [(0.0, 1.0), (0.09, 0.7), (0.15, 0.6), (0.2, 0.4), (0.27, 0.35), (0.31, 0.2), (0.37, 0.14)]
    return mix(0.7, *[(s, ring(dice.uniform(1500, 2300), [(1, 1, 0.035), (2.3, 0.5, 0.02)], 0.12) + ring(330, WOOD, 0.12) * 0.5, l) for s, l in hits])


def chink():
    return mix(0.6, *[(s, ring(dice.uniform(3200, 5200), METAL, 0.35), l) for s, l in ((0, 0.7), (0.03, 0.5), (0.055, 0.6), (0.09, 0.3), (0.14, 0.2))])


def clang():
    return ring(870, [(1, 1, 0.8), (1.51, 0.8, 0.6), (2.2, 0.7, 0.5), (3.4, 0.5, 0.3), (5.1, 0.4, 0.2)], 1.2) + mix(1.2, (0, chink(), 0.7), (0.12, chink(), 0.5))


def sizzle():
    x = band(noise(1.8), 2500, 9000) * (0.35 + 0.65 * (dice.random(int(1.8 * RATE)) > 0.985))
    return shape(x * np.exp(-times(1.8) * 1.7), 0.02, 0.4)


def evening():
    n = 22
    t = times(n)
    wind = band(noise(n), 180, 620) * (0.5 + 0.3 * np.sin(2 * np.pi * t / 11) + 0.2 * np.sin(2 * np.pi * t / 7.3 + 1))
    city = band(noise(n), 40, 150) * 0.9
    out = wind * 0.35 + city * 0.5
    horn = shape(sum(sine(f, 0.8) for f in (311, 392)) * 0.5, 0.08, 0.3) # A long way down
    out += mix(n, (5.2, band(horn, 200, 900), 0.02), (14.6, band(horn, 200, 900), 0.012))
    leaves = band(noise(n), 2500, 7000) * np.clip(np.sin(2 * np.pi * t / 9.1), 0, 1) ** 2
    return seamless(out + leaves * 0.03, 2)


if __name__ == "__main__":
    save("loop_cathedral_cloister_windlass", windlass(), 0.5)
    save("cathedral_cloister_splash", splash(), 0.7)
    save("cathedral_cloister_drips", drips(), 0.5)
    for i in range(3):
        save(f"cathedral_cloister_chirp_{i}", chirp(i), 0.45)
    save("cathedral_cloister_flutter", flutter(), 0.5)
    save("cathedral_cloister_handbell", handbell(), 0.6)
    save("cathedral_cloister_pebble_box", pebble_box(), 0.6)
    save("cathedral_cloister_chink", chink(), 0.4)
    save("cathedral_cloister_clang", clang(), 0.6)
    save("cathedral_cloister_sizzle", sizzle(), 0.45)
    save("loop_cathedral_cloister_evening", evening(), 0.4, 1)
