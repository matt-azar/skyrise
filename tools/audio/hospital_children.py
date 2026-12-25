#!/usr/bin/env python3
"""Makes the sounds of the hospital's children's ward: tools/audio/hospital_children.py"""
from synth import *

P = "hospital_children_"


def reed(pitch, seconds, buzz=6):
    """A small tin or rubber reed."""
    t = times(seconds)
    phase = 2 * np.pi * np.cumsum(pitch[: len(t)] if not np.isscalar(pitch) else np.full(len(t), pitch)) / RATE
    return sum(np.sin(phase * k) / k ** 0.9 for k in range(1, buzz + 1))


def squeak():
    up = shape(reed(slide(900, 1750, 0.11, 0.6), 0.11, 4), 0.01, 0.03)
    down = shape(reed(slide(1500, 1050, 0.14, 0.8), 0.14, 4), 0.01, 0.06)
    air = band(noise(0.3), 1500, 6000) * 0.04
    return mix(0.42, (0, up, 0.8), (0.16, down, 0.6), (0, shape(air), 1))


def puff():
    return shape(band(noise(0.22), 120, 900), 0.02, 0.17) + decay(sine(slide(120, 70, 0.22), 0.22), 0.1) * 0.4


def thread():
    pull = band(noise(0.26), 2200, 7000) * np.linspace(0.2, 1, int(0.26 * RATE)) ** 2
    return mix(0.32, (0, shape(pull, 0.02, 0.05), 0.5), (0.02, decay(band(noise(0.05), 600, 2000), 0.02), 0.6))


def zip_():
    ticks = [(0.0 + i * 0.075, decay(band(noise(0.06), 1500 + i * 220, 6500), 0.03), 0.5) for i in range(9)]
    return mix(0.9, *ticks, (0.0, shape(band(noise(0.75), 2500, 7000), 0.1, 0.2), 0.12))


def snip():
    blade = lambda f: ring(f, METAL, 0.12)
    return mix(0.3, (0, band(noise(0.06), 3000, 9000) * np.linspace(0.1, 0.5, int(0.06 * RATE)), 0.6), (0.06, decay(noise(0.02), 0.008), 0.8), (0.06, blade(3100), 0.25))


def ratchet():
    return mix(0.42, *[(0.02 + i * 0.055, decay(band(noise(0.04), 1600, 7000), 0.012) + ring(1900 + 60 * i, METAL, 0.04) * 0.25, 0.8) for i in range(6)])


def quack():
    one = lambda s: shape(band(reed(slide(420, 300, s, 0.5), s, 12), 700, 3200), 0.008, 0.05)
    return mix(0.62, (0, one(0.17), 0.9), (0.24, one(0.24), 0.8))


def tin_step():
    return mix(0.12, (0, ring(1500, METAL, 0.1), 0.4), (0, decay(noise(0.02), 0.01), 0.5))


def slap():
    wet = band(noise(0.2), 250, 2200) * np.exp(-times(0.2) * 26)
    return mix(0.3, (0, wet, 0.9), (0.05, shape(band(noise(0.2), 900, 4500), 0.03, 0.14), 0.15))


def dip():
    bubbles = [(0.2 + 0.055 * i + dice.uniform(0, 0.03), decay(sine(slide(500 + dice.uniform(0, 700), 1100 + dice.uniform(0, 900), 0.06), 0.06), 0.04), dice.uniform(0.2, 0.5)) for i in range(14)]
    return mix(1.2, (0, shape(band(noise(0.35), 300, 2500), 0.03, 0.28), 0.5), *bubbles)


def knock():
    return mix(0.35, (0, ring(720, WOOD, 0.12), 0.8), (0.14, ring(720, WOOD, 0.12), 0.7))


def tock():
    return ring(980, WOOD, 0.14)


def dab():
    return mix(0.2, (0, shape(band(noise(0.08), 300, 1600), 0.01, 0.06), 0.7), (0.06, decay(sine(slide(300, 520, 0.07), 0.07), 0.04), 0.4))


def hoot():
    f = np.concatenate([slide(330, 370, 0.12), slide(370, 300, 0.4)])
    soft = lambda x: shape(x, 0.05, 0.12)
    h = soft(sine(f, 0.5) + 0.25 * sine(f * 2, 0.5) + band(noise(0.5), 300, 900) * 0.12)
    return room(mix(1.2, (0, h[: int(0.22 * RATE)] * np.linspace(1, 0, int(0.22 * RATE)), 0.6), (0.34, h, 0.9)), 0.5, 0.2)


def swish():
    return shape(band(noise(0.2), 1200, 5200), 0.08, 0.11)


def pen():
    out = silence(0.3)
    for i in range(3):
        n = band(noise(0.08), 2600, 7000) * np.hanning(int(0.08 * RATE))
        out[int(i * 0.09 * RATE):int(i * 0.09 * RATE) + len(n)] += n
    return out


def tape():
    return mix(0.09, (0, decay(band(noise(0.05), 2000, 8000), 0.015), 0.6), (0, ring(2600, METAL, 0.05), 0.2))


def cloth():
    return shape(band(noise(0.4), 250, 2600), 0.12, 0.26) * (1 + 0.5 * np.sin(times(0.4) * 60))


def woof():
    f = slide(260, 130, 0.2, 0.6)
    return mix(0.5, (0, shape(band(reed(f, 0.2, 10), 150, 1300) + band(noise(0.2), 200, 1200) * 0.4, 0.01, 0.09), 0.8), (0.2, shape(band(noise(0.25), 200, 900), 0.1, 0.12), 0.12))


