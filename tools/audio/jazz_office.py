#!/usr/bin/env python3
"""Makes the sounds of Gus Lull's office, and what his intercom hears in the other rooms.

  tools/audio/jazz_office.py                      Make whatever is missing
  tools/audio/jazz_office.py jazz_office_click    Make these again
"""
import sys

from synth import *


def both(*sounds):
    return mix(max(map(len, sounds)) / RATE + .001, *[(0, x, 1) for x in sounds])


def line(x):
    """Through a tube amplifier and a three-inch speaker."""
    x = band(x, 320, 3300, 3)
    x = np.tanh(x / (np.max(np.abs(x)) + 1e-9) * 2.2)
    return x + band(noise(len(x) / RATE + .01), 500, 3500)[:len(x)] * .025 + sine(120, len(x) / RATE + .01)[:len(x)] * .02


def step(loud=1.0):
    return both(decay(sine(slide(130, 70, .12), .12), .06), decay(band(noise(.06), 250, 1800), .02)) * loud


def jazz_office_hear_bar():
    ice = [(1.0 + i * .13 + dice.uniform(0, .02), ring(dice.uniform(1500, 3200), GLASS, .1), .5) for i in range(18)] + [(1.0 + i * .13, decay(band(noise(.09), 500, 5000), .05), 1) for i in range(18)]
    return line(room(mix(8, *ice, (3.9, ring(2300, GLASS, .5), .8), (4.3, shape(band(noise(1.4), 500, 2500), .1, .4) * np.linspace(.3, .6, int(1.4 * RATE)), .5), (6.1, both(ring(300, WOOD, .2) * 2, decay(band(noise(.3), 300, 3000), .2, .05)), .8)), .8, .4))


def jazz_office_hear_stage():
    """Four instruments finding one A, and not agreeing."""
    parts = [(.4, piano(69, 1.6, .7), .9), (1.2, clarinet(69.3, 1.8, .6), .6), (1.9, muted_trumpet(68.8, 2.2, .7), .7), (2.6, bass(45, 1.8, .9), .8), (3.4, clarinet(69.05, 1.6, .6), .6), (4.2, muted_trumpet(69, 1.6, .7), .7), (4.3, piano(69, 1.4, .6), .8), (5.7, snare(.3), .6), (5.9, snare(.25), .6), (6.6, piano(57, 1.0, .5), .6)]
    return line(room(mix(8.4, *parts), 1.6, .6))


def jazz_office_hear_kitchen():
    hiss = band(noise(8), 1500, 8000) * .22
    pops = [(dice.uniform(0, 7.8), decay(band(noise(.03), 900, 6000), .01), dice.uniform(.3, 1.4)) for _ in range(70)]
    return line(both(hiss, room(mix(8, *pops, (2.2, ring(620, METAL, .5), .9), (2.5, ring(640, METAL, .3), .6), (4.6, both(ring(880, METAL, .2), decay(band(noise(.1), 800, 6000), .04)), .8), (5.0, both(ring(860, METAL, .2)), .8), (6.7, step(), 1.2), (7.2, step(), 1.0)), .6, .25)))


def jazz_office_hear_cellar():
    glug = lambda: decay(sine(slide(dice.uniform(110, 160), dice.uniform(230, 330), .2, .7), .2), .12, .03)
    drop = lambda: decay(sine(slide(900, 1700, .06), .06), .04)
    return line(room(mix(8.4, *[(.3 + i * .92, drop(), .8) for i in range(9)], *[(dice.uniform(0, 7.8), glug(), 1.2) for _ in range(16)], (5.2, can(140, 1.0), .7)), 2.2, .9, 2500))


def can(pitch, seconds):
    return ring(pitch, [(1, 1, seconds), (1.34, .8, seconds * .8), (1.93, .7, seconds * .6), (2.71, .5, seconds * .5)], seconds + .3, .02)


def jazz_office_hear_shop():
    tick = [(i * .5, both(ring(2100 if i % 2 else 1850, WOOD, .06), decay(band(noise(.02), 1500, 6000), .006)), .5) for i in range(16)]
    return line(room(mix(8, *tick, (2.3, ring(2700, BELL, 1.4), .6), (3.2, step(), 1.1), (3.75, step(), 1.2), (4.3, step(), 1.1), (5.6, shape(band(noise(.9), 500, 3000), .2, .3), .25), (7.0, step(), .7)), .7, .25))


