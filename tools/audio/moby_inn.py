#!/usr/bin/env python3
"""Makes the sounds of the Spouter-Inn.

  tools/audio/moby_inn.py                Make whatever is missing
  tools/audio/moby_inn.py moby_inn_snore Make these again
"""
import sys

from synth import *

WOOD = [(1, 1), (2.7, 0.5), (4.9, 0.22), (7.3, 0.1)]


_ring = ring


def ring(pitch, partials, seconds):
    """Partials here are only ratio and loudness. The high ones die first."""
    return _ring(pitch, [(ratio, loud, 1 / (1 + 0.4 * i)) for i, (ratio, loud) in enumerate(partials)], seconds)


def knock(pitch, seconds=0.12, bright=2500):
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    x = sum(a * np.sin(2 * np.pi * pitch * k * t + i) * np.exp(-t * 4.6 / (seconds / (1 + i * 0.6))) for i, (k, a) in enumerate(WOOD))
    return x * 0.6 + decay(band(noise(seconds), 200, bright), seconds * 0.25) * 0.8


def creaking(seconds, low, high, seed):
    """Stick and slip: a wooden joint under a slow load."""
    r = np.random.default_rng(seed)
    x, t = np.zeros(int(seconds * RATE)), 0.02
    while t < seconds - 0.08:
        part = t / seconds
        rate = low + (high - low) * np.sin(np.pi * part) * r.uniform(0.7, 1.2)
        click = decay(band(r.uniform(-1, 1, int(0.03 * RATE)), 260, 1900), 0.012)
        i = int(t * RATE)
        x[i:i + len(click)] += click * r.uniform(0.4, 1) * np.sin(np.pi * part) ** 0.5
        t += 1 / rate
    return band(x, 180, 2600) * 3


def moby_inn_plane():
    n = noise(0.75)
    ramp = np.concatenate([np.linspace(0.2, 1, int(0.12 * RATE)), np.ones(int(0.48 * RATE)), np.linspace(1, 0, int(0.15 * RATE))])[: len(n)]
    chatter = 1 + 0.35 * sine(slide(46, 70, 0.75), 0.75)[: len(n)]
    return room(shape((band(n, 700, 5200) * 0.8 + band(n, 120, 420) * 0.7) * chatter * ramp, 0.03, 0.1), 0.5, 0.15)


def moby_inn_knot():
    return room(mix(0.9, (0, knock(118, 0.25), 1.2), (0.0, decay(band(noise(0.2), 1500, 6000), 0.03), 0.6), (0.02, ring(1900, [(1, 1), (2.76, .5)], 0.25), 0.25), (0.16, knock(95, 0.2), 0.3)), 0.6, 0.2)


def moby_inn_wipe():
    x = band(noise(0.55), 900, 4500) * (0.6 + 0.4 * np.sin(np.linspace(0, 9, int(0.55 * RATE))))
    return shape(x, 0.12, 0.2) * 0.5


def moby_inn_whale():
    """The picture coming clear: a long low swell with a gale and something breathing in it."""
    s = 7.0
    t = times(s)
    swell = np.sin(np.pi * np.clip(t / s, 0, 1)) ** 1.6
    low = sum(sine(f * (1 + 0.004 * np.sin(t * 0.9 + k)), s) * a for k, (f, a) in enumerate(((49, 1), (73.5, .7), (98, .5), (147, .25), (196.5, .12), (233, .06))))
    gale = band(noise(s), 180, 900) * (0.5 + 0.5 * np.sin(t * 1.7) ** 2)
    blow = decay(band(noise(1.8), 300, 3200), 1.1, 0.08)
    return room(low * swell * 0.5 + gale * swell * 0.5 + mix(s, (4.3, blow, 0.55)), 2.4, 0.4, 3000)


def moby_inn_shutter():
    return room(mix(1.4, (0, knock(300, 0.08), 0.6), (0.08, creaking(0.9, 40, 110, 3), 0.7), (1.0, knock(150, 0.18), 1)), 0.5, 0.2)


