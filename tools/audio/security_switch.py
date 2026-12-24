#!/usr/bin/env python3
"""Makes the sounds of the security floor's switch room.

  tools/audio/security_switch.py            Make whatever is missing
  tools/audio/security_switch.py NAME ...   Make these again
"""
from security_tapes import click, main
from synth import *


def security_switch_plug():
    return mix(.25, (0, click(900, 6000, .05, .012), .8), (.035, ring(700, METAL, .1), .3), (.035, click(200, 1300, .08, .035), .9))


def security_switch_unplug():
    return mix(.22, (0, click(300, 2500, .06, .02), .8), (.03, ring(980, METAL, .08), .25))


def security_switch_relay():
    return mix(.12, (0, click(1200, 7000, .03, .007), 1), (.012, ring(1500, METAL, .06), .3), (.02, click(300, 1800, .05, .015), .5))


def loop_security_switch_relays():
    x = silence(9)
    at = .2
    while at < 8.6:
        for i in range(dice.integers(1, 7)):
            tick = security_switch_relay() * dice.uniform(.2, 1)
            n = min(len(tick), len(x) - int(at * RATE))
            x[int(at * RATE):int(at * RATE) + n] += tick[:n]
            at += dice.choice((.06, .1, .1, .16))
        at += dice.uniform(.2, 1.3)
    return x[: int(9 * RATE)] + .012 * sine(120, 9)


def loop_security_switch_fan():
    t = times(4)
    x = seamless(band(noise(5), 60, 900) + .25 * band(noise(5), 900, 3500), 1.0)
    return x * (1 + .25 * np.sin(2 * np.pi * 9 * t)) + .12 * np.sin(2 * np.pi * 45 * t) + .1 * np.sin(2 * np.pi * 120 * t)


def security_switch_lever():
    return mix(.4, (0, ring(300, METAL, .3), .4), (0, click(200, 2500, .1, .035), 1), (.03, ring(150, WOOD, .2), .7))


def security_switch_fuse():
    return mix(.3, (0, shape(band(noise(.1), 1500, 6000), .01, .05), .25), (.1, ring(1900, GLASS, .12), .3), (.1, click(500, 4000, .06, .02), .9))


def security_switch_bell():
    return mix(1.6, *[(i * .055, ring(1180, BELL, .7), .5) for i in range(12)])


def security_switch_buzz():
    t = times(.5)
    return shape(np.sign(np.sin(2 * np.pi * 110 * t)) * .4 + np.sin(2 * np.pi * 220 * t) * .3, .01, .05)


def security_switch_dial():
    x = [(i * .055, click(800, 5000, .03, .01), .5) for i in range(9)]
    return mix(.75, *x, (.52, click(300, 2500, .06, .02), .8))


def loop_security_switch_tone():
    t = times(2)
    return np.sin(2 * np.pi * 350 * t) + np.sin(2 * np.pi * 440 * t)


if __name__ == "__main__":
    main(globals())
