#!/usr/bin/env python3
"""Makes the sounds of the Merrow House's bedrooms, sewing room and linen closet.
Run it once; name sounds to make only those again.
"""
import sys

from synth import *


def haunted_sleep_strike():
    """One slow stroke of a mantel clock's gong."""
    gong = ring(262, [(1, 1, 3.2), (2.01, 0.55, 2.2), (2.76, 0.4, 1.4), (5.4, 0.2, 0.5), (8.9, 0.08, 0.2)], 3.6, 0.002)
    return room(mix(3.8, (0, ring(900, WOOD, 0.05), 0.25), (0.01, gong, 0.8)), 0.6, 0.25)


def loop_haunted_sleep_tick():
    """A tick and a tock, unhurried."""
    tick = mix(0.2, (0, ring(1750, WOOD, 0.06), 0.6), (0.006, ring(3100, METAL, 0.05), 0.2))
    tock = mix(0.2, (0, ring(1300, WOOD, 0.07), 0.6), (0.006, ring(2500, METAL, 0.05), 0.15))
    return mix(2.0, (0.1, tick, 1), (1.1, tock, 0.9))


def haunted_sleep_wind():
    return mix(1.6, *[(i * 0.075 + (0.35 if i > 8 else 0), ring(dice.uniform(1500, 1700), METAL, 0.05) + decay(band(noise(0.05), 1500, 6000), 0.02), 0.6) for i in range(16)])


def haunted_sleep_hands():
    return mix(0.12, (0, ring(2300, METAL, 0.05), 0.5), (0.02, decay(band(noise(0.05), 2000, 7000), 0.02), 0.4))


def haunted_sleep_sigh():
    t = times(2.4)
    air = band(noise(2.4), 350, 1900) * np.minimum(t / 0.5, 1) * np.exp(-np.maximum(t - 0.6, 0) * 2.2)
    voice = sum(sine(slide(p * 1.06, p * 0.82, 2.4), 2.4) for p in (228, 458, 690)) * 0.06 * np.minimum(t / 0.5, 1) * np.exp(-np.maximum(t - 0.5, 0) * 3)
    return room(air + voice, 1.4, 0.4)


def loop_haunted_sleep_breath():
    """Asleep: in, a wait, out."""
    t = times(5.0)
    into = np.clip(np.sin(np.pi * np.clip(t / 1.7, 0, 1)), 0, 1) ** 1.4
    out = np.clip(np.sin(np.pi * np.clip((t - 2.1) / 2.2, 0, 1)), 0, 1) ** 1.2
    return band(noise(5.0), 500, 2300) * into * 0.5 + band(noise(5.0), 260, 1300) * out


def haunted_sleep_knob():
    """A brass knob, turned slowly by somebody who would rather not be heard."""
    f = 420 + 160 * np.sin(np.linspace(0, 4, int(1.5 * RATE))) + 40 * band(noise(1.5), high=9) * 6
    squeak = shape(np.sign(sine(f, 1.5)) * 0.05 + band(noise(1.5), 700, 2600) * 0.12, 0.2, 0.3)
    return room(mix(2.0, (0, ring(700, METAL, 0.08), 0.3), (0.05, squeak, 1), (1.55, ring(480, METAL, 0.12), 0.6), (1.58, ring(200, WOOD, 0.1), 0.5)), 0.5, 0.2)


def haunted_sleep_step():
    """A heel on old boards behind a door, and the board's opinion of it."""
    creak = shape(band(np.sign(sine(slide(150, 105, 0.35), 0.35)) * (0.5 + 0.5 * band(noise(0.35), high=40) * 8), 250, 1300), 0.05, 0.2)
    return room(band(mix(0.8, (0, decay(sine(slide(95, 52, 0.16), 0.16), 0.1), 1), (0, ring(210, WOOD, 0.12), 0.6), (0.12, creak, 0.12)), high=900), 0.9, 0.35)


def haunted_sleep_creak():
    """A rocking chair: there."""
    n = 0.75
    x = np.sign(sine(slide(210, 140, n, 0.6), n)) * np.clip(band(noise(n), high=55) * 9, 0, 1)
    return room(mix(0.95, (0, shape(band(x, 300, 2400), 0.08, 0.3), 0.6), (0.5, ring(150, WOOD, 0.15), 0.5)), 0.4, 0.2)


def loop_haunted_sleep_treadle():
    """A sewing machine worked by foot: needle, belt and treadle."""
    beat = 0.125
    parts = []
    for i in range(16):
        parts += [(i * beat, ring(1900, METAL, 0.05), 0.35), (i * beat + 0.03, ring(520, WOOD, 0.05), 0.5), (i * beat + 0.07, decay(band(noise(0.04), 1500, 5000), 0.02), 0.3)]
    for i in range(4):
        parts.append((i * 0.5 + 0.02, ring(120, WOOD, 0.14), 0.9))
    whole = mix(2.0, *parts)
    return whole + band(noise(2.0), 200, 700) * 0.05


