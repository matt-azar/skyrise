#!/usr/bin/env python3
"""Makes the sounds of the secret lab's hangar.

  tools/audio/lab_hangar.py             All of them
  tools/audio/lab_hangar.py NAME ...    Only these

The Article's note and the coils' note are whole cycles of the same pitch, so that they really beat
when the console plays one a little faster (game/props/secret_lab/hangar_console.gd).
"""
import sys

from synth import *


def saw(pitch, seconds, partials=14, soft=1.0):
    return sum(sine(pitch * k, seconds, k * .7) / k ** soft for k in range(1, partials))


def clang(pitch, seconds=.7, hard=.5):
    return ring(pitch, METAL, seconds, .02) + decay(band(noise(seconds), 1500, 6000), .03) * hard


def horn():
    x = saw(233, 1.5, 18, .8) + saw(277, 1.5, 18, .8) * .8
    x = np.tanh(band(x, 200, 3200) * 1.4) * (1 + .25 * sine(31, 1.5))
    return room(shape(x, .03, .16), 1.6, .5)


def doors():
    x = band(noise(7), 40, 300) * 2.2 + band(noise(7), 300, 1400) * .22 * (1 + .8 * sine(6.3, 7)) + saw(49, 7, 9, 1.2) * .25
    for k in range(18): # Wheels over the joints in the track
        x[int(k * .33 * RATE):][:int(.25 * RATE)] += decay(band(noise(.25), 80, 700), .06)[: len(x[int(k * .33 * RATE):][:int(.25 * RATE)])] * 1.4
    return seamless(x)


def door_stop():
    return room(mix(1.4, (0, ring(46, [(1, 1, .7), (1.7, .6, .5), (2.9, .4, .3)], 1.3), 1.3), (0, clang(170, 1.0, .4), .5), (.16, clang(210, .8, .2), .25)), 1.8, .55, 2500)


def wind():
    slow = np.interp(np.arange(9 * RATE), np.linspace(0, 9 * RATE, 14), dice.uniform(.45, 1, 14))
    return seamless(band(noise(9), 120, 900) * slow + band(noise(9), 900, 2600) * slow ** 3 * .25)


def hum(): return seamless(saw(60, 5, 8, 1.3) * .5 + saw(120, 5, 12, 1.1) * .5 + band(noise(5), 60, 240) * .3)


def breaker(): return room(mix(.8, (0, clang(330, .4, 1.2), .7), (.03, decay(band(noise(.4), 60, 500), .12), 1.6), (.09, clang(510, .4, .6), .4)), 1.0, .3)


def trip(): return room(mix(1, *[(k * .055, clang(420 - k * 25, .3, 1), .7 - k * .07) for k in range(6)], (.05, decay(sine(slide(130, 40, .8), .8), .5), .8)), 1.0, .3)


def coil(): return room(mix(1.2, (0, clang(240, .4, 1), .6), (.02, decay(sine(slide(70, 58, 1.1), 1.1) + .4 * sine(120, 1.1), .9, .03), .9)), 1.0, .3)


NOTE = 196


def note(): # The Article's: nearly pure, breathing a little
    t = times(5)
    return (np.sin(2 * np.pi * NOTE * t) + .25 * np.sin(2 * np.pi * NOTE * 2 * t) + .12 * np.sin(2 * np.pi * NOTE * 3 * t)) * (1 + .06 * np.sin(2 * np.pi * .4 * t))


def ours():
    t = times(5)
    return np.sin(2 * np.pi * NOTE * t) + .3 * np.sin(2 * np.pi * NOTE * 2 * t) + .22 * np.sin(2 * np.pi * NOTE * 3 * t) + .1 * np.sin(2 * np.pi * NOTE * 5 * t)


def field():
    t = times(10)
    x = sum(np.sin(2 * np.pi * f * t + p) * a * (1 + .5 * np.sin(2 * np.pi * r * t + p)) for f, a, p, r in ((49, 1, 0, .1), (98, .6, 1, .2), (147, .35, 2, .3), (196, .4, 3, .1), (294, .16, 4, .2), (392, .1, 5, .4)))
    return seamless(np.concatenate([x, x])[: 11 * RATE] + band(noise(11), 200, 700) * .12)


def quench(): return room(shape(sine(slide(196, 28, 2.4, .6), 2.4) + .4 * sine(slide(392, 50, 2.4, .6), 2.4) + band(noise(2.4), 60, 260) * .5 * np.linspace(1, 0, int(2.4 * RATE)), .02, .5), 1.4, .4)


def crane(): return seamless(saw(74, 5, 12, 1.0) * .4 * (1 + .1 * sine(9, 5)) + band(noise(5), 100, 900) * .5 + band(noise(5), 1800, 4200) * .06 * (1 + sine(11, 5)))


def hook(): return room(mix(.9, (0, clang(620, .8, .8), .8), (.12, clang(540, .6, .4), .4)), 1.0, .35)


def setdown(): return room(mix(.9, (0, decay(band(noise(.6), 40, 260), .16), 2), (.01, clang(150, .8, .3), .35)), 1.2, .4)


