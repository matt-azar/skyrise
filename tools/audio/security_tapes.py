#!/usr/bin/env python3
"""Makes the sounds of the security floor's tape archive.

  tools/audio/security_tapes.py            Make whatever is missing
  tools/audio/security_tapes.py NAME ...   Make these again
"""
import sys

from synth import *


def click(low, high, seconds, fade):
    return decay(band(noise(seconds), low, high), fade, 0.0005)


def security_tapes_load():
    return mix(0.9, (0, click(200, 2500, .1, .05), .7), (.18, shape(band(noise(.4), 700, 4000), .05, .2), .12), (.6, ring(260, WOOD, .2), .8), (.6, click(300, 3000, .1, .04), .8), (.62, ring(900, METAL, .15), .15))


def security_tapes_eject():
    return mix(0.6, (0, ring(320, WOOD, .15), .8), (.0, click(400, 3500, .08, .03), .8), (.12, shape(band(noise(.25), 600, 3000), .02, .15), .15), (.36, ring(700, METAL, .2), .2))


def security_tapes_slide():
    return mix(0.45, (0, shape(band(noise(.3), 500, 3500) * np.linspace(.4, 1, int(.3 * RATE)), .03, .08), .4), (.29, ring(210, WOOD, .14), .6))


def loop_security_tapes_run():
    t = times(4)
    x = seamless(band(noise(5), 1200, 6000) * .22 + band(noise(5), 80, 380) * .5, 1.0)
    return x + .14 * np.sin(2 * np.pi * 120 * t) + .07 * np.sin(2 * np.pi * 495 * t) * (1 + .4 * np.sin(2 * np.pi * 3 * t))


def loop_security_tapes_snow():
    return seamless(band(noise(4), 700, 9000) * (.9 + .5 * band(noise(4), high=5)), 1.0)


def loop_security_tapes_ladder():
    return seamless(band(noise(3), 60, 600) * (1 + 3 * band(noise(3), high=11)), .8)


def security_tapes_stop():
    return mix(.4, (0, ring(190, WOOD, .25), 1), (0, click(200, 2000, .1, .04), .7), (.02, ring(620, METAL, .3), .3))


def security_tapes_erase():
    t = times(1.3)
    hum = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((60, 1), (120, .8), (180, .4), (300, .3))) * np.minimum(t / .05, 1) * np.clip((1.2 - t) / .25, 0, 1)
    return hum * .6 + mix(1.3, (0, ring(140, WOOD, .3), .9), (1.18, click(300, 3000, .08, .03), .5))


def security_tapes_punch():
    return mix(.22, (0, click(900, 6000, .04, .012), .8), (.03, ring(480, WOOD, .1), .8), (.05, click(200, 1500, .08, .03), .6))


def security_tapes_snip():
    return mix(.3, (0, shape(band(noise(.1), 2500, 9000), .02, .04), .4), (.1, ring(2300, METAL, .1), .4), (.1, click(1500, 8000, .04, .012), .8))


def main(made_here):
    wanted = sys.argv[1:]
    for name, made in list(made_here.items()):
        if name.startswith(("security_", "loop_security_")) and callable(made):
            if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
                save(name, made(), .7)
                print("made", name)


if __name__ == "__main__":
    main(globals())
