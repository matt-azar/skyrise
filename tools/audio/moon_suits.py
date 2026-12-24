#!/usr/bin/env python3
"""Makes the sounds of the moon base's suit room, airlock, helmet and works.

  tools/audio/moon_suits.py                    Make whatever is missing
  tools/audio/moon_suits.py moon_suits_brush   Make these again
"""
import sys

from synth import *


def breath(seconds, low, high, rise):
    n = int(seconds * RATE)
    x = band(noise(seconds), low, high) + 0.5 * band(noise(seconds), 260, 520)
    env = np.interp(np.linspace(0, 1, n), [0, rise, 0.75, 1], [0, 1, 0.55, 0]) ** 1.6
    return x[:n] * env


def moon_suits_breath_in_0(): return breath(1.25, 900, 2600, 0.55)
def moon_suits_breath_in_1(): return breath(1.1, 1000, 2900, 0.6)
def moon_suits_breath_out_0(): return breath(1.5, 380, 1300, 0.22)
def moon_suits_breath_out_1(): return breath(1.35, 420, 1500, 0.25)


def loop_moon_suits_fan():
    t = times(5.0)
    x = band(noise(5.0), 300, 1500) * 0.5 + 0.18 * np.sin(2 * np.pi * 236 * t) + 0.08 * np.sin(2 * np.pi * 472 * t + 1)
    return seamless(x * (1 + 0.05 * np.sin(2 * np.pi * 1.0 * t)))


def click(pitch, long=0.02): return mix(0.12, (0, decay(band(noise(0.04), 900, 6500), long), 1), (0, ring(pitch, METAL, 0.1), 0.35))


def moon_suits_click(): return mix(0.16, (0, click(1500, 0.008), 1), (0.03, click(1100, 0.008), 0.6))
def moon_suits_latch(): return mix(1.1, (0, decay(band(noise(0.35), 250, 1400), 0.2, 0.06), 0.45), (0.35, click(420, 0.03), 1), (0.37, ring(240, METAL, 0.4), 0.45), (0.62, click(560, 0.02), 0.9), (0.66, decay(band(noise(0.4), 2000, 8000), 0.3, 0.02), 0.3))


def moon_suits_squelch():
    return mix(0.5, (0, click(1200, 0.01), 0.8), (0.02, shape(band(noise(0.36), 700, 3200), 0.004, 0.02), 0.5), (0.40, shape(sine(2475, 0.09), 0.004, 0.01), 0.25))


def moon_suits_hiss():
    x = band(noise(3.4), 1500, 9000) * np.linspace(1, 0, int(3.4 * RATE)) ** 1.8 + band(noise(3.4), 200, 700) * 0.4 * np.linspace(1, 0, int(3.4 * RATE)) ** 1.2
    return shape(x, 0.05, 0.3)


def moon_suits_hatch():
    slide_ = shape(band(noise(1.0), 120, 900), 0.1, 0.1) * (1 + 0.4 * np.sin(2 * np.pi * 17 * times(1.0)))
    return room(mix(1.6, (0, click(300, 0.04), 0.7), (0.06, slide_, 0.5), (0.98, ring(92, METAL, 0.5), 1), (0.98, decay(band(noise(0.2), 80, 900), 0.1), 1)), 0.7, 0.2)


def moon_suits_buzz():
    t = times(0.5)
    return shape(band(np.sign(np.sin(2 * np.pi * 96 * t)), 150, 1800), 0.01, 0.03)


def moon_suits_brush(): return mix(1.1, *[(0.27 * i, shape(band(noise(0.22), 1800, 7500), 0.05, 0.12), 0.7 + 0.3 * (i % 2)) for i in range(4)])
def moon_suits_bag(): return mix(0.4, (0, decay(band(noise(0.2), 120, 900), 0.09), 1), (0.01, decay(band(noise(0.25), 2500, 8000), 0.12), 0.35), (0, decay(sine(slide(120, 70, 0.2), 0.2), 0.1), 0.6))
def moon_suits_wood(): return ring(310, WOOD, 0.4)
def moon_suits_chalk(): return mix(0.5, *[(0.13 * i, shape(band(noise(0.08), 2200, 6500), 0.01, 0.02), 1 - 0.2 * i) for i in range(3)])
def moon_suits_spring(): return mix(0.9, *[(0.01 * k, decay(sine(180 * k + 6 * np.sin(times(0.9) * 40), 0.9), 0.5) / k, 0.6) for k in (1, 2, 3)], (0, click(260, 0.03), 0.8))
def moon_suits_bell(): return ring(880, BELL, 1.6)
def moon_suits_creak(): return mix(0.9, *[(0.02 + 0.045 * i + 0.01 * dice.random(), decay(band(noise(0.03), 500 + 40 * i, 2200), 0.01), 0.5 + 0.5 * dice.random()) for i in range(15)])


