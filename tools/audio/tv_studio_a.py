#!/usr/bin/env python3
"""Makes the sounds of the television station's studio A. Works like sounds.py.

  tools/audio/tv_studio_a.py              Make whatever is missing
  tools/audio/tv_studio_a.py tv_applause  Make these again
"""
import sys

from synth import *


def tv_clapper():
    return room(mix(0.35, (0, ring(780, WOOD, 0.2), 1), (0, decay(band(noise(0.1), 900, 6500), 0.03), 1.2), (0.012, ring(1250, WOOD, 0.2), 0.7)), 0.9, 0.35)


def tv_applause():
    """A full house, heard from the stage."""
    out = silence(6.5)
    for person in range(70):
        start, end, pace = dice.uniform(0, 0.7), dice.uniform(3.6, 6.0), dice.uniform(0.17, 0.26)
        tone, loud, t = dice.uniform(900, 2100), dice.uniform(0.3, 1), start
        while t < end:
            clap = decay(band(noise(0.05), tone * 0.6, tone * 1.8), 0.022)
            out += mix(6.5, (t, clap, loud * min(1, (end - t) / 1.2)))
            t += pace * dice.uniform(0.9, 1.1)
    return room(out, 1.2, 0.3)


def tv_mic_tap():
    return room(mix(0.4, (0, decay(sine(slide(130, 60, 0.2), 0.2), 0.12), 1), (0, decay(band(noise(0.05), 300, 2500), 0.015), 0.5)), 1.4, 0.45)


def tv_tea_pour():
    x = band(noise(2.2), 500, 3500) * (0.5 + 2.5 * np.abs(band(noise(2.2), high=16)))
    tone = sine(slide(520, 1150, 2.2), 2.2) * np.abs(band(noise(2.2), high=22)) * 1.5
    return shape(x * 0.6 + tone, 0.15, 0.25)


def tv_china():
    return mix(0.5, (0, ring(2350, GLASS, 0.4), 0.7), (0.045, ring(2900, GLASS, 0.3), 0.35))


def tv_umbrella():
    return mix(0.6, (0, decay(band(noise(0.06), 1500, 6000), 0.02), 0.6), (0.06, shape(band(noise(0.2), 200, 2200), 0.1, 0.03), 0.6), (0.24, decay(band(noise(0.2), 150, 1500), 0.08), 1.2))


def tv_receiver():
    return mix(0.3, (0, decay(band(noise(0.06), 700, 3500), 0.02), 1), (0.06, ring(620, WOOD, 0.2), 0.6))


def loop_tv_dial_tone():
    return (sine(350, 2) + sine(440, 2)) * 0.5


def loop_tv_prompter():
    """The paper roll's small motor."""
    t = times(2)
    return band(np.sign(np.sin(2 * np.pi * 100 * t)) * (0.8 + 0.2 * np.sin(2 * np.pi * 6 * t)), 80, 500) * 0.5 + seamless(band(noise(2.5), 400, 1800), 0.5) * 0.6


QUIET = {"loop_tv_dial_tone": 0.25, "loop_tv_prompter": 0.2}


def main():
    here = [name for name, made in globals().items() if callable(made) and getattr(made, "__module__", "") == "__main__" and name != "main"]
    for name in here:
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7))
            print("made", name)


if __name__ == "__main__":
    main()
