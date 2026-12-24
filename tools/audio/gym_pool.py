#!/usr/bin/env python3
"""Makes the sounds of the club's pool into art/sounds/gym_pool_*.ogg and loop_gym_pool_*.ogg.

  tools/audio/gym_pool.py [NAME ...]
"""
import sys

import numpy as np

from synth import *

RATE = 44100


def drops(seconds, count, low=500, high=2600, when=None):
    """Many small bubbles: each a short sine that slides up."""
    out = silence(seconds + 0.3)
    for i in range(count):
        start = when(i) if when else dice.uniform(0, seconds)
        f = np.exp(dice.uniform(np.log(low), np.log(high)))
        long = dice.uniform(0.02, 0.09) * (900 / f) ** 0.3
        x = decay(sine(slide(f, f * dice.uniform(1.15, 1.9), long), long), long, 0.003)
        j = int(start * RATE)
        x = x[: len(out) - j]
        out[j:j + len(x)] += x * dice.uniform(0.2, 1)
    return out


def wash(seconds, low, high, attack, fade):
    t = times(seconds)
    env = np.minimum(t / attack, 1) * np.exp(-np.maximum(t - attack, 0) / fade)
    slow = 1 + 0.4 * band(noise(seconds), high=9) / 0.02
    return band(noise(seconds), low, high) * env * np.clip(slow, 0.3, 2)


def splash_big():
    thump = decay(sine(slide(140, 45, 0.5, 0.4), 0.5), 0.35)
    x = mix(2.8, (0, thump, 0.9), (0.0, wash(0.5, 300, 5000, 0.004, 0.10), 1.6), (0.09, wash(1.6, 700, 7500, 0.12, 0.35), 0.9),
            (0.55, wash(1.4, 1500, 8000, 0.10, 0.30), 0.5), (0.1, drops(1.6, 90, 250, 1800, lambda i: dice.exponential(0.45)), 0.22))
    return room(x, 1.8, 0.3, 5000)


def splash_small():
    x = mix(1.5, (0, wash(0.4, 500, 6000, 0.004, 0.07), 1.2), (0.05, wash(0.9, 1200, 8000, 0.06, 0.18), 0.6),
            (0.03, drops(0.9, 40, 350, 2200, lambda i: dice.exponential(0.22)), 0.25))
    return room(x, 1.4, 0.25, 5000)


def splash_plop():
    x = mix(0.9, (0, decay(sine(slide(320, 900, 0.09, 0.7), 0.09), 0.09), 0.9), (0.0, wash(0.2, 900, 7000, 0.002, 0.03), 0.5), (0.04, drops(0.4, 9, 500, 2000), 0.3))
    return room(x, 1.1, 0.22, 5000)


def wade():
    return room(mix(0.9, (0, wash(0.8, 350, 3800, 0.16, 0.16), 1.0), (0.1, drops(0.5, 18, 350, 1500), 0.22)), 1.0, 0.18, 4000)


def stroke():
    x = mix(1.2, (0, wash(0.3, 600, 6500, 0.006, 0.05), 0.8), (0.12, wash(0.9, 280, 2600, 0.20, 0.17), 1.0), (0.2, drops(0.7, 26, 300, 1700), 0.2))
    return room(x, 1.1, 0.18, 4500)


def kick():
    return mix(0.9, (0, wash(0.8, 60, 700, 0.12, 0.16), 1.0), (0.1, drops(0.5, 14, 180, 700), 0.16))


def breath(deep):
    out = band(noise(0.32), 900, 5200) * np.linspace(1, 0.1, int(0.32 * RATE)) ** 1.5 # Water blown out
    long = 1.0 if deep else 0.55
    t = times(long)
    pull = noise(long)
    pull = band(pull, 700, 2600) + 0.55 * band(pull, 2600, 6500)
    pull *= np.sin(np.pi * np.clip(t / long, 0, 1)) ** 0.7 * (0.5 + 0.5 * t / long)
    parts = [(0, shape(out, 0.004, 0.05), 0.9), (0.30, pull, 1.0)]
    if deep:
        parts += [(1.45, shape(band(noise(0.6), 400, 2200), 0.1, 0.4), 0.5), (2.1, pull[: int(0.7 * RATE)] * shape(np.ones(int(0.7 * RATE)), 0.1, 0.2), 0.6)]
    return mix(3.0 if deep else 1.1, *parts)


def under():
    n = 14
    hum = 0.5 * sine(47, n) + 0.3 * sine(94.3, n) + 0.12 * sine(141, n)
    rumble = band(noise(n), 30, 160) * 2.2
    slow = 1 + 0.35 * np.sin(2 * np.pi * times(n) / 7)
    glug = band(drops(n - 0.3, 46, 140, 520), high=700)
    glug = np.concatenate([glug, silence(n)])[: n * RATE]
    return seamless(hum * 0.25 + rumble * slow + glug * 0.5, 2.0)