def loop_moby_inn_roll():
    s = 2.0
    x = band(noise(s), 70, 380) * 1.5 + band(noise(s), 400, 1400) * 0.25
    turn = 1 + 0.35 * sine(7.5, s)
    for k in range(9):
        x += mix(s + 0.2, (0.1 + k * 0.2, knock(140, 0.06, 900), 0.5))[: len(x)]
    return seamless(x * turn, 0.3)


def pins(seed, count):
    r = np.random.default_rng(seed)
    hits = [(0.0, knock(330, 0.16, 4000), 1.0)]
    for _ in range(count):
        at = r.gamma(1.6, 0.11)
        hits.append((min(at, 1.1), knock(r.uniform(290, 560), r.uniform(0.07, 0.17), 4200), r.uniform(0.2, 0.9)))
    return room(mix(1.5, *hits), 0.6, 0.2)


def moby_inn_pins_0(): return pins(1, 5)
def moby_inn_pins_1(): return pins(2, 11)
def moby_inn_pins_2(): return pins(3, 18)


def moby_inn_snore():
    s, t = 4.2, times(4.2)
    inward = np.clip(np.sin(np.pi * t / 1.9), 0, 1) * (t < 1.9)
    outward = np.clip(np.sin(np.pi * (t - 2.2) / 1.7), 0, 1) * ((t > 2.2) & (t < 3.9))
    flutter = np.clip(sine(27 + 5 * np.sin(t * 2.4), s), 0, 1) ** 2
    x = band(noise(s), 90, 650) * flutter * inward * 2.2 + band(noise(s), 500, 1500) * inward * 0.12
    x += band(noise(s), 700, 2600) * outward * 0.30 + sine(slide(420, 260, s), s) * outward * 0.03
    return room(x, 0.7, 0.25, 1800)


def moby_inn_whistle():
    """"A long-drawn gurgling whistle of astonishment"."""
    s, t = 2.3, times(2.3)
    pitch = 1050 + 520 * np.sin(np.pi * np.clip(t / s, 0, 1)) ** 1.3 - 330 * np.clip(t - 1.5, 0, 1) + 38 * np.sin(2 * np.pi * 21 * t) * (0.4 + t / s)
    x = sine(pitch, s) * 0.5 + band(noise(s), 900, 2600) * 0.07
    gurgle = 0.72 + 0.28 * np.sin(2 * np.pi * (19 + 4 * np.sin(t * 3)) * t)
    return room(shape(x * gurgle, 0.18, 0.5), 0.6, 0.25)


def moby_inn_carve():
    return mix(0.6, (0, shape(band(noise(0.22), 1200, 6500), 0.05, 0.05) * np.linspace(0.3, 1, int(0.22 * RATE)), 0.7), (0.2, knock(700, 0.04, 6000), 0.5))


def moby_inn_scrape():
    x = band(noise(0.7), 1800, 9000) * (1 + 0.5 * sine(95, 0.7))
    return shape(x * np.linspace(1, 0.5, len(x)), 0.05, 0.2) * 0.4


def moby_inn_puff():
    draw = shape(band(noise(0.8), 500, 2300), 0.3, 0.15) * 0.5
    crackle = np.zeros(int(0.8 * RATE))
    for _ in range(14):
        i = dice.integers(int(0.15 * RATE), int(0.7 * RATE))
        c = decay(band(noise(0.02), 2500, 9000), 0.006)
        crackle[i:i + len(c)] += c[: len(crackle) - i] * dice.uniform(0.2, 0.7)
    return mix(2.4, (0, draw + crackle, 0.8), (1.1, shape(band(noise(1.1), 250, 1500), 0.08, 0.8), 0.5))


def moby_inn_coins():
    r = np.random.default_rng(4)
    return room(mix(1.4, *[(r.uniform(0, 0.75), ring(r.uniform(3100, 5200), [(1, 1), (1.52, .6), (2.31, .4)], r.uniform(0.12, 0.3)), r.uniform(0.2, 0.7)) for _ in range(17)]), 0.3, 0.12)


