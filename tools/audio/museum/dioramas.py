"""Makes the sounds of the museum's dioramas area. Run it to make them again."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from synth import *


def _chirps(seconds, pitch, rate, pulses, loud=1.0):
    """A field cricket: short trains of pulses."""
    t = times(seconds)
    gate = ((t * rate) % 1.0 < 0.45) * np.maximum(np.sin(2 * np.pi * t * rate * pulses * 2), 0) ** 0.7
    return np.sin(2 * np.pi * pitch * t) * gate * loud


def loop_museum_evening():
    x = _chirps(16, 4300, 1.9, 4) * 0.35 + _chirps(16, 3870, 1.43, 4) * 0.25 + band(noise(16), 5200, 7000) * 0.05
    x += band(noise(16), 120, 700) * (0.5 + 0.5 * np.sin(2 * np.pi * times(16) / 8)) * 0.35
    for i in range(7):
        x += mix(16, (dice.uniform(0, 14), shape(sine(slide(2900, 2300 + dice.uniform(-200, 200), 0.18), 0.18), 0.03, 0.08), 0.12))
    return seamless(room(x, 1.0, 0.2, tail=False), 1.5)


def museum_geese():
    out = silence(7.5)
    for i in range(26):
        n = dice.uniform(0.16, 0.26); up = dice.uniform(0.85, 1.15); f = slide(420 * up, 610 * up, n, 0.4)
        honk = sum(sine(f * k, n) / k ** 0.6 for k in range(1, 9))
        at = dice.uniform(0, 6.8); far = np.exp(-((at - 3.5) / 2.2) ** 2)
        out += mix(7.5, (at, shape(band(honk, 500, 2600), 0.02, 0.08), 0.15 + far * 0.5))
    return room(out, 1.4, 0.5, 2500)


def loop_museum_wind():
    t = times(20); swell = 0.45 + 0.35 * np.sin(2 * np.pi * t / 10) + 0.2 * np.sin(2 * np.pi * t / 6.67 + 1)
    x = band(noise(20), 90, 500) * swell + band(band(noise(20), 500, 900), 600, 760) * swell ** 3 * 1.6
    return seamless(x + band(noise(20), 2500, 6000) * swell ** 2 * 0.06, 2)


def loop_museum_swamp():
    x = band(noise(18), 3000, 5200) * (0.6 + 0.4 * sine(31, 18)) * 0.10 + band(noise(18), 100, 400) * 0.12
    x += sum(sine(p + 6 * sine(0.21 + i * 0.07, 18), 18) * np.maximum(sine(0.13 + 0.05 * i, 18, i), 0) * 0.02 for i, p in enumerate((620, 655, 540)))
    for i in range(24):
        f = dice.uniform(700, 1900); x += mix(18, (dice.uniform(0, 17.4), decay(sine(slide(f, f * 1.9, 0.09), 0.09), 0.07, 0.004), dice.uniform(0.15, 0.5)))
    for i in range(6): # Something low in the reeds, more than once.
        n = 0.5; x += mix(18, (dice.uniform(0, 17), shape(band(sine(88, n) * (sine(24, n) > 0), 60, 900), 0.08, 0.15), 0.35))
    return seamless(room(x, 1.6, 0.35, 3500, tail=False), 1.5)


def museum_wings():
    n = 7.5; t = times(n); rate = 27 + 3 * np.sin(t * 2.2)
    x = band(noise(n), 250, 2600) * (0.5 + 0.5 * sine(rate * 2, n)) ** 2 * (0.6 + 0.4 * np.sin(t * 4.4))
    return shape(x, 0.25, 0.7)


def loop_museum_deep():
    x = band(noise(24), 25, 90) * 1.2 + sine(41, 24) * 0.25 * (0.6 + 0.4 * sine(1 / 12, 24))
    for at, a, b, n in ((2.5, 310, 190, 3.2), (9.0, 180, 260, 2.6), (15.5, 240, 120, 4.0)):
        call = shape(sine(slide(a, b, n) + 5 * sine(4.2, n), n) + 0.3 * sine(slide(2 * a, 2 * b, n), n), 0.7, 1.4)
        x += mix(24, (at, room(call, 2.5, 1.0, 1200), 0.16))
    return seamless(x, 2)


def museum_glass_tap():
    tap = lambda: band(ring(1750, GLASS, 0.18), 300) + ring(420, WOOD, 0.18) * 0.7
    return room(mix(0.8, (0, tap(), 1), (0.17, tap(), 0.85)), 0.5, 0.2)


def loop_museum_night():
    x = _chirps(22, 4600, 2.3, 3) * 0.28 + _chirps(22, 4120, 1.7, 5) * 0.2 + band(noise(22), 100, 600) * 0.12
    for i in range(9): # A whip-poor-will, some way off.
        at = 3 + i * 0.95
        for d, a, b, n, v in ((0, 1250, 1500, 0.12, 0.8), (0.2, 1500, 1350, 0.08, 0.5), (0.34, 1400, 2250, 0.2, 1)):
            x += mix(22, (at + d, shape(sine(slide(a, b, n), n), 0.02, 0.05), v * 0.14))
    return seamless(room(x, 1.2, 0.3, 4500, tail=False), 2)


def museum_twig():
    snap = decay(band(noise(0.12), 900, 7000), 0.03, 0.0005) + ring(900, WOOD, 0.12)
    return room(mix(0.5, (0.02, snap, 1), (0.055, snap, 0.6), (0.1, decay(band(noise(0.2), 2000, 8000), 0.12), 0.12)), 0.7, 0.25)


def loop_museum_office():
    x = sum(sine(120 * k, 16) * a for k, a in ((1, 0.35), (2, 0.5), (3, 0.12), (4, 0.2), (6, 0.08))) * 0.4 + band(noise(16), 200, 1400) * 0.15
    for i in range(16):
        x += mix(16, (i + 0.2, ring(2300 if i % 2 else 2050, WOOD, 0.05), 0.5))
    return seamless(x, 1)


def museum_phone():
    out = silence(8.6)
    for at in (0, 3, 6):
        n = 1.6; t = times(n); hits = silence(n)
        for i in range(int(n * 22)):
            hits += mix(n, (i / 22, ring(1480 if i % 2 else 1240, BELL, 0.5), 0.35))
        out += mix(8.6, (at, shape(hits, 0.005, 0.2), 1))
    out += mix(8.6, (7.7, ring(500, WOOD, 0.1) + decay(band(noise(0.1), 500, 3000), 0.04), 1.6)) # Picked up.
    return room(out, 0.4, 0.15)


for name in sys.argv[1:] or [n for n in list(globals()) if n.startswith(("museum_", "loop_museum_"))]:
    x = globals()[name]()
    save(name, x)
    print(name, len(x) / RATE)
