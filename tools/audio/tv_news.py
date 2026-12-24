#!/usr/bin/env python3
"""Makes the sounds of Vesper Television's newsroom and reception.

  tools/audio/tv_news.py              Make whatever is missing
  tools/audio/tv_news.py tv_bell      Make these again

It works like sounds.py: each function's name is its file's name.
"""
import sys

from synth import *


def tv_key():
    """A type bar: the key going down, the slug hitting the platen."""
    return mix(0.16, (0, decay(band(noise(0.05), 300, 2200), 0.02), 0.45),
               (0.022, decay(band(noise(0.05), 1100, 7500), 0.016), 1.0),
               (0.022, ring(210, WOOD, 0.1), 0.7), (0.06, decay(band(noise(0.04), 900, 4200), 0.012), 0.22))


def tv_bell():
    return ring(2350, BELL, 0.9)


def tv_carriage():
    ticks = [(0.03 + i * 0.011, decay(band(noise(0.02), 1500, 7000), 0.006), 0.35 + i * 0.01) for i in range(24)]
    slide_noise = shape(band(noise(0.32), 700, 3200), 0.03, 0.05) * 0.3
    return mix(0.6, (0.02, slide_noise, 1), *ticks, (0.32, ring(170, WOOD, 0.2), 1.2), (0.32, decay(band(noise(0.06), 400, 3500), 0.03), 0.9))


def tv_tear():
    n = 0.42
    zip_ = band(noise(n), 1400, 9000) * (0.5 + 0.5 * np.abs(band(noise(n), high=60)) * 14)
    return shape(zip_ * np.linspace(0.4, 1, int(n * RATE)), 0.02, 0.06)


def loop_tv_teletype():
    """Eight characters a second and the hum of the motor."""
    length = 4.0
    strikes = [(i / 11.0 + dice.uniform(0, 0.012), mix(0.09, (0, decay(band(noise(0.05), 700, 5200), 0.014), 1),
                (0, ring(330 + 40 * dice.random(), WOOD, 0.08), 0.5)), 0.55 + 0.45 * dice.random()) for i in range(44) if i % 11 != 9]
    t = times(length)
    hum = np.sin(2 * np.pi * 120 * t) * 0.10 + np.sin(2 * np.pi * 60 * t) * 0.08 + np.sin(2 * np.pi * 240 * t) * 0.04
    return mix(length, *strikes) + hum


def tv_ring():
    """A desk phone: two bells struck by one clapper, then dying away."""
    out = silence(3.0)
    strikes = [(i * 0.04, ring(1480 if i % 2 else 1760, [(1, 1, 0.3), (2.71, 0.4, 0.2), (5.1, 0.15, 0.08)], 0.45), 0.32) for i in range(45)]
    return band(out + mix(3.0, *strikes), 500, 8000)


def loop_tv_dial():
    t = times(2.0)
    return np.sin(2 * np.pi * 350 * t) + np.sin(2 * np.pi * 440 * t)


def tv_handset():
    return mix(0.3, (0, decay(band(noise(0.08), 300, 3000), 0.03), 1), (0.05, ring(520, WOOD, 0.15), 0.6), (0.09, decay(band(noise(0.05), 900, 5000), 0.015), 0.5))


def tv_buzz():
    n = 0.9
    x = np.sign(sine(118, n)) * 0.4 + sine(236, n) * 0.3 + band(noise(n), 200, 2000) * 0.15
    return shape(band(x, 90, 3500), 0.01, 0.05)


def loop_tv_static():
    x = band(noise(4.6), 400, 5200) * (0.7 + 1.6 * np.abs(band(noise(4.6), high=7)))
    crackle = band((dice.random(int(4.6 * RATE)) > 0.9996) * 1.0, 700, 6000) * 7
    return seamless(x + crackle, 0.6)


def tv_drawer():
    n = 0.55
    roll = band(noise(n), 120, 1300) * (0.7 + 0.3 * np.sin(2 * np.pi * 34 * times(n)))
    return mix(0.8, (0, shape(roll, 0.05, 0.08), 0.8), (0.5, ring(140, METAL, 0.28), 0.8), (0.5, decay(band(noise(0.08), 300, 2600), 0.04), 0.8))


def tv_copier():
    n = 3.4
    t = times(n)
    motor = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((92, .5), (184, .4), (276, .25), (552, .12)))
    motor = shape(motor * (0.8 + 0.2 * np.sin(2 * np.pi * 5.5 * t)), 0.25, 0.5)
    sweep = shape(band(noise(n), 800, 4000), 0.3, 0.6) * 0.18
    feed = shape(band(noise(0.45), 900, 7000), 0.05, 0.1) * 0.7
    return mix(3.9, (0, motor * 0.5 + sweep, 1), (0.05, ring(190, METAL, 0.2), 0.5), (2.8, feed, 1), (3.3, decay(band(noise(0.1), 300, 2500), 0.04), 0.8))


def tv_pour():
    n = 1.7
    x = band(noise(n), 500, 3800) * (0.6 + 1.5 * np.abs(band(noise(n), high=16)))
    return shape(x + sine(slide(420, 900, n, 1.4), n) * 0.06, 0.12, 0.25)


def tv_flick():
    """One card of a file flipping over."""
    return mix(0.14, (0, decay(band(noise(0.06), 900, 5200), 0.02), 1), (0.03, decay(band(noise(0.05), 2000, 9000), 0.012), 0.5))


QUIET = {"loop_tv_dial": 0.25, "loop_tv_static": 0.4, "loop_tv_teletype": 0.6}


def main():
    here = [name for name, made in globals().items() if callable(made) and getattr(made, "__module__", "") == "__main__" and name != "main"]
    for name in here:
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7))
            print("made", name)


if __name__ == "__main__":
    main()
