#!/usr/bin/env python3
"""Makes the sounds of the bower, the still pool and the white room in art/sounds.

  tools/audio/moby_bower.py          Make whatever is missing
  tools/audio/moby_bower.py NAME     Make these again
"""
import sys

from synth import *


def swell(seconds, power=1.0): return np.sin(np.linspace(0, np.pi, int(seconds * RATE))) ** power
def rub(seconds, low, high, power=1.0): return band(noise(seconds), low, high) * swell(seconds, power)
def knock(pitch, loud=1.0, seconds=0.4): return (ring(pitch, WOOD, seconds, 0.02) + 0.35 * decay(band(noise(seconds), 300, 2600), 0.03)) * loud
def wander(seconds, low, high, points=12):
    """A slow random line between two values."""
    n = int(seconds * RATE)
    return np.interp(np.linspace(0, points - 1, n), np.arange(points), dice.uniform(low, high, points))


def click(seconds=0.03, pitch=2400): return decay(band(noise(seconds), pitch * 0.6, pitch * 1.7), 0.012, 0.0004)
def moan(seconds, path, depth=0.0):
    """A whale's low voice along a line of pitches."""
    n = int(seconds * RATE)
    pitch = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(path)), path) * (1 + depth * np.sin(2 * np.pi * 4.2 * times(seconds))[:n])
    return (sine(pitch, seconds) + 0.42 * sine(pitch * 2.0, seconds) + 0.16 * sine(pitch * 3.01, seconds) + 0.05 * sine(pitch * 5.0, seconds)) * swell(seconds, 0.7)


def under(x, seconds=2.6, wet=0.7): return room(band(x, None, 1500), seconds, wet, 900)


# --- The bower ---

def loop_moby_bower_hum():
    """The weaver-god at his loom: a drone of wings and leaves, with a slow shuttle in it."""
    long = 17.0
    out = silence(long)
    for pitch, loud in ((98, .5), (147.2, .34), (196.5, .26), (294.6, .12), (392, .05)):
        out += sine(pitch * (1 + .004 * np.sin(2 * np.pi * times(long) * dice.uniform(.08, .2))), long, dice.uniform(0, 6)) * loud * wander(long, .55, 1.0)
    wings = band(noise(long), 180, 900) * (0.6 + 0.4 * np.sin(2 * np.pi * 147 * times(long))) * wander(long, .1, .35)
    leaves = band(noise(long), 2200, 7500) * wander(long, .01, .09, 20)
    for i in range(8):
        out += mix(long, (0.6 + i * 2.0, rub(0.7, 500, 1900, 1.5), 0.12), (1.3 + i * 2.0, knock(190), 0.09))
    return seamless(out * 0.6 + wings + leaves, 1.0)


def moby_bower_voices():
    """Outside it, the thousand voices that were there all the time, and are going away."""
    long = 5.5
    out = silence(long)
    for i in range(60):
        start, n = dice.uniform(0, 3.6), dice.uniform(0.12, 0.4)
        base = dice.choice([110, 130, 165, 196, 220, 247])
        vowel = dice.uniform(400, 1100)
        voice = np.sign(sine(base * dice.uniform(.97, 1.03), n)) * 0.3 + noise(n) * 0.25
        out += mix(long, (start, band(voice, vowel * .8, vowel * 1.35) * swell(n), dice.uniform(.3, 1) * (1 - start / 4.2)))
    return room(shape(out, .3, .8), 2.2, .7, 2600)


def moby_bower_spout():
    long = 3.4
    t = times(long)
    blow = band(noise(long), 260, 5200) * np.minimum(t / .12, 1) * np.exp(-np.maximum(t - .5, 0) * 2.0)
    hollow = band(noise(long), 90, 420) * np.minimum(t / .2, 1) * np.exp(-np.maximum(t - .6, 0) * 1.6)
    spit = sum(mix(long, (dice.uniform(0, 1.6), click(.03, dice.uniform(1500, 5000)), dice.uniform(.1, .5))) for _ in range(26))
    return room(blow + hollow * 1.4 + spit * .5, 1.2, .3)


def moby_bower_rod(): return mix(.9, (0, knock(420), .7), (.13, rub(.5, 900, 3200, .7), .35), (.62, knock(520), .5))
def moby_bower_yardsticks():
    out = silence(1.7)
    for start in np.sort(dice.uniform(0, 1.2, 9)):
        out += mix(1.7, (start, knock(dice.uniform(700, 1250), seconds=.25), dice.uniform(.4, 1)))
    return room(out, 1.1, .5, 3500)