def clank(pitch): return lambda: room(mix(.7, (0, clang(pitch, .5, .7), .7), (.09, clang(pitch * 1.09, .4, .3), .25)), .8, .25)


def thump(): return room(mix(.5, (0, decay(band(noise(.4), 60, 420), .07), 1.5), (.06, decay(band(noise(.3), 60, 300), .05), .5)), .7, .25)


def torch(): return seamless(band(noise(5), 500, 5200) * (1 + .15 * sine(23, 5)) + band(noise(5), 90, 400) * .6)


def shear(): return mix(.42, (0, shape(band(noise(.28), 1800, 7000), .01, .1) * slide(.3, 1, .28), .5), (.24, clang(1250, .18, 1), .7))


def bend():
    x = sum(sine(slide(95 * k, 150 * k, .8), .8) / k for k in range(1, 9))
    return room(shape(x * (1 + .9 * sine(37, .8)) + band(noise(.8), 700, 2600) * .3, .05, .25), .8, .25)


def engine():
    x = silence(4)
    for k in range(4 * 24):
        pop = decay(band(noise(.09), 50, 420), .035) * dice.uniform(.8, 1.1) * (1.25 if k % 4 == 0 else 1)
        i = int(k / 24 * RATE); x[i:i + len(pop)] += pop[: len(x) - i]
    return seamless(x + saw(48, 4, 8, 1.2) * .06 + band(noise(4), 900, 2500) * .03, .5)


def starter(): return mix(1.3, (0, shape(saw(88, .9, 10, .8) * (1 + .7 * sine(8, .9)) + band(noise(.9), 900, 3000) * .4, .03, .1), .5), (.8, decay(band(noise(.5), 50, 500), .2), 1.6))


def honk(): return room(shape(np.tanh(saw(311, .55, 16, .7) * (1 + .4 * sine(44, .55))), .015, .06), 1.2, .4)


def plot(): return seamless(band(noise(4), 1500, 4500) * .25 * (1 + sine(14, 4)) + saw(120, 4, 6, 1) * .12 + band(noise(4), 200, 500) * .15)


def flip(): return mix(.3, *[(k * .045, decay(band(noise(.05), 900, 5000), .015) + ring(900, WOOD, .05), .8) for k in range(5)])


def doorbell(): return room(mix(2.4, (0, ring(659, BELL, 1.6), .8), (.55, ring(523, BELL, 1.8), .8)), .8, .2)


def chain(): return room(mix(.9, *[(dice.uniform(0, .55), clang(dice.uniform(1500, 2800), .12, .5), dice.uniform(.2, .6)) for _ in range(22)]), .8, .2)


def cloth(): return shape(band(noise(1.1), 250, 2600) * (np.sin(np.linspace(0, np.pi, int(1.1 * RATE))) ** 2) * (1 + .7 * sine(13, 1.1)), .05, .3)


def splash(): return mix(.5, *[(dice.uniform(0, .2), decay(sine(slide(p := dice.uniform(400, 900), p * 1.8, .12), .12), .06), .6) for _ in range(6)])


def swell(): # A thing leaves the floor
    return shape(sum(sine(slide(f, f * 1.12, 1.6), 1.6, f) for f in (147, 196, 294)) * np.sin(np.linspace(0, np.pi, int(1.6 * RATE))) ** 1.5, .2, .4)


def pry(): return room(mix(.5, (0, decay(band(noise(.3), 300, 3000), .06), 1), (.05, clang(880, .3, .4), .3)), .6, .2)


ALL = {
    "lab_hangar_horn": horn, "loop_lab_hangar_doors": doors, "lab_hangar_door_stop": door_stop, "loop_lab_hangar_wind": wind, "loop_lab_hangar_hum": hum,
    "lab_hangar_breaker": breaker, "lab_hangar_trip": trip, "lab_hangar_coil": coil, "loop_lab_hangar_note": note, "loop_lab_hangar_ours": ours,
    "loop_lab_hangar_field": field, "lab_hangar_quench": quench, "loop_lab_hangar_crane": crane, "lab_hangar_hook": hook, "lab_hangar_setdown": setdown,
    "lab_hangar_clank_0": clank(740), "lab_hangar_clank_1": clank(1040), "lab_hangar_clank_2": clank(480), "lab_hangar_thump": thump, "loop_lab_hangar_torch": torch,
    "lab_hangar_shear": shear, "lab_hangar_bend": bend, "loop_lab_hangar_engine": engine, "lab_hangar_starter": starter, "lab_hangar_honk": honk,
    "loop_lab_hangar_plot": plot, "lab_hangar_flip": flip, "lab_hangar_doorbell": doorbell, "lab_hangar_chain": chain, "lab_hangar_cloth": cloth,
    "lab_hangar_splash": splash, "lab_hangar_swell": swell, "lab_hangar_pry": pry,
}
for name, make in ALL.items():
    if len(sys.argv) < 2 or name in sys.argv[1:]:
        save(name, make(), .6 if name.startswith("loop_") else .75)
