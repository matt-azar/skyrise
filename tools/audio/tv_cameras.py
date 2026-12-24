#!/usr/bin/env python3
"""Makes the sounds of the studio cameras and the catwalk. Works like sounds.py.

  tools/audio/tv_cameras.py            Make whatever is missing
  tools/audio/tv_cameras.py tv_fader   Make these again
"""
import sys

from synth import *


def loop_tv_zoom():
    t = times(3)
    x = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((120, .5), (240, .8), (480, .5), (961, .25), (1440, .12)))
    x = x * (1 + 0.15 * np.sin(2 * np.pi * 9 * t))
    return x * 0.6 + seamless(band(noise(3.5), 900, 3000), 0.5)[: len(t)] * 0.25


def loop_tv_roll():
    x = band(noise(4.5), 60, 420) + band(noise(4.5), 900, 2200) * 0.12
    x = x * (0.8 + 0.5 * band(noise(4.5), high=6) * 8)
    return seamless(x, 0.5)


def loop_tv_murmur():
    """Somebody talking quietly, too small and thin to make out."""
    out = silence(13)
    at = 0.3
    while at < 11.4:
        for _ in range(dice.integers(3, 9)):
            long = dice.uniform(0.09, 0.22)
            pitch = slide(dice.uniform(105, 135), dice.uniform(92, 118), long)
            voice = sum(sine(pitch * k, long) / k for k in range(1, 14))
            low, high = dice.uniform(380, 700), dice.uniform(1000, 2100)
            word = band(voice, low * 0.8, low * 1.25) + band(voice, high * 0.88, high * 1.12) * 0.7 + band(noise(long), 1800, 3200) * 0.05
            out = out + mix(13, (at, shape(word, 0.025, 0.05), dice.uniform(0.6, 1)))
            at += long + dice.uniform(0.0, 0.05)
        at += dice.uniform(0.5, 1.9)
    return seamless(band(out, 400, 2800) + band(noise(13), 500, 3000) * 0.02, 1.0)


def loop_tv_lamps():
    t = times(5)
    x = sum(np.sin(2 * np.pi * f * t + f) * a for f, a in ((120, 1), (240, .5), (360, .55), (600, .3), (840, .22), (1320, .1)))
    return x * (1 + 0.1 * np.sin(2 * np.pi * 0.4 * t))


def tv_dimmer():
    return mix(1.2, (0, decay(band(noise(0.1), 200, 2400), 0.05), 1), (0.03, ring(240, METAL, 0.4), 0.4),
               (0.05, shape(sine(120, 1.0) + sine(360, 1.0) * 0.4, 0.05, 0.8) * 0.15, 1))


def tv_fader():
    return decay(band(noise(0.05), 1400, 5200), 0.018)


def tv_desk_button():
    return mix(0.16, (0, decay(band(noise(0.05), 700, 3600), 0.016), 1), (0.05, decay(band(noise(0.05), 500, 2400), 0.014), 0.6))


def tv_frame():
    return mix(0.5, (0, decay(band(noise(0.16), 1500, 6000), 0.12, 0.03), 0.5), (0.13, ring(1150, METAL, 0.25), 0.4), (0.13, decay(band(noise(0.05), 400, 2500), 0.03), 0.8))


def tv_drawer():
    return mix(0.6, (0, shape(band(noise(0.4), 300, 1800), 0.1, 0.1), 0.6), (0.38, decay(band(noise(0.1), 150, 1200), 0.05), 1), (0.39, ring(420, METAL, 0.2), 0.25))


def tv_pour():
    x = band(noise(1.4), 500, 3500) * (0.6 + 2.5 * np.abs(band(noise(1.4), high=16)))
    return shape(x + sine(slide(420, 760, 1.4), 1.4) * 0.05, 0.12, 0.25)


QUIET = {"loop_tv_murmur": 0.6, "loop_tv_lamps": 0.5}


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if callable(made) and getattr(made, "__module__", "") == "__main__"
            and name != "main"]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7))
            print("made", name)


if __name__ == "__main__":
    main()