def moby_bower_cut(): return mix(.9, (0, rub(.16, 1800, 7000), .6), (.2, rub(.17, 1700, 6500), .7), (.42, decay(band(noise(.2), 700, 5000), .05), 1.2), (.44, knock(330), .5))
def moby_bower_leaves(): return sum(mix(1.3, (dice.uniform(0, .8), rub(dice.uniform(.08, .35), 1800, 9000), dice.uniform(.2, .7))) for _ in range(16))
def moby_bower_ladder(): return mix(1.9, *[(i * .36, knock(150 + 17 * i, .8) + mix(.4, (.05, sine(slide(520, 380, .22), .22) * swell(.22) * .12, 1)), 1) for i in range(5)])
def moby_bower_jaw():
    long = 5.0
    creak = silence(long)
    for i in range(6):
        n = .55
        pulses = np.sign(np.sin(2 * np.pi * np.cumsum(slide(38, 70, n)) / RATE)) * noise(n)
        creak += mix(long, (.1 + i * .78, band(pulses, 300, 1500) * swell(n), .4 * .8 ** i))
    return room(creak + mix(long, *[(.2 + .11 * i, knock(dice.uniform(900, 1500), seconds=.2), .25 * .8 ** i) for i in range(8)]), 1.4, .35)


def moby_bower_whisper():
    long = .75
    out = silence(long)
    for start, n, low, high in ((0, .13, 3000, 7500), (.16, .14, 900, 2600), (.33, .1, 2500, 6500), (.46, .2, 700, 2100)):
        out += mix(long, (start, rub(n, low, high), .8))
    return room(out, .9, .5, 5000)


def moby_bower_knock():
    long = 3.4
    out = silence(long)
    for i in range(6):
        out += mix(long, (0.0 + i * .42, band(knock(235 * .96 ** i, seconds=.5), None, 2600 * .78 ** i), .72 ** i), (.17 + i * .42, band(knock(225 * .96 ** i, seconds=.5), None, 2600 * .78 ** i), .6 * .72 ** i))
    return room(out, 1.8, .5, 1800)


def moby_bower_yarn(): return rub(.35, 1200, 5200) * .7 + mix(.35, (.1, rub(.2, 2600, 8000), .5))
def moby_bower_shuttle(): return mix(.62, (0, knock(520, .4, .2), .6), (.04, rub(.34, 700, 3600, .8), .8), (.36, knock(610, seconds=.25), .7))
def moby_bower_sword(): return mix(.5, (0, rub(.09, 900, 4500), .3), (.08, knock(165), 1.2), (.08, decay(band(noise(.3), 200, 1500), .07), .8))
def moby_bower_marble(): return mix(.2, (0, ring(2350, [(1, 1, .04), (2.6, .5, .02)], .15), 1), (0, click(.02, 3800), .8))
def moby_bower_rattle(): return mix(1.3, *[(s, moby_bower_marble(), dice.uniform(.3, 1)) for s in np.sort(dice.uniform(0, 1, 16) ** 1.3)])


# --- The pool ---

def loop_moby_bower_lap():
    long = 14.0
    out = band(noise(long), 90, 420) * wander(long, .02, .10, 10)
    for i in range(15):
        n = dice.uniform(.35, .9)
        out += mix(long, (dice.uniform(0, long - 1), band(noise(n), 240, 1300) * swell(n, 1.6), dice.uniform(.08, .3)))
    for i in range(22):
        f = dice.uniform(380, 900)
        out += mix(long, (dice.uniform(0, long - .3), decay(sine(slide(f, f * 1.7, .12), .12), .06, .006), dice.uniform(.03, .16)))
    return seamless(room(out, 1.6, .5, 2200, tail=False), 1.0)


def loop_moby_bower_scratch():
    long = 5.8
    out = silence(long)
    for i in range(20):
        out += mix(long, (i * .285, rub(.27, 350 if i % 2 else 450, 1900, .8), dice.uniform(.6, 1)))
    return seamless(out, .1)


def loop_moby_bower_armada():
    """The outer circles of the herd going round, a long way off."""
    long = 21.0
    out = band(noise(long), 28, 120) * wander(long, .4, 1.0, 9)
    for i in range(9):
        n = dice.uniform(2.0, 3.6)
        out += mix(long, (dice.uniform(0, long - 4), moan(n, dice.uniform(48, 95, 4), .02), dice.uniform(.08, .22)))
    for _ in range(9):
        start = dice.uniform(0, long - 3)
        for k in range(dice.integers(4, 9)):
            out += mix(long, (start + k * .24, band(click(.03, 1500), None, 1900), .22))
    return seamless(under(out, 2.8, .8)[: int(long * RATE)], 1.5)