def pad():
    return room(mix(0.4, (0, ring(190, WOOD, 0.3), 1), (0, wash(0.1, 800, 6000, 0.002, 0.02), 0.4), (0.03, ring(1900, METAL, 0.2), 0.12)), 0.9, 0.2)


def lapwing():
    """Pee-wit: the club's bird, far up under the ceiling."""
    def call(at, high):
        a = decay(sine(np.concatenate([slide(1500, 2100, 0.20, 0.6), slide(2100, 1750, 0.10)]), 0.30), 0.55, 0.03)
        c = decay(sine(np.concatenate([slide(1650, 3300 * high, 0.16, 1.6), slide(3300 * high, 2500, 0.10)]), 0.26), 0.35, 0.02)
        return [(at, a, 0.55), (at + 0.33, c, 0.8), (at, band(noise(0.3), 1800, 3400) * 0.1, 0.3)]
    return room(mix(3.4, *call(0, 1.0), *call(1.0, 1.06), *[(1.9, call(0, 0.95)[0][1], 0.35), (2.23, call(0, 0.95)[1][1], 0.5)]), 2.4, 0.55, 6000)


def board(hard):
    f = 21 if hard else 25
    n = 1.5 if hard else 0.9
    t = times(n)
    flap = np.sin(2 * np.pi * f * t * (1 - 0.06 * t)) * np.exp(-t * (3.2 if hard else 5))
    x = np.tanh(flap * 4) * band(noise(n), 90, 900) * 1.4 + flap * 0.3 * sine(112, n)
    x += np.concatenate([ring(150, WOOD, 0.4) * 1.3, silence(n)])[: len(x)]
    rattle = np.maximum(flap, 0) ** 6 * ring(2100, METAL, n) * 0
    return room(x + rattle, 1.3, 0.2)


def beep():
    return room(shape(np.tanh(2 * sine(880, 0.55)), 0.004, 0.02), 1.4, 0.25)


def whistle():
    n = 0.95
    t = times(n)
    trill = 1 + 0.030 * np.sign(np.sin(2 * np.pi * 34 * t)) * np.minimum(t * 8, 1)
    x = np.sin(2 * np.pi * np.cumsum(2850 * trill) / RATE) * (0.75 + 0.25 * np.sin(2 * np.pi * 34 * t)) + band(noise(n), 2200, 7000) * 0.16
    x += 0.35 * np.sin(2 * np.pi * np.cumsum(3240 * trill) / RATE)
    return room(shape(x, 0.02, 0.05), 1.9, 0.35, 7000)


def siren():
    n = 1.8
    t = times(n)
    f = 620 + 480 * np.abs(np.sin(np.pi * t / 0.9))
    x = band(np.tanh(3 * sine(f, n)), 500, 3600)
    return room(shape(x, 0.05, 0.1), 1.6, 0.3)


def click():
    return mix(0.2, (0, ring(700, WOOD, 0.1), 1), (0.012, ring(2300, METAL, 0.1), 0.35))


def thunk():
    return room(mix(0.6, (0, ring(95, WOOD, 0.4), 1), (0, ring(420, METAL, 0.4), 0.35), (0.05, ring(700, METAL, 0.3), 0.2)), 0.7, 0.2)


def valve():
    n = 1.5
    squeak = sum(decay(sine(slide(f, f * 1.12, 0.16), 0.16), 0.2, 0.03) * a for f, a in ((820, 0.4), (1270, 0.25)))
    hiss = shape(band(noise(n), 1500, 8000), 0.5, 0.7)
    return room(mix(1.7, (0, squeak, 0.6), (0.3, squeak, 0.5), (0.6, squeak, 0.45), (0.1, hiss, 0.4)), 0.8, 0.25)


def rush():
    n = 5.0
    t = times(n)
    env = np.minimum(t / 0.6, 1) * np.minimum((n - t) / 1.6, 1)
    x = band(noise(n), 120, 1800) * env * 1.3 + band(noise(n), 1800, 6000) * env * 0.35
    glug = np.concatenate([drops(n - 0.4, 90, 150, 700), silence(1)])[: len(x)]
    return room(x + glug * 0.35 * env, 0.9, 0.25)


def crank():
    x = silence(1.3)
    parts = [(i * 0.105, ring(1100 + 40 * (i % 3), METAL, 0.12), 0.6) for i in range(12)] + [(i * 0.105, ring(260, WOOD, 0.08), 0.8) for i in range(12)]
    return room(mix(1.5, (0, x, 1), *parts), 1.0, 0.2)