def loop_haunted_sleep_wheel():
    """A spinning wheel with one dry spoke."""
    t = times(3.0)
    hum = band(noise(3.0), 160, 520) * (0.6 + 0.3 * np.sin(2 * np.pi * t * (4 / 3)))
    return seamless(hum + mix(3.0, *[(i * 0.75 + 0.1, shape(band(np.sign(sine(slide(520, 610, 0.12), 0.12)), 400, 2500), 0.03, 0.05), 0.12) for i in range(4)]), 0.01)


def haunted_sleep_thread():
    """A long thread drawn through cloth."""
    t = times(1.1)
    return shape(band(noise(1.1), 1800, 7500) * (0.35 + 0.65 * np.abs(np.sin(t * 9)) ** 3), 0.08, 0.3)


def haunted_sleep_needle():
    return mix(0.3, (0, ring(3400, GLASS, 0.1), 0.4), (0.03, shape(band(noise(0.2), 2500, 8000), 0.03, 0.1), 0.35))


def haunted_sleep_prick():
    """A small sharp pain, and a hundred years."""
    t = times(4.0)
    rush = band(noise(4.0), 200, 1800) * np.clip(t / 2.4, 0, 1) ** 2 * np.clip((3.0 - t) / 0.4, 0, 1)
    return room(mix(4.4, (0, ring(2900, GLASS, 0.3), 0.5), (0.2, rush, 0.6), (3.0, ring(196, BELL, 1.3), 0.4)), 1.2, 0.4)


def haunted_sleep_buttons():
    return mix(0.7, *[(dice.uniform(0, 0.45), ring(dice.uniform(1800, 4200), WOOD, 0.05), dice.uniform(0.2, 0.6)) for _ in range(26)])


def haunted_sleep_shears():
    cut = shape(band(noise(0.22), 2000, 9000), 0.05, 0.06)
    return mix(0.8, (0, cut, 0.6), (0.2, ring(2600, METAL, 0.12), 0.35), (0.4, cut, 0.6), (0.6, ring(2700, METAL, 0.12), 0.4))


def haunted_sleep_tape():
    return mix(0.9, (0, shape(band(noise(0.7), 1200, 5200) * (0.5 + 0.5 * np.sin(times(0.7) * 60)), 0.05, 0.2), 0.5), (0.7, ring(1500, METAL, 0.1), 0.3))


def haunted_sleep_moths():
    """Many small soft wings at once."""
    out = silence(2.2)
    for _ in range(9):
        rate, start, long = dice.uniform(16, 27), dice.uniform(0, 0.7), dice.uniform(0.7, 1.4)
        t = times(long)
        out = out + mix(2.2, (start, shape(band(noise(long), 500, 3200) * np.clip(np.sin(2 * np.pi * rate * t), 0, 1) ** 2, 0.1, 0.4), 0.4))
    return out


def haunted_sleep_chirp():
    """A canary, from some way back."""
    x = mix(1.3, *[(i * 0.11, shape(sine(slide(3300 + 300 * (i % 3), 4100, 0.08, 0.7), 0.08), 0.01, 0.03), 0.6 - 0.05 * i) for i in range(9)])
    return room(band(x, 1500, 5200), 1.8, 0.8)


def haunted_sleep_dip():
    """A mattress takes the weight of somebody careful."""
    springs = [(dice.uniform(0.05, 0.5), decay(sine(slide(p, p * 0.8, 0.25), 0.25), 0.2), 0.1) for p in dice.uniform(240, 700, 9)]
    return mix(1.2, (0, shape(band(noise(0.8), 150, 1200), 0.2, 0.4), 0.5), (0.1, decay(sine(60, 0.4), 0.3, 0.05), 0.5), *springs)


def haunted_sleep_crackle():
    """An old cylinder's needle going down."""
    pops = [(dice.uniform(0, 1.3), decay(band(noise(0.01), 1500, 8000), 0.004), dice.uniform(0.2, 0.9)) for _ in range(34)]
    return mix(1.4, (0, ring(260, WOOD, 0.1), 0.6), (0.05, shape(band(noise(1.3), 1200, 5000), 0.1, 0.3), 0.12), *pops)


def loop_haunted_sleep_cylinder():
    pops = [(dice.uniform(0, 2.95), decay(band(noise(0.01), 1500, 8000), 0.004), dice.uniform(0.1, 0.7)) for _ in range(46)]
    thump = [(i * 0.75, decay(band(noise(0.12), 60, 300), 0.08), 0.5) for i in range(4)]
    return mix(3.0, (0, band(noise(3.0), 1500, 5000), 0.1), *pops, *thump)


def main():
    wanted = sys.argv[1:]
    for name, made in list(globals().items()):
        if callable(made) and getattr(made, "__module__", "") == "__main__" and "haunted_sleep_" in name and (not wanted or name in wanted):
            save(name, made(), 0.7)
            print("made", name)


if __name__ == "__main__":
    main()