def moby_bower_dip():
    out = mix(1.2, (0, band(noise(.4), 400, 3500) * np.exp(-times(.4) * 14), .5))
    for i in range(9):
        f = dice.uniform(420, 1100)
        out += mix(1.2, (dice.uniform(.02, .8), decay(sine(slide(f, f * 1.8, .1), .1), .05, .005), dice.uniform(.1, .4)))
    return room(out, 1.0, .3)


def moby_bower_hum():
    n = 2.1
    t = times(n)
    pitch = 138 * (1 + .006 * np.sin(2 * np.pi * 5 * t)) * np.interp(t, [0, .25, 1.4, 2.1], [.96, 1, 1, .97])
    tone = sum(sine(pitch * k, n) * a for k, a in ((1, 1), (2, .45), (3, .16), (4, .05)))
    return room(shape(tone + band(noise(n), 200, 700) * .04, .18, .5), 1.2, .3)


def moby_bower_tap(): return room(mix(.6, (0, knock(205), 1), (0, sine(slide(120, 85, .3), .3) * np.exp(-times(.3) * 18), .7)), .9, .3)
def moby_bower_rise():
    n = 2.0
    return room(rub(n, 160, 1500, 1.4) * .8 + mix(n, *[(dice.uniform(.3, 1.6), decay(sine(slide(f, f * 1.8, .1), .1), .05, .005), .3) for f in dice.uniform(300, 900, 14)]), 1.2, .4)


def moby_bower_blow():
    long = 2.6
    t = times(long)
    burst = band(noise(long), 300, 4600) * np.minimum(t / .02, 1) * np.exp(-t * 3.4)
    air = band(noise(long), 170, 800) * np.minimum(t / .05, 1) * np.exp(-t * 2.4)
    drops = sum(mix(long, (.5 + dice.uniform(0, 1.6) ** 1.2, click(.03, dice.uniform(1500, 4200)), dice.uniform(.05, .25))) for _ in range(28))
    gasp = mix(long, (1.0, rub(.7, 350, 1500, 1.2), .25))
    return room(burst + air + drops * .7 + gasp, 1.3, .35)


def moby_bower_answer(): return under(moan(3.0, [92, 118, 126, 104, 84], .015), 3.0, .8)
def moby_bower_click(): return room(mix(.35, (0, click(.05, 1300), 1), (0, sine(slide(310, 170, .12), .12) * np.exp(-times(.12) * 40), .9), (.012, click(.03, 2100), .4)), 1.8, .45, 1800)


# --- The white room ---

def loop_moby_bower_white():
    """Wind over a great deal of snow, heard from indoors."""
    long = 18.0
    out = band(noise(long), 150, 600) * wander(long, .15, .7, 9)
    for centre in (700, 1050):
        out += band(noise(long), centre * .93, centre * 1.07) * wander(long, 0, .5, 11)
    return seamless(out + band(noise(long), 4000, 9000) * wander(long, 0, .03, 14), 1.5)


def moby_bower_hooves():
    long = 5.5
    out = silence(long)
    for herd in range(5):
        start, gait = dice.uniform(0, .5), dice.uniform(.50, .58)
        for i in range(9):
            for beat in (0, .13, .24):
                at = start + i * gait + beat
                fade = np.exp(-((at - 1.9) / 1.5) ** 2)
                out += mix(long, (at, decay(band(noise(.2), 60, 340), .07), fade * dice.uniform(.5, 1)), (at, knock(95, seconds=.2), fade * .5))
    return room(band(out, None, 700), 1.6, .4, 900)


def moby_bower_wing(): return mix(1.7, (0, rub(.6, 120, 900, 1.3), 1), (.8, rub(.7, 110, 800, 1.3), .7), (.1, rub(.4, 1500, 5000), .1))
def moby_bower_milk():
    long = 6.0
    out = sum(mix(long, (s, band(noise(n), 60, 420) * swell(n, 1.4), a)) for s, n, a in ((0, 2.2, 1), (1.5, 2.4, .8), (3.2, 2.6, .5)))
    return room(out + mix(long, (.1, rub(1.0, 500, 1800), .12)), 2.0, .5, 900)


