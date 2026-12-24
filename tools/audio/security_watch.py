#!/usr/bin/env python3
"""Makes the sounds of the security floor's watch room.

  tools/audio/security_watch.py            Make whatever is missing
  tools/audio/security_watch.py NAME ...   Make these again
"""
from security_tapes import click, main
from synth import *


def security_watch_key():
    grind = band(noise(.4), 900, 5000) * (np.sin(2 * np.pi * 17 * times(.4)) > .2)
    return mix(1.0, (0, ring(1300, METAL, .15), .3), (.05, click(500, 3000, .05, .02), .6), (.15, shape(grind, .02, .05), .4), (.58, ring(170, WOOD, .2), 1), (.58, click(200, 2500, .1, .03), 1), (.62, ring(2100, BELL, .35), .12))


def security_watch_hook():
    return mix(.4, (0, ring(1500, METAL, .3), .5), (.05, ring(1760, METAL, .2), .3), (.0, click(600, 4000, .05, .015), .5))


def security_watch_paper():
    return mix(.4, (0, shape(band(noise(.25), 1500, 8000) * (1 + band(noise(.25), high=30) * 6), .02, .1), .5), (.27, ring(240, WOOD, .1), .5))


def loop_security_watch_static():
    x = band(noise(6), 400, 3200) * (.6 + 1.4 * np.abs(band(noise(6), high=2)))
    return seamless(x, 1.0) + .05 * np.sin(2 * np.pi * 1000 * times(5)) * (np.sin(2 * np.pi * .4 * times(5)) > .8)


def security_watch_squelch():
    return shape(band(noise(.22), 500, 4000), .003, .03)


def loop_security_watch_boil():
    x = band(noise(5), 150, 1400) * (1 + 5 * np.abs(band(noise(5), high=14)))
    return seamless(x, 1.0)


def loop_security_watch_whistle():
    t = times(3)
    pitch = 2350 + 25 * np.sin(2 * np.pi * 2 * t / 1.0)
    turn = 2 * np.pi * 2350 * t + 12 * (1 - np.cos(2 * np.pi * 2 * t))
    return .7 * np.sin(turn) + .3 * np.sin(1.5 * turn) + .1 * seamless(band(noise(4), 1500, 6000), 1.0)


def security_watch_pour():
    n = 1.4
    return shape(band(noise(n), 500, 4000) * .4 + sine(slide(400, 820, n), n) * .2 * np.abs(band(noise(n), high=15) * 8), .05, .2)


def security_watch_sip():
    return mix(.8, (0, shape(band(noise(.35), 1500, 6000) * np.linspace(.3, 1, int(.35 * RATE)), .05, .08), .4), (.45, ring(160, WOOD, .15), .5))


def security_watch_alarm():
    return mix(2.0, *[(i * .045, ring(2400 + 60 * (i % 2), METAL, .15), .5) for i in range(40)])


def security_watch_lock():
    return mix(.4, (0, click(800, 4000, .05, .015), .5), (.12, ring(420, METAL, .15), .5), (.12, click(300, 2500, .06, .02), 1))


if __name__ == "__main__":
    main(globals())
