#!/usr/bin/env python3
"""Makes the sounds of the jazz club's cellar in art/sounds.

  tools/audio/jazz_cellar.py          Make whatever is missing
  tools/audio/jazz_cellar.py NAME     Make these again
"""
import sys

from synth import *


def burst(seconds, low, high, fade, attack=0.002):
    return decay(band(noise(seconds), low, high), fade, attack)


def bubbles(seconds, count, low, high):
    out = silence(seconds)
    for _ in range(count):
        f, long = dice.uniform(low, high), dice.uniform(0.03, 0.1)
        x = decay(sine(slide(f, f * 1.6, long), long), long * 0.8, 0.006)
        i = int(dice.uniform(0, seconds - long - 0.02) * RATE)
        out[i:i + len(x)] += x * dice.uniform(0.2, 1)
    return out


def rattle(seconds, count, low, high, fade=0.02, bend=1.0):
    """Many small hard things."""
    out = silence(seconds)
    for _ in range(count):
        x = burst(0.05, low, high, dice.uniform(0.4, 1) * fade)
        i = int((dice.uniform(0, 1) ** bend) * (seconds - 0.06) * RATE)
        out[i:i + len(x)] += x * dice.uniform(0.2, 1)
    return out


def jazz_cellar_drawer():
    return mix(0.9, (0, shape(band(noise(0.25), 200, 1500), 0.05, 0.1), 0.5), (0.22, ring(210, WOOD, 0.2), 0.5), (0.55, shape(band(noise(0.25), 200, 1300), 0.05, 0.05), 0.4), (0.78, ring(180, WOOD, 0.12), 0.9))


def jazz_cellar_jar():
    return mix(0.8, (0, ring(2100, GLASS, 0.3), 0.3), (0.02, ring(900, METAL, 0.2), 0.3), (0.55, ring(1900, GLASS, 0.24), 0.35), (0.56, ring(820, METAL, 0.2), 0.3))


def jazz_cellar_scoop():
    return rattle(0.6, 90, 1800, 7500, 0.012, 1.4) + mix(0.6, (0.02, ring(1250, METAL, 0.5), 0.25))


def jazz_cellar_valve():
    squeak = shape(sine(620 + 90 * np.sin(times(0.7) * 21), 0.7), 0.1, 0.2) * band(np.abs(noise(0.7)), None, 30) * 3
    return mix(1.0, (0, squeak, 0.35), (0, shape(band(noise(0.7), 500, 2400), 0.1, 0.2), 0.3), (0.72, ring(480, METAL, 0.25), 0.5))


def jazz_cellar_fill():
    x = shape(band(noise(2.8), 180, 2200), 0.3, 0.5) * 0.35 + bubbles(2.8, 90, 160, 520) * 0.5
    hollow = sine(slide(180, 420, 2.8), 2.8) * band(np.abs(noise(2.8)), None, 12) * 1.6
    return room(shape(x + hollow * 0.5, 0.2, 0.5), 0.5, 0.3, 2500)


def jazz_cellar_gas_on():
    return mix(1.1, (0, burst(0.4, 60, 500, 0.3, 0.03), 1.4), (0.05, shape(band(noise(1.0), 300, 1800), 0.05, 0.8), 0.4))


def loop_jazz_cellar_gas():
    x = band(noise(5), 120, 900) + band(noise(5), 1500, 4200) * 0.18
    return seamless(x * (1 + 0.15 * band(noise(5), None, 6) * 10), 1.0)


def loop_jazz_cellar_boil():
    return seamless(bubbles(6, 260, 90, 340) + band(noise(6), 60, 300) * 0.3, 1.0)


def loop_jazz_cellar_drip():
    """A thread of spirit falling in a glass."""
    t = times(4)
    x = band(noise(4), 1800, 6000) * 0.16 + bubbles(4, 170, 900, 2600) * 0.6
    return seamless(x * (1 + 0.3 * np.sin(t * 9)), 0.6)


