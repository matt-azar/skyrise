#!/usr/bin/env python3
"""Makes the sounds of the Julius Caesar floor's street in art/sounds.

  tools/audio/rome_street.py          Make whatever is missing
  tools/audio/rome_street.py NAME     Make these again
"""
import sys

from synth import *


def burst(seconds, low, high, fade, attack=0.002):
    return decay(band(noise(seconds), low, high), fade, attack)


def rome_street_leather():
    """Leather put down on wood."""
    return mix(0.35, (0, burst(0.2, 90, 700, 0.09), 1.0), (0.05, burst(0.2, 400, 2600, 0.08, 0.02), 0.35), (0, ring(150, WOOD, 0.2), 0.4))


def rome_street_peel():
    """A sole coming away: a creak, and stitches giving one by one."""
    out = shape(band(noise(1.2), 300, 2200), 0.1, 0.3) * 0.16 * np.interp(times(1.2), [0, 0.6, 1.2], [0.4, 1, 0.3])
    for i in range(13):
        out = mix(1.2, (0, out, 1), (0.05 + i * 0.08 + dice.uniform(0, 0.03), burst(0.06, 500, 4500, dice.uniform(0.01, 0.04)), dice.uniform(0.4, 1)))
    return out


def rome_street_snip():
    """Shears through thick leather, three bites."""
    bite = lambda: mix(0.3, (0, shape(band(noise(0.22), 900, 5200), 0.05, 0.05), 0.5), (0.2, ring(2600, METAL, 0.1), 0.25), (0.19, burst(0.08, 300, 2500, 0.03), 0.8))
    return mix(1.0, (0, bite(), 1), (0.3, bite(), 0.9), (0.6, bite(), 1.1))


def rome_street_awl():
    return mix(0.25, (0, burst(0.08, 200, 1800, 0.03), 1), (0.012, ring(210, WOOD, 0.2), 0.7), (0.03, burst(0.1, 1500, 5000, 0.05, 0.02), 0.18))


def rome_street_thread():
    """Waxed thread pulled through two holes."""
    x = band(noise(0.4), 700, 4200) * np.interp(times(0.4), [0, 0.06, 0.25, 0.4], [0, 0.6, 1, 0])
    return x * (1 + 0.5 * np.sign(sine(slide(60, 160, 0.4), 0.4)))


def rome_street_pluck():
    """One gut string, D."""
    n = int(RATE / 293.66)
    line = band(noise(n / RATE + 0.001), None, 3800)[:n]
    out = np.zeros(int(1.3 * RATE))
    out[:n] = line
    for i in range(n, len(out)):
        out[i] = 0.4975 * (out[i - n] + out[i - n - 1 if i > n else 0])
    return room(shape(out, 0.001, 0.5), 0.5, 0.2)


def rome_street_hammer():
    return mix(0.4, (0, burst(0.05, 800, 6000, 0.012), 0.8), (0, ring(330, WOOD, 0.3), 1), (0, ring(1900, METAL, 0.35), 0.22), (0, burst(0.12, 60, 260, 0.06), 1))


def rome_street_tap():
    return mix(0.3, (0, ring(420, WOOD, 0.25), 1), (0, burst(0.05, 500, 4000, 0.015), 0.4))


def rome_street_clay():
    """Earthenware set down."""
    return mix(0.45, (0, ring(880, GLASS, 0.35), 0.5), (0, ring(510, WOOD, 0.3), 1), (0.045, ring(905, GLASS, 0.3), 0.2), (0, burst(0.04, 1000, 6000, 0.01), 0.4))


def bubbles(seconds, count, low, high, loud=1.0):
    out = silence(seconds)
    for _ in range(count):
        f, long = dice.uniform(low, high), dice.uniform(0.03, 0.09)
        out = mix(seconds, (0, out, 1), (dice.uniform(0, seconds - long - 0.02), decay(sine(slide(f, f * 1.7, long), long), long * 0.8, 0.005), dice.uniform(0.2, 1) * loud))
    return out