def moby_bower_robe(): return mix(1.7, *[(s, decay(band(noise(.4), 70, 700), .16, .01) * 1.3 + rub(.4, 900, 3800) * .3, a) for s, a in ((0, 1), (.36, .8), (.74, .55))])
def moby_bower_snort():
    long = 1.9
    out = silence(long)
    for s, n, a in ((0, .28, 1), (.42, .5, .8)):
        flutter = .55 + .45 * np.sign(np.sin(2 * np.pi * 27 * times(n)))
        out += mix(long, (s, band(noise(n), 260, 2300) * band(flutter, None, 200) * swell(n, .6), a))
    return room(out + mix(long, (.95, knock(140), .8), (1.16, knock(128), .7), (1.45, knock(150), .5)), .9, .3)


def moby_bower_pat(): return mix(.7, (0, decay(band(noise(.2), 90, 650), .05), 1), (.24, decay(band(noise(.2), 90, 600), .05), .8))
def moby_bower_veil(): return mix(4.3, (0, rub(1.1, 1500, 6500, 1.3), .5), (2.7, rub(1.4, 1200, 5200, 1.3), .4), (0, rub(1.2, 250, 900), .1))
def moby_bower_pebble(): return mix(.5, (0, ring(1750, [(1, 1, .05), (2.3, .5, .03), (4.4, .3, .02)], .3), 1), (.07, ring(1900, [(1, 1, .04)], .2), .35), (.12, ring(1980, [(1, 1, .03)], .2), .2))
def moby_bower_halyard():
    long = 2.4
    out = sum(mix(long, (i * .36, rub(.3, 500, 2600), .5)) for i in range(6))
    for i in range(6):
        out += mix(long, (i * .36 + .1, sine(slide(900, 760, .14), .14) * swell(.14), .10))
    return out + mix(long, *[(s, decay(band(noise(.3), 100, 900), .09, .008), .6) for s in (.7, 1.2, 1.6, 2.0)])


def moby_bower_globe(): return mix(1.1, *[(i * .13, rub(.12, 700, 3600), .5) for i in range(5)], (.05, ring(2900, GLASS, .5), .1), (.7, knock(700, seconds=.2), .4))
def moby_bower_wind(): return mix(.8, *[(i * .055, click(.02, 3000) + .3 * ring(1400, METAL, .02), .7) for i in range(12)])
def tine(note, loud=1.0):
    pitch = 440 * 2 ** ((note - 69) / 12)
    return ring(pitch, [(1, 1, 1.5), (2.0, .16, .6), (6.27, .14, .12), (.5, .1, .3)], 1.8) * loud


# "The ribs and terrors in the whale" was sung to no tune the book names. This one is ours.
TUNE = [(0, 81), (1, 84), (2, 83), (3, 76), (4.5, 79), (5, 81), (6, 76), (8, 77), (9, 81), (10, 79), (11, 72), (12.5, 74), (13, 76), (14, 71),
        (16, 81), (17, 84), (18, 88), (19, 83), (20.5, 86), (21, 84), (22, 81), (24, 77), (25, 79), (26, 81), (27, 76), (28.5, 74), (29, 71), (30, 69)]
BASS = [(0, 57), (2, 64), (4, 55), (6, 60), (8, 53), (10, 60), (12, 55), (14, 59), (16, 57), (18, 64), (20, 52), (22, 57), (24, 53), (26, 57), (28, 52), (30, 57)]


def box(notes): return room(mix(27.0, *[(.1 + b * .78 * (1 + .003 * b), tine(n), dice.uniform(.8, 1) * (.55 if n < 69 else 1)) for b, n in notes]), 1.0, .22, 6000)
def moby_bower_music_1(): return box(TUNE + BASS)
def moby_bower_music_2(): return box([q for i, q in enumerate(TUNE) if i in (0, 3, 7, 13, 18, 27)])
def moby_bower_lamp(): return mix(.5, *[(i * .06, click(.02, 1900), .5) for i in range(5)], (.3, decay(band(noise(.2), 200, 1200), .08), .3))
def moby_bower_scrape(): return mix(1.3, (0, rub(.5, 900, 4200, .6), .8), (.6, rub(.55, 800, 3900, .6), .7))
def moby_bower_brush(): return rub(.34, 1100, 5200, .8)
def moby_bower_salt(): return mix(.8, *[(dice.uniform(0, .35) + s, click(.02, dice.uniform(1300, 4200)), dice.uniform(.15, .7)) for s in (0,) for _ in range(46)], (.05, rub(.3, 200, 900), .4))


if __name__ == "__main__":
    asked = sys.argv[1:]
    for name, make in list(globals().items()):
        if "moby_bower_" in name and callable(make) and (name in asked if asked else not (OUT / f"{name}.ogg").exists()):
            save(name, make(), quality=1 if name.startswith("loop_") else 2)
            print(name)