def jazz_cellar_spout():
    return mix(0.6, (0, shape(band(noise(0.25), 900, 3500), 0.04, 0.08), 0.35), (0.24, ring(1500, METAL, 0.35), 0.5), (0.25, ring(2800, GLASS, 0.3), 0.25))


def jazz_cellar_cork():
    pop = decay(sine(slide(300, 900, 0.09, 0.5), 0.09), 0.06, 0.001)
    return mix(0.6, (0, shape(band(noise(0.22), 700, 2600), 0.1, 0.03) * np.sign(sine(90, 0.22)), 0.25), (0.23, pop, 1.0), (0.23, burst(0.06, 500, 5000, 0.02), 0.6))


def jazz_cellar_type():
    return mix(0.14, (0, ring(2400, METAL, 0.12), 0.35), (0, burst(0.03, 800, 6000, 0.01), 0.8), (0.02, ring(520, WOOD, 0.1), 0.5))


def jazz_cellar_lock():
    return mix(0.7, (0, ring(700, METAL, 0.2), 0.5), (0.13, ring(760, METAL, 0.2), 0.5), (0.27, ring(820, METAL, 0.2), 0.5), (0.45, ring(330, METAL, 0.2), 0.9), (0.45, burst(0.05, 200, 2500, 0.02), 0.8))


def jazz_cellar_roll():
    """Sticky rollers over type."""
    x = band(noise(0.75), 900, 5200) * (0.6 + 0.4 * np.sign(sine(46, 0.75)))
    return shape(x, 0.1, 0.15) * 0.6 + shape(band(noise(0.75), 90, 400), 0.1, 0.2)


def jazz_cellar_press():
    return room(mix(1.0, (0, shape(band(noise(0.4), 200, 1200), 0.2, 0.03), 0.35), (0.4, ring(150, METAL, 0.5), 0.9), (0.4, burst(0.12, 50, 400, 0.08), 1.2), (0.44, ring(900, METAL, 0.2), 0.2), (0.75, ring(420, METAL, 0.2), 0.3)), 0.3, 0.2)


def jazz_cellar_stick():
    return mix(0.5, (0, shape(band(noise(0.12), 400, 1800), 0.05, 0.04), 0.4), (0.13, burst(0.1, 90, 700, 0.05), 1), (0.24, shape(band(noise(0.2), 1500, 5000), 0.05, 0.1), 0.3))


def jazz_cellar_skewer():
    return mix(0.9, (0, ring(3100, METAL, 0.9), 0.5), (0.03, ring(3350, METAL, 0.8), 0.25), (0, burst(0.03, 2000, 9000, 0.01), 0.4))


def jazz_cellar_hook():
    creak = np.sign(sine(slide(300, 210, 0.3), 0.3))
    return mix(1.4, (0, burst(0.12, 70, 400, 0.08), 1), *[(0.12 + i * 0.4, shape(band(creak, 900, 3200), 0.08, 0.1), 0.14 / (1 + i)) for i in range(3)])


def jazz_cellar_latch():
    return room(mix(1.2, (0, shape(band(noise(0.18), 1200, 4500), 0.02, 0.04), 0.3), (0.2, ring(240, METAL, 0.6), 1), (0.2, burst(0.15, 60, 600, 0.08), 1.2), (0.42, ring(120, METAL, 0.7), 0.8), (0.42, burst(0.2, 40, 260, 0.12), 1.3)), 0.9, 0.35, 2500)


def jazz_cellar_scrape():
    return mix(0.45, (0, shape(band(noise(0.3), 1500, 6500), 0.03, 0.1) * (1 + 0.6 * np.sin(times(0.3) * 190)), 0.6), (0.22, burst(0.08, 300, 2200, 0.03), 0.8))