def rome_street_ladle():
    return bubbles(1.0, 26, 180, 600) + shape(band(noise(1.0), 200, 1400), 0.3, 0.4) * 0.12 + mix(1.0, (0.02, ring(700, METAL, 0.3), 0.12))


def rome_street_pour():
    x = shape(band(noise(0.95), 500, 3600), 0.08, 0.25) * 0.22 + bubbles(0.95, 46, 350, 1300, 0.5)
    return x * np.interp(times(0.95), [0, 0.1, 0.7, 0.95], [0, 1, 0.9, 0])


def rome_street_plop():
    return mix(0.5, (0, decay(sine(slide(260, 640, 0.12), 0.12), 0.1, 0.004), 1), (0.05, bubbles(0.4, 9, 300, 900), 0.5), (0, burst(0.2, 500, 3000, 0.06), 0.3))


def loop_rome_street_simmer():
    return seamless(bubbles(7, 170, 110, 420, 0.8) + band(noise(7), 80, 500) * 0.05, 0.8)


def loop_rome_street_fountain():
    x = band(noise(9), 400, 5200) * 0.16 * (1 + 0.25 * band(noise(9), None, 5) * 30) + bubbles(9, 1100, 380, 1900, 0.35)
    return seamless(x, 1.0)


def rome_street_dough():
    return mix(0.4, (0, burst(0.3, 50, 420, 0.13, 0.02), 1), (0.03, burst(0.22, 300, 1600, 0.1, 0.05), 0.25))


def rome_street_crust():
    out = silence(0.4)
    for _ in range(26):
        out = mix(0.4, (0, out, 1), (dice.uniform(0, 0.3) ** 1.2, burst(0.03, 900, 6500, dice.uniform(0.004, 0.012)), dice.uniform(0.2, 1)))
    return out


def rome_street_peel_in():
    """A long wooden shovel sliding on brick."""
    return mix(0.8, (0, shape(band(noise(0.6), 250, 2400), 0.12, 0.2), 0.7), (0.55, ring(190, WOOD, 0.2), 0.8))


def click(pitch):
    return mix(0.1, (0, ring(pitch, WOOD, 0.1), 1), (0, burst(0.02, 2000, 7000, 0.005), 0.4))


def rome_street_bones():
    return mix(0.2, *[(dice.uniform(0, 0.12), click(dice.uniform(1500, 2500)), dice.uniform(0.4, 1)) for _ in range(5)])


def rome_street_throw():
    hits = [(0.18 + 0.5 * dice.uniform(0, 1) ** 1.3, click(dice.uniform(1100, 2100)), dice.uniform(0.3, 0.9)) for _ in range(11)]
    return mix(0.95, *hits, (0.2, burst(0.08, 100, 700, 0.04), 0.6))


def rome_street_nuts():
    return mix(0.9, *[(dice.uniform(0, 0.7), click(dice.uniform(700, 1300)), dice.uniform(0.3, 1)) for _ in range(26)])


def rome_street_bed():
    x = mix(1.3, (0, shape(band(noise(1.0), 900, 5000), 0.25, 0.5), 0.3), (0.1, burst(0.5, 60, 260, 0.25, 0.05), 0.8))
    return x + mix(1.3, (0.35, shape(np.sign(sine(slide(70, 105, 0.35), 0.35)) * band(noise(0.35), 400, 1500), 0.05, 0.1), 0.4))


def rome_street_cup_falls():
    hit_ = lambda f: ring(f, METAL, 0.5)
    return room(mix(1.5, (0, hit_(980), 1), (0.16, hit_(1010), 0.6), (0.27, hit_(995), 0.4), (0.35, hit_(1000), 0.25), (0.2, bubbles(1.0, 30, 300, 900), 0.6)), 0.5, 0.2)


def rome_street_door():
    creak = np.sign(sine(slide(55, 120, 0.6) * (1 + 0.1 * np.sin(times(0.6) * 30)), 0.6)) * 0.3
    return mix(1.0, (0, shape(band(creak + noise(0.6) * 0.1, 350, 2200), 0.1, 0.15), 0.6), (0.58, burst(0.3, 50, 500, 0.12), 1.3), (0.58, ring(120, WOOD, 0.3), 0.8), (0.6, ring(900, METAL, 0.2), 0.12))


