#!/usr/bin/env python3
"""Makes the sounds of the X-ray rooms: tools/audio/hospital_xray.py"""
from synth import *


def knock(pitch, seconds=.12, bright=3000):
    return ring(pitch, WOOD, seconds) * .7 + decay(band(noise(seconds), 200, bright), seconds * .3) * .6


def clank(pitch, seconds=.3):
    return ring(pitch, METAL, seconds) * .6 + decay(band(noise(seconds), 600, 5000), .03) * .5


def switch(): return mix(.16, (0, clank(1900, .1), .5), (.035, knock(620, .1), .7))
def dial(): return mix(.12, (0, knock(900, .09), .7), (.008, clank(2600, .07), .35))
def relay(): return mix(.5, (0, clank(520, .35), .9), (.02, knock(160, .25, 1200), 1.0), (.09, clank(780, .3), .35))
def clunk(): return mix(.7, (0, knock(95, .4, 700), 1.2), (.01, clank(310, .5), .5), (.13, clank(420, .3), .25))
def flicker(): return mix(.9, *[(t, clank(p, .12), v) for t, p, v in ((0, 3100, .4), (.09, 3300, .25), (.21, 3050, .4), (.37, 3200, .2))], (.42, shape(band(sine(120, .45) + .5 * sine(240, .45) + .3 * sine(360, .45), 80, 2000), .2, .2), .12))
def film(): return shape(band(noise(.32), 700, 5200) * (.35 + .65 * np.abs(sine(slide(9, 23, .32), .32))) + sine(slide(240, 160, .32), .32) * .25, .02, .12)
def clip(): return mix(.2, (0, clank(2400, .12), .6), (.05, knock(1100, .1), .5))
def cassette(): return mix(.55, (0, knock(300, .2), .7), (.09, clank(1500, .2), .6), (.21, clank(1750, .2), .5), (.23, knock(210, .2), .6))
def cassette_open(): return mix(.6, (0, clank(1600, .2), .6), (.1, clank(1400, .2), .6), (.2, shape(band(noise(.3), 300, 2500), .05, .2), .3))
def drawer(): return mix(.8, (0, shape(band(noise(.5), 150, 1600) * (.6 + .4 * sine(31, .5)), .08, .15), .5), (.47, clank(420, .28), .6), (.47, knock(140, .25, 900), .8))
def drop(): return mix(.35, (0, knock(180, .3, 1400), 1), (.02, knock(420, .15), .4))
def tock(): return mix(.12, (0, knock(1400, .08), .6), (.004, clank(3000, .06), .3))
def ding(): return ring(1760, BELL, 1.6)
def hatch(): return mix(.9, (0, shape(band(noise(.4), 200, 2200), .05, .1), .35), (.38, clank(260, .4), .7), (.4, knock(110, .3, 800), .9))
def right(): return mix(1.4, (0, ring(988, BELL, 1.1), .5), (.12, ring(1318, BELL, 1.2), .6))
def wrong(): return mix(.5, (0, knock(220, .3), .8), (.14, knock(174, .3), .8))
def lift(): return mix(.8, (0, shape(band(noise(.7), 500, 4500), .05, .5), .25), *[(t, decay(sine(slide(p, p * 1.6, .06), .06), .05), .35) for t, p in ((.18, 700), (.33, 900), (.41, 640), (.57, 1040))])


def rustle(): return shape(band(noise(.45), 900, 6000) * np.abs(sine(11, .45)) ** 2, .03, .2)
def jingle(): return mix(.8, *[(dice.uniform(0, .45), ring(dice.uniform(2400, 4800), METAL, .3), dice.uniform(.2, .5)) for _ in range(14)])
def rattle(): return mix(.7, *[(i * .06 + dice.uniform(0, .02), knock(dice.uniform(300, 800), .1), dice.uniform(.3, .8)) for i in range(9)])
def tinkle(): return mix(.9, *[(i * .09, ring(dice.uniform(3200, 4200), GLASS, .3), .3) for i in range(6)])
def growl(): return shape(sine(slide(190, 120, .9), .9) * (.5 + .5 * sine(27, .9)) + band(noise(.9), 150, 500) * .3, .08, .3)
def notes(): return mix(1.6, *[(i * .17, ring(hertz(n), [(1, 1, .8), (3.0, .25, .3), (5.9, .1, .1)], .9), .4) for i, n in enumerate((76, 83, 80, 88, 85, 92))])
def reed(): return shape(sum(np.sign(sine(f, .5)) for f in (523, 659, 784)) * .2, .06, .2)
def sea(): return shape(band(noise(1.6), 300, 1400) * (.4 + .6 * np.linspace(0, 1, int(1.6 * RATE)) ** 2), .5, .5)


def loop_rotor():
    n = 3.0
    x = sine(116, n) * .5 + sine(232, n) * .3 + sine(464, n) * .16 + sine(1160, n) * .05 + band(noise(n), 300, 1800) * .10
    return seamless(np.concatenate([x, x])[: int(4 * RATE)] * (1 + .06 * sine(4, 4.0)), 1.0)


def loop_beam():
    t = 3.0
    x = sum(sine(120 * k, t) * a for k, a in ((1, .5), (2, .7), (3, .3), (4, .45), (6, .3), (9, .12), (14, .08)))
    return seamless((x + band(noise(t), 2000, 7000) * .12 * (sine(120, t) > .2)), .5)


def loop_transformer(): return seamless(sine(120, 4) * .6 + sine(240, 4) * .35 + sine(360, 4) * .12 + band(noise(4), 80, 300) * .12, 1.0)
def loop_slosh():
    t = 4.0
    x = band(noise(t), 250, 1500) * (.15 + .85 * np.abs(sine(.5, t)) ** 2)
    for _ in range(16):
        at, p = dice.uniform(0, 3.7), dice.uniform(420, 1100)
        x += mix(t, (at, decay(sine(slide(p, p * 1.5, .08), .08), .06), .3))
    return seamless(x, .8)


def loop_wire(): return seamless(band(noise(4), 300, 5000) * .3 + sine(60, 4) * .1 + sine(1000 * 1.0, 4) * .004, 1.0)


for made in (switch, dial, relay, clunk, flicker, film, clip, cassette, cassette_open, drawer, drop, tock, ding, hatch, right, wrong, lift, rustle, jingle, rattle, tinkle, growl, notes, reed, sea):
    save("hospital_xray_" + made.__name__, made(), .55)
for made in (loop_rotor, loop_beam, loop_transformer, loop_slosh, loop_wire):
    save("loop_hospital_xray_" + made.__name__[5:], made(), .45)