def jazz_cellar_stone():
    """Two tons of brick on a good hinge."""
    long = 3.6
    grind = band(noise(long), 40, 320) * (0.7 + 0.5 * band(noise(long), None, 9) * 14)
    grit = band(noise(long), 900, 3400) * np.maximum(band(noise(long), None, 14) * 12, 0) * 0.3
    swell = np.interp(times(long), [0, 0.3, 1.7, 3.0, 3.6], [0, 0.6, 1, 0.5, 0])
    groan = shape(band(np.sign(sine(slide(62, 48, long), long)), 80, 420), 0.8, 1.2) * 0.12
    return room(mix(long + 0.6, (0, (grind + grit) * swell + groan * swell, 1), (3.2, burst(0.4, 35, 200, 0.25), 1.2)), 1.0, 0.3, 1800)


def jazz_cellar_wheel():
    out = silence(0.9)
    for i in range(7):
        out = mix(0.9, (0, out, 1), (0.03 + i * 0.105, ring(560 + i * 14, METAL, 0.12), 0.4), (0.03 + i * 0.105, burst(0.03, 500, 4000, 0.01), 0.4))
    return room(mix(0.9, (0, out, 1), (0, shape(band(noise(0.8), 300, 1800), 0.1, 0.2), 0.25)), 0.5, 0.25)


def jazz_cellar_iron():
    long = 1.4
    moan = band(np.sign(sine(110 + 26 * np.sin(times(long) * 5.0) + slide(0, 30, long), long)), 200, 1600)
    return room(shape(moan * band(np.abs(noise(long)), None, 25) * 3, 0.2, 0.4) * 0.5 + shape(band(noise(long), 50, 260), 0.1, 0.5), 1.0, 0.35)


def jazz_cellar_bolt():
    return room(mix(1.0, (0, burst(0.2, 40, 400, 0.12), 1.3), (0, ring(95, METAL, 0.9), 0.9), (0.12, ring(430, METAL, 0.3), 0.4), (0.3, ring(510, METAL, 0.25), 0.5)), 1.1, 0.4, 3000)


def jazz_cellar_barrel():
    return room(mix(0.7, (0, ring(86, WOOD, 0.6), 1), (0, burst(0.2, 60, 500, 0.1), 0.9), (0, ring(172, WOOD, 0.3), 0.6), (0.05, bubbles(0.6, 14, 140, 380), 0.25)), 0.5, 0.25, 1800)


def loop_jazz_cellar_roll():
    t = times(4)
    x = band(noise(4), 45, 380) * (1 + 0.4 * np.sin(2 * np.pi * 3 * t)) + band(noise(4), 500, 1500) * 0.12
    return seamless(x + bubbles(4, 40, 120, 300) * 0.25, 0.6)


def jazz_cellar_flap():
    return room(mix(0.9, (0, ring(230, METAL, 0.5), 0.8), (0, burst(0.12, 100, 1200, 0.05), 0.8), (0.24, ring(236, METAL, 0.4), 0.35), (0.42, ring(241, METAL, 0.3), 0.18)), 0.4, 0.2)


def smash(low):
    out = burst(0.12, 1200, 11000, 0.04) * 1.2
    parts = [(0, out, 1), (0, burst(0.1, 90, 700, 0.04), 0.6)]
    for _ in range(26):
        parts.append((abs(dice.normal(0, 0.16)), ring(dice.uniform(low, low * 3.2), GLASS, dice.uniform(0.08, 0.35)), dice.uniform(0.03, 0.2)))
    return mix(1.1, *parts)


def jazz_cellar_crash():
    """Two shelves of bottles down a brick chute."""
    long = 4.4
    parts = [(0, shape(band(noise(0.7), 60, 700), 0.05, 0.3), 0.8), (0.05, rattle(0.9, 30, 400, 2400, 0.05), 0.8)]
    for i in range(17):
        parts.append((0.5 + (i / 17) ** 1.25 * 2.6 + dice.uniform(0, 0.08), smash(dice.uniform(1300, 2700)), dice.uniform(0.35, 1.0)))
    parts.append((3.55, ring(1900, GLASS, 0.4), 0.35)) # One bottle that did not break.
    parts.append((3.78, ring(1950, GLASS, 0.4), 0.22))
    parts.append((3.95, ring(1985, GLASS, 0.3), 0.14))
    return room(mix(long, *parts), 1.0, 0.3)


