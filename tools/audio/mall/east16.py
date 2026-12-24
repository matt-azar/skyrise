"""Makes the sounds of the bookshop, the clock shop and the pet shop on level 16. Run it to make them again."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import numpy as np
from synth import *


def m(n, *p): return mix(n, *p)
def tick(low, high, fade=.012): return decay(band(noise(.06), low, high), fade)
def knock(f, s=.12): return ring(f, WOOD, s)


def squeak(a, b, c, sec=.22):
    n = int(sec * RATE); bend = np.concatenate([np.linspace(a, b, n // 2), np.linspace(b, c, n - n // 2)])
    x = sum(sine(bend * k, sec) / k for k in (1, 2, 3)); return shape(x + band(noise(sec), 2500, 8000) * .15, .012, .05)


def purr():
    s = 5.0; t = times(s); beat = (.5 + .5 * np.sin(2 * np.pi * 25 * t)) ** 3
    return seamless(band(noise(s), 60, 420) * beat * (.55 + .45 * np.sin(2 * np.pi * t / 2.0)), 1.0)


def ticking():
    s = 9.0; out = silence(s)
    for k in range(9): # Nine clocks, none quite together.
        rate = [.5, .5, .25, .5, .2, .4, .5, .25, 1.][k]; at = dice.uniform(0, .5); low = dice.uniform(500, 2600); loud = dice.uniform(.25, 1)
        a, b = tick(low, low * 2.2), tick(low * .8, low * 1.9)
        i = 0
        while at < s - .1: out += m(s, (at, a if i % 2 else b, loud)); at += rate; i += 1
    return seamless(out, 1.0)


def strike(f, kind, n=2.4): return room(ring(f, kind, n), .8, .2)


def rustle(k):
    s = .5 + .2 * k; x = band(noise(s), 1200, 7000); g = np.repeat(dice.random(int(s * 38) + 2) ** 2.5, RATE // 38)[:len(x)]
    return shape(x * g, .02, .1)


def cuckoo():
    def pipe(f, s): return shape(sine(f, s) + .25 * sine(f * 2, s) + band(noise(s), f * .8, f * 1.3) * .2, .02, .08)
    return room(m(1.0, (0, tick(300, 900, .03), .6), (.06, pipe(784, .26), .7), (.42, pipe(622, .42), .7)), .4, .15)


S = {}
S["mall_book_slide"] = lambda: m(.35, (0, shape(band(noise(.28), 400, 2600), .05, .12), .5), (.22, knock(240), .3))
S["mall_book_shut"] = lambda: m(.3, (0, decay(band(noise(.2), 90, 900), .05), 1), (0, tick(1500, 4000), .2))
S["loop_mall_ladder"] = lambda: seamless(band(noise(3.), 90, 500) * (.7 + .3 * np.sign(sine(5, 3.))) + band(noise(3.), 1500, 3000) * .12, .5)
S["mall_ladder_bell"] = lambda: strike(1980, BELL, 1.2)
S["mall_stamp"] = lambda: m(.9, *[(i * .05, tick(900, 3000, .01), .4) for i in range(9)], (.5, decay(band(noise(.25), 60, 700), .06), 1.4), (.7, tick(1800, 5000), .5))
S["loop_mall_purr"] = purr
S["mall_jingle"] = lambda: room(m(1.0, *[(t, ring(f, GLASS, .4), .5) for t, f in ((0, 3400), (.09, 3750), (.16, 3300), (.3, 3600), (.36, 3850))]), .4, .15)
S["loop_mall_ticking"] = ticking
S["mall_tick"] = lambda: m(.12, (0, tick(1400, 4200, .01), 1), (.003, knock(900, .06), .5))
S["mall_tock"] = lambda: m(.12, (0, tick(900, 2800, .012), 1), (.003, knock(620, .06), .5))
S["mall_strike_0"] = lambda: strike(262, BELL, 3.0)
S["mall_strike_1"] = lambda: strike(523, BELL, 2.2)
S["mall_strike_2"] = lambda: strike(1175, GLASS, 1.4)
S["mall_strike_3"] = lambda: strike(392, [(1, 1, .9), (2.76, .5, .5), (5.4, .2, .25)], 2.0)
S["mall_cuckoo"] = cuckoo
S["mall_winding"] = lambda: m(.6, *[(i * .06, m(.1, (0, tick(1200, 4500, .008), .8), (.002, ring(2100, METAL, .05), .2)), .8) for i in range(8)])
S["mall_metronome"] = lambda: m(.14, (0, knock(1050, .12), 1), (0, tick(1500, 4000, .008), .5))
S["mall_gear"] = lambda: m(.35, (0, ring(2400, METAL, .3), .35), (.02, tick(700, 2600, .02), .8))
S["loop_mall_movement"] = lambda: seamless(m(4., *[(i * .2 + .02, m(.1, (0, tick(1500, 5000, .007), 1), (0, ring(3100, METAL, .06), .15)), 1. if i % 2 else .7) for i in range(20)]), .4)
S["loop_mall_alarm"] = lambda: seamless(m(3., *[(b + i * .11, shape(sine(2050, .06) + .5 * sine(4100, .06), .003, .01), .5) for b in (0, 1, 2) for i in range(4)]), .5)
S["mall_till"] = lambda: room(m(1.0, (0, tick(300, 1800, .03), .8), (.05, ring(2350, BELL, .8), .5), (.08, shape(band(noise(.3), 150, 1500), .03, .12), .5), (.36, decay(band(noise(.15), 80, 700), .04), 1.2)), .3, .1)
S["mall_receiver"] = lambda: m(.3, (0, knock(420), .7), (.05, tick(600, 2500, .02), .8))
S["mall_blip"] = lambda: shape(sine(1000, .5), .01, .03)
for i, (a, b, c) in enumerate([(900, 1700, 1100), (1500, 2300, 1300), (520, 980, 430), (1250, 1500, 2100)]): S[f"mall_squeak_{i}"] = (lambda a=a, b=b, c=c, i=i: m(.5, (0, squeak(a, b, c, .2 + .05 * (i == 2)), 1), (.26, squeak(c, b * .8, a * .8, .14), .5)))
S["loop_mall_wheel"] = lambda: seamless(m(3.2, *[(i * .4 + .02, m(.35, (0, squeak(1500, 1750, 1450, .1), .18), (.1, shape(band(noise(.22), 500, 2500), .06, .1), .5), (.05, tick(700, 2200, .01), .5), (.2, tick(800, 2400, .01), .4)), 1) for i in range(8)]), .4)
for i in range(3): S[f"mall_rustle_{i}"] = (lambda i=i: rustle(i))


def tank():
    s = 7.; out = band(noise(s), 200, 900) * .12
    for _ in range(46): f = dice.uniform(380, 1200); d = dice.uniform(.04, .1); out += m(s, (dice.uniform(0, s - .2), decay(sine(slide(f, f * 1.7, d), d), d * .7), dice.uniform(.15, .5)))
    return seamless(out, 1.)


S["loop_mall_tank"] = tank
S["mall_nibble"] = lambda: m(.16, (0, decay(sine(slide(700, 1500, .07), .07), .04), 1), (.0, tick(1800, 5000, .008), .3))
S["mall_ball"] = lambda: m(.2, (0, decay(sine(slide(240, 130, .15), .15), .06), 1), (0, tick(400, 1500, .015), .6))
S["loop_mall_engrave"] = lambda: seamless((sum(sine(310 * k, 2.) / k for k in range(1, 7)) * .4 + band(noise(2.), 2500, 7000) * .5) * (.8 + .2 * sine(13, 2.)), .3)
S["mall_flap"] = lambda: m(1.1, (0, decay(band(noise(.2), 80, 600), .06), 1), (.3, decay(band(noise(.2), 80, 500), .05), .6), (.58, decay(band(noise(.15), 80, 450), .04), .35), (.84, decay(band(noise(.1), 80, 400), .03), .2), (.02, squeak(620, 700, 560, .25), .12))
S["mall_brush"] = lambda: shape(band(noise(.38), 900, 5000), .08, .2)
S["mall_kibble"] = lambda: m(.8, *[(dice.uniform(0, .6) ** 1.2, knock(dice.uniform(900, 2200), .06), dice.uniform(.2, .8)) for _ in range(46)])
S["mall_scratch"] = lambda: m(.9, *[(i * .15, shape(band(noise(.11), 1200, 5200), .02, .05), 1) for i in range(5)])
S["mall_latch"] = lambda: m(.25, (0, tick(900, 3500, .015), 1), (.09, ring(1600, METAL, .12), .4))
S["mall_sand"] = lambda: shape(band(noise(.5), 2500, 9000), .05, .3)

if __name__ == "__main__":
    for name, make in S.items():
        if len(sys.argv) < 2 or name in sys.argv[1:]: save(name, make())
