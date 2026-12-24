#!/usr/bin/env python3
"""Makes the sounds of the glazier's workshop in art/sounds.

  tools/audio/cathedral_glass.py          Make whatever is missing
  tools/audio/cathedral_glass.py NAME     Make these again
"""
import sys

from synth import *

PANE = [(1, .8, .16), (2.32, .5, .11), (3.9, .36, .07), (5.7, .22, .05)]


def chink(pitch, loud=1.0, seconds=.3): return (ring(pitch, PANE, seconds, .02) + .2 * decay(band(noise(seconds), 3000, 9000), .012)) * loud


def cathedral_glass_tap():
    """A piece of glass laid on glass."""
    return mix(.4, (0, chink(2100, .8), 1), (.045, chink(2350, .5), .5))


def cathedral_glass_slide():
    """A sheet drawn out from between others."""
    n = int(.55 * RATE)
    scrape = band(noise(.55), 1400, 5200) * np.sin(np.linspace(0, np.pi, n)) ** .7 * (.7 + .3 * np.sin(2 * np.pi * 38 * times(.55)))
    return mix(.95, (0, scrape, .35), (.5, chink(1250, .8, .4), .7))


def cathedral_glass_score():
    """The wheel running over the glass, singing a little."""
    long = .75
    env = np.minimum(times(long) / .05, 1) * np.minimum((long - times(long)) / .06, 1)
    hiss = band(noise(long), 4200, 11000) * env * (.75 + .25 * np.sign(np.sin(2 * np.pi * 95 * times(long))))
    return mix(.9, (0, hiss, .7), (0, sine(slide(3100, 3500, long), long) * env, .06))


def cathedral_glass_snap():
    return mix(.6, (0, decay(noise(.05), .008), 1), (.004, chink(1700, 1, .4), .8), (.03, chink(2900, .7, .3), .5), (.11, chink(2200, .5, .3), .3))


def cathedral_glass_brush():
    n = int(.3 * RATE)
    return band(noise(.3), 1200, 4200) * np.sin(np.linspace(0, np.pi, n)) ** 1.5 * .4


def cathedral_glass_wax():
    """A dab of wax and a piece pressed on."""
    return mix(.6, (0, band(noise(.1), 200, 1100) * np.hanning(int(.1 * RATE)), .9), (.14, chink(1500, .6), .6), (.17, decay(sine(140, .15), .06), .4))


def cathedral_glass_lead():
    """Lead creaking as it stretches, then a knock."""
    long = 1.2
    out = silence(1.5)
    t = 0.05
    while t < long:
        grain = decay(band(noise(.05), 300, 1500), .016) * dice.uniform(.3, 1)
        out = mix(1.5, (0, out, 1), (t, grain, .6))
        t += dice.uniform(.012, .05) * (1.3 - .7 * t / long)
    return mix(1.5, (0, out, 1), (long + .02, decay(sine(105, .2), .09), .9), (long + .02, decay(band(noise(.1), 500, 2500), .02), .5))


def cathedral_glass_set_in():
    """The finished window seated in its stone: a push, two taps, and a ring that hangs in the church."""
    out = mix(3.2, (0, band(noise(.4), 150, 900) * np.hanning(int(.4 * RATE)), .5), (.45, chink(900, 1, .5), .6), (.7, decay(sine(120, .2), .1), .6), (.95, decay(sine(125, .2), .1), .5))
    for i, note in enumerate((62, 69, 74, 78)):
        out = mix(3.2, (0, out, 1), (1.05 + .09 * i, ring(hertz(note + 12), [(1, .6, 1.8), (2.76, .25, .9), (5.4, .1, .4)], 2.0), .4))
    return room(out, 2.6, .4, 4200)


def cathedral_glass_done():
    return room(mix(1.6, (0, ring(1318, [(1, .7, .9), (2.76, .3, .5)], 1.2), .7), (.14, ring(1760, [(1, .7, .9), (2.76, .3, .5)], 1.2), .6)), 1.4, .3, 5000)


def cathedral_glass_shutter():
    """A crank and a train of small gears."""
    out = silence(1.3)
    for i in range(17):
        out = mix(1.3, (0, out, 1), (.05 + .062 * i, ring(620 + 40 * (i % 3), [(1, .5, .03), (2.7, .3, .02)], .08) + .3 * decay(band(noise(.08), 900, 4000), .012), .5))
    return mix(1.3, (0, out, 1), (1.12, decay(sine(150, .15), .06), .7))


def cathedral_glass_ring():
    """Lead sliding in lead."""
    n = int(.42 * RATE)
    return mix(.6, (0, band(noise(.42), 350, 1700) * np.sin(np.linspace(0, np.pi, n)), .5), (.4, ring(760, [(1, .6, .06), (2.4, .3, .04)], .15), .7))


def cathedral_glass_kiln_door():
    return mix(.9, (0, band(noise(.35), 250, 1400) * np.hanning(int(.35 * RATE)), .35), (.36, ring(210, [(1, .8, .3), (2.6, .5, .2), (4.3, .3, .1)], .5), .8), (.36, decay(band(noise(.1), 400, 3000), .02), .6))


def loop_cathedral_glass_kiln():
    long = 7.0
    roar = band(noise(long), 40, 320) * (1 + .25 * np.sin(2 * np.pi * times(long) * .43)) + .25 * band(noise(long), 320, 1200)
    for _ in range(26):
        roar = mix(long, (0, roar, 1), (dice.uniform(.1, long - .3), decay(band(noise(.06), 800, 5000), .012), dice.uniform(.2, .8)))
    return seamless(roar, 1.0)


if __name__ == "__main__":
    makers = {n: f for n, f in list(globals().items()) if callable(f) and (n.startswith("cathedral_glass") or n.startswith("loop_cathedral"))}
    here = Path(__file__).resolve().parents[2] / "art/sounds"
    for name in sys.argv[1:] or [n for n in makers if not (here / f"{n}.ogg").exists()]:
        save(name, makers[name](), .5 if name.startswith("loop") else .7)