def flip():
    return room(mix(0.25, (0, band(noise(0.05), 900, 7000) * np.linspace(1, 0, int(0.05 * RATE)) ** 2, 0.7), (0.035, ring(520, WOOD, 0.12), 1)), 0.9, 0.18)


def tick():
    return ring(1500, WOOD, 0.06)


def clink():
    return ring(1750, GLASS, 0.5)


def drop():
    return mix(0.25, (0, decay(sine(slide(700, 1500, 0.06), 0.06), 0.06), 1))


def chime():
    return room(mix(2.0, (0, ring(660, BELL, 1.4), 0.6), (0.22, ring(880, BELL, 1.4), 0.6)), 1.5, 0.3)


def towel():
    n = 0.9
    t = times(n)
    return band(noise(n), 500, 5000) * np.abs(np.sin(2 * np.pi * 2.6 * t)) ** 1.5 * shape(np.ones(len(t)), 0.05, 0.2)


def quack():
    n = 0.22
    f = np.concatenate([slide(1250, 1900, 0.07), slide(1900, 1050, 0.15)])
    x = np.tanh(2.5 * sine(f, n)) * 0.6 + band(noise(n), 1500, 5000) * 0.25
    return shape(x, 0.01, 0.06)


def pump():
    n = 9
    t = times(n)
    x = 0.8 * sine(58.7, n) + 0.55 * sine(117.4, n) + 0.3 * sine(234.6, n) + 0.12 * sine(469, n)
    x *= 1 + 0.10 * np.sin(2 * np.pi * 9.1 * t)
    return seamless(x * 0.4 + band(noise(n), 200, 1500) * 0.45 + band(noise(n), 2500, 6000) * 0.08, 1.5)


def boiler():
    n = 10
    roar = band(noise(n), 60, 420) * (1 + 0.5 * band(noise(n), high=5) / 0.015 * 0.4)
    ticks = mix(n, *[(dice.uniform(0, n - 0.3), ring(dice.uniform(1300, 2400), METAL, 0.15), dice.uniform(0.02, 0.09)) for _ in range(14)])
    return seamless(roar * 1.6 + 0.12 * sine(100, n) + ticks, 1.5)


def hydrophone():
    n = 16
    x = band(noise(n), 40, 260) * 1.2 + 0.08 * sine(58.7, n)
    clicks = band(np.concatenate([drops(n - 0.3, 120, 300, 1400), silence(1)])[: n * RATE], 150, 1800)
    creak = mix(n, *[(dice.uniform(0, n - 1.2), decay(sine(slide(190, dice.uniform(120, 260), 1.0), 1.0), 1.0, 0.2), 0.16) for _ in range(5)])
    return band(seamless(x + clicks * 0.4 + creak, 2.0), 60, 2400)


def jets():
    n = 9
    t = times(n)
    swell = 0.6 + 0.4 * np.sin(2 * np.pi * t / 3.0)
    x = band(noise(n), 200, 2600) * swell + 0.3 * band(noise(n), 2600, 7000) * swell ** 2
    return seamless(x + np.concatenate([drops(n - 0.3, 150, 250, 1200), silence(1)])[: n * RATE] * 0.2, 1.5)


MADE = {
    "gym_pool_splash_big": splash_big, "gym_pool_splash_small": splash_small, "gym_pool_splash_plop": splash_plop,
    "gym_pool_wade": wade, "gym_pool_stroke_1": stroke, "gym_pool_stroke_2": stroke, "gym_pool_stroke_3": stroke, "gym_pool_kick": kick,
    "gym_pool_breath": lambda: breath(False), "gym_pool_breath_deep": lambda: breath(True), "loop_gym_pool_under": under,
    "gym_pool_pad": pad, "gym_pool_lapwing": lapwing, "gym_pool_board": lambda: board(False), "gym_pool_board_hard": lambda: board(True),
    "gym_pool_beep": beep, "gym_pool_whistle": whistle, "gym_pool_siren": siren, "gym_pool_click": click, "gym_pool_thunk": thunk,
    "gym_pool_valve": valve, "gym_pool_rush": rush, "gym_pool_crank": crank, "gym_pool_flip": flip, "gym_pool_tick": tick,
    "gym_pool_clink": clink, "gym_pool_drop": drop, "gym_pool_chime": chime, "gym_pool_towel": towel, "gym_pool_quack": quack,
    "loop_gym_pool_pump": pump, "loop_gym_pool_boiler": boiler, "loop_gym_pool_hydrophone": hydrophone, "loop_gym_pool_jets": jets,
}

if __name__ == "__main__":
    for name, make in MADE.items():
        if len(sys.argv) > 1 and name not in sys.argv[1:]:
            continue
        save(name, make())