# The works

def moon_suits_breaker(): return room(mix(0.4, (0, click(330, 0.03), 1), (0.012, ring(150, METAL, 0.25), 0.7), (0, decay(sine(slide(160, 80, 0.12), 0.12), 0.07), 0.7)), 0.4, 0.15)
def moon_suits_knife(): return room(mix(1.0, (0, decay(band(noise(0.3), 600, 3000), 0.12, 0.05), 0.4), (0.14, ring(120, METAL, 0.6), 1), (0.14, decay(band(noise(0.1), 200, 5000), 0.04), 1), (0.17, decay(np.sign(sine(120, 0.4)) * noise(0.4), 0.12), 0.35)), 0.7, 0.25)
def moon_suits_valve(): return mix(0.8, *[(0.09 * i, decay(band(noise(0.08), 900 + 130 * i, 3600), 0.03, 0.01), 0.7) for i in range(7)], (0.1, shape(band(noise(0.6), 3000, 9000), 0.2, 0.2), 0.12))
def moon_suits_stroke(): return mix(0.95, (0, decay(band(noise(0.5), 300, 1500), 0.4, 0.12), 0.7), (0.0, click(420, 0.02), 0.5), (0.45, decay(band(noise(0.35), 200, 900), 0.25, 0.04), 0.9), (0.72, ring(190, METAL, 0.2), 0.5))
def moon_suits_down():
    f = slide(172, 22, 3.2, 0.6)
    x = sine(f, 3.2) * 0.6 + sine(f * 2.01, 3.2) * 0.3 + band(noise(3.2), 200, 900) * np.linspace(1, 0, int(3.2 * RATE)) ** 1.5 * 0.7
    return shape(x * np.linspace(1, 0.05, len(x)), 0.02, 0.4)


def moon_suits_catch():
    f = slide(30, 172, 2.6, 0.7)
    x = (sine(f, 2.6) * 0.6 + sine(f * 2.01, 2.6) * 0.3) * np.linspace(0.3, 1, int(2.6 * RATE))
    return shape(mix(2.8, (0, click(300, 0.03), 1), *[(0.16 * i, decay(band(noise(0.1), 90, 700), 0.06), 1.1 - 0.1 * i) for i in range(6)], (0.2, x[:int(2.4 * RATE)], 0.7)), 0.005, 0.6)


def moon_suits_stall(): return shape(mix(1.2, (0, click(300, 0.03), 1), *[(0.17 * i, decay(band(noise(0.1), 80, 500), 0.06), 0.9 - 0.18 * i) for i in range(5)]), 0.005, 0.1)
def moon_suits_relay(): return mix(0.5, *[(0.07 * i + 0.02 * dice.random(), click(700 + 90 * i, 0.008), 0.9 - 0.12 * i) for i in range(5)])


def loop_moon_suits_air():
    t = times(7.0)
    x = band(noise(7.0), 90, 620) * 0.9 + 0.16 * np.sin(2 * np.pi * 86 * t) + 0.09 * np.sin(2 * np.pi * 172 * t + 1) + 0.03 * np.sin(2 * np.pi * 258 * t)
    return seamless(x * (1 + 0.06 * np.sin(2 * np.pi * 3 * t)))


def loop_moon_suits_drip():
    drop = lambda f: decay(sine(slide(f, f * 1.9, 0.09, 0.5), 0.09), 0.05)
    return room(mix(6.0, *[(0.3 + 0.72 * i + 0.2 * dice.random(), drop(dice.uniform(420, 800)), dice.uniform(0.5, 1)) for i in range(7)]), 0.6, 0.3, tail=False)