def loop_moby_inn_wind():
    """Euroclydon, about the corners of the house."""
    s = 16.0
    t = times(s)
    gust = 0.35 + 0.4 * np.clip(np.sin(2 * np.pi * t / s * 2 + 1) + 0.5 * np.sin(2 * np.pi * t / s * 5), 0, 2)
    base = band(noise(s), 90, 520) * gust
    howl = np.zeros(len(t))
    for f, seed in ((310, 1), (415, 2), (560, 3)):
        howl += band(band(noise(s), f * 0.93, f * 1.07), f * 0.95, f * 1.05) * np.clip(np.sin(2 * np.pi * t / s * (2 + seed) + seed), 0, 1) ** 2 * 2.2
    return seamless(base + howl * gust, 1.5)


def moby_inn_creak_0(): return room(creaking(1.1, 28, 90, 11), 0.5, 0.2)
def moby_inn_creak_1(): return room(creaking(0.8, 50, 130, 12), 0.5, 0.2)
def moby_inn_creak_2(): return room(creaking(1.5, 18, 60, 13), 0.5, 0.2)


def moby_inn_log():
    r = np.random.default_rng(5)
    sparks = [(0.12 + r.gamma(2, 0.16), decay(band(noise(0.04), 1500, 9000), r.uniform(0.004, 0.02)), r.uniform(0.2, 0.9)) for _ in range(45)]
    return room(mix(1.9, (0, knock(130, 0.2, 1500), 1.1), (0.09, knock(170, 0.15, 1500), 0.6), *sparks), 0.4, 0.15)


def moby_inn_blaze():
    s = 2.6
    x = band(noise(s), 120, 1400) * np.concatenate([np.linspace(0, 1, int(0.25 * RATE)), np.linspace(1, 0, int(s * RATE) - int(0.25 * RATE))])
    return mix(s, (0, x, 1), *[(dice.uniform(0.1, 2.2), decay(band(noise(0.03), 2000, 9000), 0.01), dice.uniform(0.2, 0.7)) for _ in range(40)])


def moby_inn_plate():
    return room(mix(0.7, (0, ring(1450, [(1, 1), (2.4, .5), (3.9, .3)], 0.3), 0.6), (0, decay(band(noise(0.05), 800, 5000), 0.02), 0.5), (0.1, ring(1580, [(1, 1), (2.4, .5)], 0.2), 0.25)), 0.3, 0.12)


def moby_inn_chew():
    return mix(1.0, *[(k * 0.24, shape(band(noise(0.13), 250, 1500), 0.03, 0.08), 0.8 - k * 0.12) for k in range(4)])


def moby_inn_tags():
    r = np.random.default_rng(8)
    return mix(1.1, (0, shape(band(noise(0.6), 200, 1300), 0.1, 0.4), 0.6), *[(r.uniform(0, 0.7), ring(r.uniform(2300, 4300), [(1, 1), (2.3, .3)], 0.08), r.uniform(0.1, 0.4)) for _ in range(26)])


def moby_inn_tick():
    return mix(0.2, (0, decay(band(noise(0.03), 900, 4500), 0.008), 0.6), (0, knock(620, 0.05, 3000), 0.5))


def moby_inn_strike():
    return room(ring(392, [(0.5, .4), (1, 1), (1.19, .35), (2.01, .5), (2.74, .3), (4.1, .15)], 2.6), 1.2, 0.3)


def moby_inn_latch():
    return room(mix(0.5, (0, ring(1250, [(1, 1), (2.7, .4)], 0.07), 0.6), (0.05, knock(240, 0.1), 0.9)), 0.4, 0.2)


def moby_inn_rattle():
    return room(mix(0.8, *[(k * 0.09, knock(180 + 30 * (k % 2), 0.09), 0.9 - k * 0.1) for k in range(5)]), 0.5, 0.25)


def moby_inn_splash():
    x = band(noise(1.2), 500, 5200) * (0.4 + 0.6 * np.abs(band(noise(1.2), high=14)) * 14)
    return shape(x, 0.03, 0.7)


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if name.startswith(("moby_inn_", "loop_moby_inn_")) and (name in wanted if wanted else not (OUT / f"{name}.ogg").exists()):
            save(name, make())
            print("made", name)