def jazz_office_hear_alley():
    n = int(.6 * RATE)
    u = np.linspace(0, 1, n)
    f = 560 + 240 * np.sin(np.pi * u) - 60 * u
    phase = 2 * np.pi * np.cumsum(f) / RATE
    mew = shape(sum(np.sin(k * phase) * np.exp(-((f * k - 1700) / 1300) ** 2) for k in range(1, 7)), .08, .2)
    rain = band(noise(8), 800, 6500) * .16
    for _ in range(160):
        rain += mix(8, (dice.uniform(0, 7.9), ring(dice.uniform(900, 2500), METAL, .07), dice.uniform(.02, .12)))
    return line(room(both(rain, mix(8, (3.4, mew, .8), (6.2, can(320, .5), .35))), 1.6, .4)[: 8 * RATE])


def jazz_office_buzz():
    t = times(.55)
    return line(shape(np.sign(np.sin(2 * np.pi * 96 * t)) * .5 + np.sin(2 * np.pi * 192 * t), .005, .03))


def jazz_office_click():
    """The hand counter."""
    return mix(.22, (0, ring(1900, METAL, .05), .7), (0, decay(band(noise(.02), 1500, 8000), .006), 1), (.07, ring(1500, METAL, .04), .4))


def jazz_office_tumbler():
    return mix(.12, (0, decay(band(noise(.02), 900, 5000), .005), 1), (0, ring(1200, WOOD, .04), .5))


def jazz_office_bolt():
    return room(mix(1.3, (0, shape(band(noise(.35), 200, 1800), .05, .05), .5), (.36, both(ring(170, METAL, .4), decay(band(noise(.1), 100, 2000), .03)), 1.4)), .5, .2)


def jazz_office_door():
    return room(mix(1.8, (0, shape(band(noise(1.2), 90, 700), .2, .4), .8), (1.2, both(ring(120, METAL, .5), decay(band(noise(.1), 80, 900), .05)), .8)), .5, .2)


def jazz_office_scope():
    f = 260 + 60 * np.sin(2 * np.pi * 1.7 * times(.9))
    creak = np.sin(2 * np.pi * np.cumsum(f * (1 + .1 * np.sin(2 * np.pi * 23 * times(.9)))) / RATE)
    return room(mix(1.1, (0, shape(creak, .1, .2), .3), (0, shape(band(noise(.9), 300, 2000), .1, .2), .5), (.92, ring(500, METAL, .1), .6)), .5, .2)


def loop_jazz_office_fan():
    t = times(3.2)
    sweep = .75 + .25 * np.sin(2 * np.pi * 2.5 * t)
    return band(noise(3.2), 120, 900) * sweep + np.where(np.sin(2 * np.pi * 1.25 * t) > .995, 1, 0) * band(noise(3.2), 900, 4000) * .5


def jazz_office_key():
    """One key of the adding machine going down."""
    return mix(.16, (0, both(ring(640, WOOD, .06), decay(band(noise(.03), 700, 5000), .009)), 1))


def jazz_office_total():
    """The handle: a pull, the wheels, and a line of print."""
    wheels = [(.12 + i * .021, ring(dice.uniform(1500, 2100), METAL, .03), .4) for i in range(11)]
    return room(mix(.95, (0, shape(band(noise(.12), 200, 2500), .02, .02), .6), *wheels, (.38, both(ring(420, METAL, .15), decay(band(noise(.05), 300, 4000), .02)), 1.6), (.62, both(ring(700, METAL, .1), decay(band(noise(.04), 500, 5000), .012)), .9)), .3, .12)


def jazz_office_springs():
    """The couch springs."""
    f = np.concatenate([slide(300, 420, .25), slide(420, 250, .35)])
    n = len(f)
    x = np.sin(2 * np.pi * np.cumsum(f) / RATE) * .5 + np.sin(2 * np.pi * np.cumsum(f * 2.7) / RATE) * .25
    return room(mix(1.0, (0, shape(x, .05, .2), .5), (.05, ring(230, METAL, .5), .3), (0, shape(band(noise(.6), 100, 900), .05, .3), .8)), .5, .2)


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if name.startswith(("jazz_office_", "loop_jazz_office_")) and callable(make):
            if name in wanted or not wanted and not (OUT / f"{name}.ogg").exists():
                save(name, make(), quality=1 if "hear_" in name else 2)
                print(name, (OUT / f"{name}.ogg").stat().st_size // 1024, "KB")