def jazz_cellar_sweep():
    return shape(band(noise(0.6), 900, 6000), 0.12, 0.3) * 0.5 + rattle(0.6, 26, 2500, 11000, 0.03) * 0.5 + mix(0.6, (0.2, ring(3100, GLASS, 0.2), 0.12), (0.34, ring(2650, GLASS, 0.2), 0.1))


def jazz_cellar_coal():
    return mix(0.9, (0, shape(band(noise(0.25), 700, 3500), 0.04, 0.1), 0.6), (0.2, rattle(0.6, 34, 250, 2600, 0.04), 1), (0.05, ring(620, METAL, 0.3), 0.2))


def jazz_cellar_tick():
    return mix(0.3, (0, ring(2600, GLASS, 0.15), 0.6), (0.13, ring(2600, GLASS, 0.15), 0.7))


def jazz_cellar_switch():
    crackle = burst(0.09, 2000, 12000, 0.03) * (dice.uniform(0, 1, int(0.09 * RATE)) > 0.6)
    return mix(0.5, (0, crackle, 0.4), (0.02, ring(640, METAL, 0.2), 0.7), (0.02, burst(0.06, 200, 3000, 0.02), 1))


def jazz_cellar_slosh():
    swell = np.interp(times(1.4), [0, 0.2, 0.55, 0.8, 1.4], [0, 1, 0.3, 0.6, 0])
    return band(noise(1.4), 200, 1600) * swell * 0.4 + bubbles(1.4, 50, 240, 800) * 0.6


def jazz_cellar_lap():
    lap = lambda: mix(0.2, (0, burst(0.05, 700, 3000, 0.02), 0.5), (0.02, bubbles(0.12, 3, 500, 1100), 0.8))
    return mix(2.4, *[(i * 0.26 + dice.uniform(0, 0.03), lap(), dice.uniform(0.6, 1)) for i in range(8)])


def jazz_cellar_lid():
    creak = np.sign(sine(slide(170, 260, 0.35), 0.35))
    return mix(0.8, (0, shape(band(creak, 600, 2800), 0.05, 0.1), 0.2), (0.36, ring(140, WOOD, 0.3), 1), (0.36, burst(0.12, 90, 900, 0.05), 0.7))


def jazz_cellar_dip():
    return mix(1.3, (0.3, bubbles(0.3, 14, 300, 900), 0.8), (0.3, burst(0.2, 300, 1800, 0.09, 0.02), 0.3), *[(0.95 + i * 0.13, bubbles(0.12, 2, 700, 1500), 0.4) for i in range(3)])


def jazz_cellar_drain():
    """A gurgle, and far under it something that might be a clarinet."""
    long = 3.4
    out = bubbles(long, 60, 110, 420) * np.interp(times(long), [0, 0.3, 1.2, 1.6, 3.4], [0, 1, 0.7, 0.2, 0])
    for at, note, beats in ((1.2, 58, 0.35), (1.55, 61, 0.3), (1.85, 63, 0.3), (2.15, 64, 0.2), (2.35, 63, 0.75)):
        f = hertz(note)
        reed = sum(sine(f * k, beats + 0.1) / k ** 1.4 for k in (1, 3, 5))
        out = mix(long, (0, out, 1), (at, band(shape(reed, 0.04, 0.12), 150, 900), 0.12))
    return room(out, 1.4, 0.6, 1100)


MADE = {k: v for k, v in list(globals().items()) if k.startswith(("jazz_cellar", "loop_jazz_cellar"))}
for name in sys.argv[1:] or MADE:
    if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
        save(name, MADE[name](), peak=0.75)
        print(name)