def giggle():
    return mix(0.8, *[(i * 0.115, shape(sine(slide(780 + 90 * (i % 3), 980 + 60 * (i % 2), 0.08), 0.08) + 0.3 * sine(slide(1560, 1960, 0.08), 0.08), 0.01, 0.03), 0.6 - 0.06 * i) for i in range(6)])


def growl():
    """The tipping voice box of an old bear."""
    f = np.concatenate([slide(150, 215, 0.25), slide(215, 140, 0.5)])
    return shape(band(reed(f, 0.75, 14) * (1 + 0.3 * np.sin(times(0.75) * 170)), 180, 1800), 0.05, 0.2)


def hop():
    return shape(sine(slide(280, 720, 0.16, 0.7), 0.16) + 0.2 * sine(slide(560, 1440, 0.16, 0.7), 0.16), 0.01, 0.08)


def done():
    bar = lambda f: ring(f, [(1, 1, 0.6), (3.93, 0.3, 0.14), (9.2, 0.12, 0.05)], 0.8)
    return room(mix(1.5, (0, bar(784), 0.6), (0.11, bar(988), 0.6), (0.22, bar(1175), 0.6), (0.36, bar(1568), 0.8)), 0.5, 0.15)


def tine():
    """Middle C, up two octaves, on a steel comb."""
    f = 1046.5
    return ring(f, [(1, 1, 1.5), (2.0, 0.12, 0.8), (6.27, 0.22, 0.16), (17.5, 0.06, 0.04)], 1.9) + mix(1.9, (0, decay(noise(0.01), 0.004), 0.12))


def creak():
    f = slide(170, 230, 0.3) + 12 * np.sin(times(0.3) * 90)
    return shape(band(np.sign(sine(f, 0.3)) * 0.5 + noise(0.3) * 0.2, 250, 1600), 0.09, 0.14)


def honk():
    f = np.concatenate([slide(330, 460, 0.05), slide(460, 400, 0.25)])
    return room(shape(band(reed(f, 0.3, 14), 500, 2600), 0.012, 0.08), 0.35, 0.12)


def whistle():
    """Two wooden pipes."""
    pipe = lambda s: shape(sine(622, s) + sine(784, s) * 0.8 + band(noise(s), 600, 2400) * 0.16, 0.03, 0.08)
    return room(mix(1.0, (0, pipe(0.22), 0.6), (0.3, pipe(0.5), 0.7)), 0.4, 0.12)


def rail():
    return mix(0.1, (0, ring(1250, WOOD, 0.08), 0.6), (0.035, ring(1100, WOOD, 0.06), 0.5))


def block():
    return mix(0.2, (0, ring(640, WOOD, 0.16), 0.9), (0, decay(band(noise(0.03), 500, 3000), 0.015), 0.4))


def tumble():
    return mix(1.1, *[(0.02 + 0.055 * i + dice.uniform(0, 0.03), ring(dice.uniform(480, 900), WOOD, 0.15), 0.9 * 0.93 ** i) for i in range(15)])


def plip():
    return decay(sine(slide(700, 1500, 0.07), 0.07), 0.05)


def shake():
    return mix(0.45, *[(0.02 + 0.13 * i, shape(band(noise(0.1), 3000, 9000), 0.03, 0.05), 0.5) for i in range(3)])


def rattle():
    return mix(0.4, *[(dice.uniform(0, 0.25), ring(dice.uniform(1800, 3200), GLASS, 0.1), 0.35) for _ in range(6)], *[(dice.uniform(0, 0.25), decay(noise(0.02), 0.01), 0.3) for _ in range(6)])


def lick():
    return mix(0.2, (0, shape(band(noise(0.12), 700, 2600), 0.03, 0.08), 0.5), (0.1, decay(sine(slide(500, 900, 0.05), 0.05), 0.03), 0.4))


def scale():
    return mix(0.6, (0, ring(240, METAL, 0.5), 0.5), (0.02, decay(band(noise(0.08), 500, 3000), 0.03), 0.5), (0.12, ring(1700, METAL, 0.3), 0.08))


def rail_down():
    return mix(0.6, (0, shape(band(noise(0.35), 400, 2400), 0.05, 0.1), 0.25), (0.34, ring(430, METAL, 0.2), 0.7), (0.34, decay(noise(0.03), 0.012), 0.6))


LOUD = {"squeak": 0.6, "puff": 0.45, "pen": 0.3, "tine": 0.4, "rail": 0.35, "creak": 0.35, "tape": 0.4, "done": 0.5}
for name, make in {"squeak": squeak, "puff": puff, "thread": thread, "zip": zip_, "snip": snip, "ratchet": ratchet, "quack": quack, "tin_step": tin_step, "slap": slap,
                   "dip": dip, "knock": knock, "tock": tock, "dab": dab, "hoot": hoot, "swish": swish, "pen": pen, "tape": tape, "cloth": cloth, "woof": woof, "giggle": giggle,
                   "growl": growl, "hop": hop, "done": done, "tine": tine, "creak": creak, "honk": honk, "whistle": whistle, "rail": rail, "block": block, "tumble": tumble,
                   "plip": plip, "shake": shake, "rattle": rattle, "lick": lick, "scale": scale, "rail_down": rail_down}.items():
    save(P + name, make(), LOUD.get(name, 0.5))
save(P + "squeak_far", band(squeak(), 500, 1700), 0.3)