def rome_street_pound():
    """Fists on oak, four times."""
    one = lambda: mix(0.5, (0, burst(0.4, 45, 300, 0.16), 1.4), (0, ring(92, WOOD, 0.4), 1), (0, burst(0.06, 500, 2500, 0.02), 0.35), (0.02, burst(0.15, 900, 3000, 0.05), 0.12))
    return room(mix(1.6, (0, one(), 1), (0.24, one(), 0.8), (0.5, one(), 1.1), (0.76, one(), 0.9)), 0.6, 0.2, 2500)


def rome_street_knock():
    return mix(0.4, (0, ring(170, WOOD, 0.3), 1), (0, ring(1300, METAL, 0.35), 0.35), (0, burst(0.1, 80, 600, 0.05), 0.8))


def rome_street_bolt():
    return mix(0.7, (0, shape(band(noise(0.25), 700, 3500), 0.04, 0.05), 0.5), (0.24, ring(620, METAL, 0.3), 0.8), (0.24, burst(0.1, 100, 900, 0.04), 1))


def rome_street_bark():
    """A dog, behind a door."""
    def bark(f):
        x = np.sign(sine(slide(f * 1.5, f * 0.8, 0.17), 0.17)) + noise(0.17) * 0.9
        return band(shape(x, 0.01, 0.1), 300, 1300)
    return room(mix(1.1, (0, bark(230), 1), (0.3, bark(250), 1), (0.75, bark(215), 0.8)), 0.4, 0.3, 1500)


def rome_street_cloth():
    return shape(band(noise(0.6), 500, 4200), 0.15, 0.35) * (1 + 0.8 * np.sin(times(0.6) * 50 + 4 * np.sin(times(0.6) * 13)))


def rome_street_pulley():
    out = silence(1.5)
    for i in range(6):
        f = dice.uniform(1500, 1900)
        out = mix(1.5, (0, out, 1), (i * 0.23, shape(sine(slide(f, f * 1.25, 0.14), 0.14) + 0.4 * sine(slide(f * 2, f * 2.5, 0.14), 0.14), 0.03, 0.05), 0.4))
    return out + shape(band(noise(1.5), 300, 1600), 0.1, 0.3) * 0.3


def rome_street_shears():
    return mix(0.4, (0, shape(band(noise(0.13), 2500, 9000), 0.04, 0.03), 0.5), (0.12, ring(3300, METAL, 0.25), 0.5), (0.12, burst(0.03, 2000, 9000, 0.008), 0.8))


def rome_street_shutter():
    creak = np.sign(sine(slide(140, 90, 0.35), 0.35))
    return mix(0.8, (0, shape(band(creak, 500, 2600), 0.05, 0.1), 0.25), (0.42, ring(260, WOOD, 0.2), 1), (0.5, ring(300, WOOD, 0.2), 0.6), (0.42, burst(0.1, 200, 1800, 0.03), 0.5))


def rome_street_brush():
    return shape(band(noise(0.35), 1200, 5200), 0.08, 0.15)


def rome_street_mill():
    x = band(noise(1.7), 90, 900) * (1 + 0.7 * band(noise(1.7), None, 18) * 12)
    return shape(x, 0.2, 0.4) + shape(band(noise(1.7), 1500, 4000), 0.3, 0.5) * 0.12


def loop_rome_street_purr():
    t = times(6)
    out_ = np.sin(2 * np.pi * t / 1.5) > 0 # In and out, a little apart in pitch.
    pulse = np.maximum(np.sin(2 * np.pi * np.cumsum(np.where(out_, 25.0, 23.0)) / RATE), 0) ** 3
    x = band(noise(6), 70, 480) * pulse * (0.55 + 0.45 * np.abs(np.sin(2 * np.pi * t / 1.5)))
    return seamless(np.concatenate([x, x[: RATE // 2]]), 0.5)


MADE = {k: v for k, v in list(globals().items()) if k.startswith(("rome_street", "loop_rome_street"))}
for name in sys.argv[1:] or MADE:
    if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
        save(name, MADE[name](), peak=0.75)
        print(name)