def loop_moon_suits_tap():
    x = band(noise(4.0), 700, 5200) * 0.4
    for i in range(110):
        k, f = int(dice.uniform(0, 3.85) * RATE), dice.uniform(380, 1100)
        d = decay(sine(slide(f, f * 1.7, 0.06, 0.5), 0.06), 0.04)
        x[k:k + len(d)] += d * dice.uniform(0.2, 0.7)
    return seamless(x)


def moon_suits_sip(): return mix(1.2, (0, shape(band(noise(0.3), 1200, 5000), 0.1, 0.05), 0.4), *[(0.38 + 0.26 * i, decay(sine(slide(190, 330, 0.1), 0.1), 0.06), 1) for i in range(3)])
def moon_suits_cup(): return mix(0.3, (0, decay(band(noise(0.2), 900, 5000), 0.06), 1), (0.08, decay(band(noise(0.1), 500, 2600), 0.04), 0.7))
def moon_suits_cartridge(): return mix(0.8, (0, shape(band(noise(0.35), 300, 1800), 0.05, 0.05), 0.5), (0.36, ring(140, METAL, 0.3), 1), (0.36, decay(band(noise(0.1), 150, 1500), 0.05), 1), (0.52, click(520, 0.02), 0.6))
def moon_suits_tap_glass(): return mix(0.4, (0, ring(2100, GLASS, 0.2), 0.7), (0.13, ring(2050, GLASS, 0.2), 0.8))
def moon_suits_gear(): return mix(0.3, (0, ring(1500, METAL, 0.2), 0.7), (0, click(900, 0.01), 1))
def moon_suits_tick(): return decay(ring(2600, METAL, 0.06), 0.03)


def moon_suits_clair():
    """Au clair de la lune, by somebody long ago, on a music box."""
    def tine(note, seconds, loud):
        f, t = hertz(note), times(2.6)
        return shape(sum(np.sin(2 * np.pi * f * r * t) * a * np.exp(-t * d) for r, a, d in ((1, 1, 1.7), (3.01, 0.22, 4.5), (6.2, 0.12, 9))) * loud, 0.001, 0.4)
    a = [(0, 72, 1), (1, 72, 1), (2, 72, 1), (3, 74, 1), (4, 76, 2), (6, 74, 2), (8, 72, 1), (9, 76, 1), (10, 74, 1), (11, 74, 1), (12, 72, 4)]
    c = [(0, 74, 1), (1, 74, 1), (2, 74, 1), (3, 74, 1), (4, 69, 2), (6, 69, 2), (8, 74, 1), (9, 72, 1), (10, 71, 1), (11, 69, 1), (12, 67, 4)]
    low = {0: (60, 67, 64, 67, 55, 65, 59, 65, 60, 67, 59, 65, 60, 64, 67, 72), 1: (62, 66, 57, 66, 57, 60, 57, 64, 62, 66, 62, 66, 59, 62, 67, 62)}
    notes = []
    for k, (tune, under) in enumerate(((a, 0), (a, 0), (c, 1), (a, 0))):
        notes += [(16 * k + b_, n + 12, l, 0.9) for b_, n, l in tune]
        notes += [(16 * k + i, n, 1, 0.33) for i, n in enumerate(low[under])]
    beat, out = 0.46, silence(33.5)
    for b_, n, l, loud in notes:
        at, x = int((b_ * beat * (1 + 0.0022 * max(0, b_ - 44) ** 1.0) + 0.006 * dice.random()) * RATE), tine(n, l, loud)
        m = min(len(x), len(out) - at)
        out[at:at + m] += x[:m]
    return room(out, 0.7, 0.18, tail=False)


QUIET = {"moon_suits_buzz": 0.4, "moon_suits_click": 0.5, "moon_suits_tick": 0.4, "loop_moon_suits_fan": 0.4, "loop_moon_suits_air": 0.5}


def main():
    wanted = sys.argv[1:]
    for name in [name for name, made in globals().items() if name.startswith(("moon_suits_", "loop_moon_suits_")) and callable(made)]:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7))
            print("made", name)


if __name__ == "__main__":
    main()
