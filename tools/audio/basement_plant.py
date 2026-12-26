#!/usr/bin/env python3
"""Makes the sounds of the machine halls, as art/sounds/plant_*.ogg, and lists them in docs/assets.csv.

  tools/audio/basement_plant.py                Make whatever is missing
  tools/audio/basement_plant.py plant_whistle  Make these again
"""
import csv
import sys

from synth import *

IRON = [(1, 1, .5), (1.58, .7, .4), (2.24, .5, .3), (2.92, .45, .22), (4.16, .3, .12), (6.1, .2, .06)]


def thump(high, low, seconds, fade):
    return decay(sine(slide(high, low, seconds), seconds), fade)


def puff(seconds, low, high, fade):
    return decay(band(noise(seconds), low, high), fade, .012)


# Machines that run

def loop_plant_generator():
    t = times(4)
    x = sum(np.sin(2 * np.pi * f * t + p) * a for f, a, p in ((60, .9, 0), (120, .7, 1), (180, .3, 2), (240, .32, .4), (360, .14, 1.2), (480, .1, 3), (720, .05, 2)))
    return x * (1 + .06 * np.sin(2 * np.pi * .5 * t)) + seamless(band(noise(5), 90, 700), 1) * .5


def loop_plant_engine():
    """Two turns of a big slow engine: a breath out at each end of the stroke."""
    x = seamless(band(noise(3.2), 60, 400), .8) * .16
    for i in range(4):
        at = i * .6 + .02
        for start, sound, loud in ((at, puff(.42, 130, 1500, .3), .8), (at + .02, thump(74, 42, .3, .22), .9), (at + .27, ring(310 + 30 * (i % 2), IRON, .2), .1), (at + .3, puff(.12, 900, 4000, .06), .12)):
            j = int(start * RATE)
            n = min(len(sound), len(x) - j)
            x[j:j + n] += sound[:n] * loud
            x[:len(sound) - n] += sound[n:] * loud
    return x


def loop_plant_whine():
    t = times(4)
    x = sum(np.sin(2 * np.pi * f * t + .4 * np.sin(2 * np.pi * 3 * t)) * a for f, a in ((880, 1), (884, .6), (1760, .3), (2640, .12), (440, .5)))
    return x * .6 + seamless(band(noise(5), 700, 3000), 1) * .35


def loop_plant_fire():
    x = band(noise(6), 60, 420) * (.8 + .2 * band(noise(6), None, 6) / .02 * .1)
    for _ in range(70):
        i = int(dice.random() * (len(x) - 4000))
        pop = decay(band(noise(.05), 700, 6000), .012)
        x[i:i + len(pop)] += pop * dice.uniform(.05, .5)
    return seamless(x, 1)


def loop_plant_steam():
    return seamless(band(noise(4), 2200, 11000) + band(noise(4), 500, 1600) * .25, 1)


def loop_plant_pipe():
    """An organ pipe blown with steam. The script changes its pitch: this is C, 261.6 Hz."""
    t = times(4)
    f = 261.75
    x = sum(np.sin(2 * np.pi * f * k * t + .25 * np.sin(2 * np.pi * 5 * t)) * a for k, a in ((1, 1), (2, .42), (3, .3), (4, .12), (5, .08)))
    return x + seamless(band(noise(5), 400, 5000), 1) * .28


def loop_plant_squeak():
    x = silence(1.6)
    for at, p, loud in ((.1, 1450, 1), (.34, 1250, .6), (.92, 1520, .9), (1.18, 1290, .5)):
        n = .2
        chirp = shape(sine(slide(p, p * 1.22, n) + 40 * np.sin(2 * np.pi * 60 * times(n)), n) + .4 * sine(slide(p * 2.02, p * 2.4, n), n), .03, .09)
        i = int(at * RATE)
        x[i:i + len(chirp)] += chirp * loud
    return x


def loop_plant_unknown():
    """Nobody knows what it does. A slow breath with a chord inside."""
    t = times(8)
    x = sum(np.sin(2 * np.pi * f * t + p) * a * (1 + .5 * np.sin(2 * np.pi * t / 8 * k + p)) for f, a, p, k in ((41.25, 1, 0, 1), (55, .8, 1, 2), (82.5, .5, 2, 1), (123.75, .22, 3, 3), (164.875, .12, 4, 2), (330, .05, 5, 1)))
    for i in range(8):
        tick = ring(1900 if i % 4 else 1500, GLASS, .3)
        j = int((i + .5) * RATE)
        x[j:j + len(tick)] += tick * .12
    return x


def loop_plant_crane():
    t = times(3)
    x = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((96, 1), (192, .6), (288, .4), (384, .2), (1152, .05)))
    return x * .5 + seamless(band(noise(4), 150, 1800) * (1 + .5 * np.sign(sine(13, 4))), 1) * .5


def loop_plant_shaft():
    x = seamless(band(noise(5), 80, 900), 1) * .3
    for i in range(10):
        slap = decay(band(noise(.12), 200, 2200), .05)
        j = int((i * .4 + .1) * RATE)
        x[j:j + len(slap)] += slap * (.35 if i % 5 else .7)
    t = times(4)
    return x + np.sin(2 * np.pi * 48 * t) * .15


def loop_plant_grind():
    return seamless(band(noise(3), 1800, 9000) * (1 + .3 * sine(47, 3)) + sine(2350, 3) * .1 + band(noise(3), 200, 900) * .3, .8)


def loop_plant_drill():
    t = times(3)
    return sum(np.sin(2 * np.pi * f * t) * a for f, a in ((110, 1), (220, .7), (331, .4), (662, .3), (1324, .1))) * .4 + seamless(band(noise(4), 600, 5000), 1) * .35


def loop_plant_hoist():
    t = times(3)
    x = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((50, 1), (100, .6), (150, .4), (300, .2))) * .5 + seamless(band(noise(4), 60, 700), 1) * .7
    for i in range(6):
        knock = ring(140, WOOD, .2)
        j = int((i * .5 + .2) * RATE)
        x[j:j + len(knock)] += knock * .25
    return x


def loop_plant_pump():
    """One double stroke of a steam pump."""
    x = seamless(band(noise(3), 90, 500), .6) * .15
    for at, p in ((.1, 1), (1.3, .85)):
        for start, sound, loud in ((at, puff(.8, 200, 2400, .55), .6), (at + .75, ring(230 * p, IRON, .3), .5), (at + .78, thump(120, 55, .25, .12), .6)):
            j = int(start * RATE)
            n = min(len(sound), len(x) - j)
            x[j:j + n] += sound[:n] * loud
    return x


def loop_plant_chiller():
    t = times(4)
    return sum(np.sin(2 * np.pi * f * t) * a for f, a in ((58, 1), (116, .6), (174, .35), (696, .08))) * .6 + seamless(band(noise(5), 300, 2500), 1) * .5


# Switches

def plant_knife():
    return room(mix(.8, (0, decay(band(noise(.05), 900, 7000), .02), .8), (.01, ring(620, IRON, .4), .5), (.06, thump(160, 60, .25, .1), .9), (.05, ring(1420, METAL, .3), .3)), 1.2, .3)


def plant_spark():
    buzz = band(noise(.4), 1200, 10000) * (np.sign(sine(120, .4)) * .5 + .5)
    return mix(.7, (0, decay(buzz, .3), 1), (0, decay(band(noise(.05), 3000), .02), .8))


def plant_breaker():
    return room(mix(1.4, (0, ring(180, IRON, .5), .6), (.05, thump(110, 34, .6, .4), 1.2), (.05, decay(band(noise(.4), 100, 3000), .12), .8), (.12, ring(430, IRON, .5), .3)), 2.2, .45, 2500)


def plant_trip():
    return room(mix(1.6, (0, thump(200, 40, .6, .3), 1.2), (0, decay(band(noise(.6), 200, 9000), .2), 1), (.03, plant_spark(), .7), (.2, ring(300, IRON, .6), .5)), 2, .4)


def plant_bank():
    """A row of lamps going out, far up."""
    return room(mix(.7, (0, thump(130, 60, .3, .12), 1), (0, decay(band(noise(.08), 300, 3500), .03), .8), (.05, ring(260, IRON, .35), .25)), 2.4, .5, 2200)


def plant_relay():
    return mix(.2, (0, ring(1700, WOOD, .08), 1), (.02, decay(band(noise(.04), 1500, 8000), .01), .8))


def plant_detent():
    return mix(.2, (0, ring(900, METAL, .12), .6), (0, decay(band(noise(.04), 700, 4000), .015), .8))


# Steam and iron

def plant_valve():
    x = band(noise(.5), 500, 3500) * (.5 + .5 * np.sign(sine(26, .5)))
    return mix(.7, (0, shape(x, .05, .1), .35), (0, shape(sine(slide(420, 520, .5), .5) * (1 + .5 * sine(33, .5)), .1, .1), .2), (.45, ring(500, IRON, .2), .3))


def plant_hiss():
    n = 1.8
    x = band(noise(n), 1800, 12000) * np.concatenate([np.linspace(0, 1, int(.05 * RATE)), np.linspace(1, 0, int(n * RATE) - int(.05 * RATE)) ** 1.7])
    return x + band(noise(n), 300, 900) * np.linspace(.4, 0, int(n * RATE)) ** 2


def whistle(seconds):
    t = times(seconds)
    rise = 1 - .12 * np.exp(-t * 9)
    x = sum(sine(f * rise * (1 + .003 * np.sin(2 * np.pi * 5.3 * t + f)), seconds) * a for f, a in ((311, 1), (392, .9), (466, .8), (622, .35), (784, .25), (932, .15), (1244, .1)))
    return x * .6 + band(noise(seconds), 700, 7000) * .55


def loop_plant_whistle():
    return seamless(whistle(4)[int(.6 * RATE):], .8)


def plant_whistle_end():
    n = .9
    x = whistle(n) * np.linspace(1, 0, int(n * RATE)) ** 2
    return room(x, 3.2, .8, 2600)


def plant_shovel():
    x = band(noise(.6), 900, 7000) * (.4 + .6 * np.abs(band(noise(.6), None, 40)) / .04)
    return mix(1, (0, shape(x, .04, .2), .7), (0, ring(740, IRON, .5), .3), *[(.1 + i * .06, ring(dice.uniform(700, 1900), WOOD, .08), .3) for i in range(7)])


def plant_throw():
    x = [(.12 + dice.random() * .5, ring(dice.uniform(300, 1500), WOOD, .1), dice.uniform(.2, .7)) for _ in range(26)]
    return room(mix(1.2, (0, shape(band(noise(.35), 500, 4000), .1, .15), .4), (.4, puff(.7, 80, 700, .5), .8), *x), .8, .25)


def plant_door_open():
    creak = shape(sine(slide(210, 300, .7) + 60 * band(noise(.7), None, 30) / .03, .7) * (.5 + .5 * np.sign(sine(41, .7))), .05, .2)
    return room(mix(1.2, (0, ring(410, IRON, .4), .8), (.12, band(creak, 200, 3000), .3), (.7, ring(230, IRON, .6), .7), (.7, thump(100, 45, .3, .15), .8)), 1.4, .3)


def plant_door_close():
    return room(mix(1.1, (0, thump(120, 40, .4, .2), 1), (0, ring(250, IRON, .8), .9), (.02, decay(band(noise(.1), 300, 5000), .03), .7), (.25, ring(560, IRON, .3), .5)), 1.6, .35)


def plant_hammer():
    return mix(.5, (0, ring(1180, IRON, .4), .8), (0, decay(band(noise(.04), 1200, 9000), .012), 1), (0, thump(180, 80, .12, .05), .6))


def plant_clang():
    return room(mix(1.6, (0, ring(330, IRON, 1.2), 1), (.01, decay(band(noise(.1), 400, 6000), .03), .7), (.14, ring(350, IRON, .7), .3)), 2, .4)


def plant_land():
    return room(mix(1, (0, thump(90, 32, .5, .28), 1.3), (0, decay(band(noise(.3), 80, 1800), .09), .9), (.05, ring(190, IRON, .4), .35)), 1.8, .35, 2000)


def plant_chain():
    return mix(.8, *[(i * .07 + dice.uniform(0, .02), ring(dice.uniform(1500, 2600), METAL, .12), .5) for i in range(9)])


def plant_oil():
    return mix(.9, *[(i * .2, ring(620 - 40 * i, [(1, 1, .09), (2.2, .4, .04)], .15), .8) for i in range(4)], (.02, shape(band(noise(.8), 200, 900), .1, .3), .15))


def plant_vise():
    return mix(.8, *[(i * .11, ring(520 + 20 * i, IRON, .08), .4) for i in range(6)], (.66, ring(260, IRON, .14), .9))


def plant_gauge_tap():
    return mix(.25, (0, ring(2100, GLASS, .15), .7), (0, ring(700, WOOD, .08), .6))


# Paper, words and small things

def plant_punch():
    return mix(.6, (0, ring(480, IRON, .1), .7), (.05, thump(150, 70, .15, .06), 1), (.05, decay(band(noise(.06), 500, 5000), .02), .9), (.12, ring(2600, BELL, .5), .6))


def plant_crank():
    return mix(1, *[(i * .045, ring(900 + 60 * (i % 3), WOOD, .04), .5) for i in range(18)], (.05, shape(sum(ring(p, BELL, .8) for p in (2100, 2640)) * (.5 + .5 * np.sign(sine(18, .8))), .02, .1), .25))


def plant_receiver():
    return mix(.4, (0, ring(520, WOOD, .12), 1), (.06, ring(1250, METAL, .15), .3))


def plant_murmur():
    """Somebody talking at the other end, too far away for words."""
    out = silence(3)
    at = .1
    while at < 2.6:
        n = dice.uniform(.09, .24)
        f = dice.uniform(105, 150)
        x = sum(sine(slide(f, f * dice.uniform(.86, 1.12), n) * k, n) / k ** .7 for k in range(1, 14))
        formant = dice.uniform(420, 800)
        x = band(x, formant * .7, formant * 1.4) + band(x, 1300, 1900) * .3
        i = int(at * RATE)
        x = shape(x, .02, .04)[:len(out) - i]
        out[i:i + len(x)] += x
        at += n + (dice.uniform(.25, .4) if dice.random() < .2 else .015)
    return band(out + band(noise(3), 400, 2500) * .02, 350, 2100)


def plant_blow():
    return mix(1.3, (0, shape(band(noise(.35), 300, 3000), .05, .1), .4), (.3, shape(sine(2050 + 30 * np.sin(2 * np.pi * 7 * times(.8)), .8) + band(noise(.8), 1500, 4000) * .4, .05, .3), .5))


def loop_plant_tube():
    """An empty speaking tube held to the ear."""
    x = band(noise(7), 110, 480) * (1 + .4 * np.sin(2 * np.pi * times(7) / 3.5)) + band(noise(7), 700, 1100) * .1
    return seamless(x, 1)


def plant_chess():
    return mix(.2, (0, ring(760, WOOD, .1), 1), (.015, decay(band(noise(.04), 400, 2500), .015), .5))


def plant_bubble():
    return mix(1.1, *[(dice.random() * .9, decay(sine(slide(p, p * 1.7, .08), .08), .05), .5) for p in dice.uniform(240, 600, 16)])


def plant_tick():
    return mix(.12, (0, ring(2300, WOOD, .04), 1), (0, decay(band(noise(.02), 2000), .005), .6))


# Safety valves, the coal bucket and the ice

def loop_plant_blowoff():
    """A safety valve wide open: a deep roar with a hiss on top."""
    x = band(noise(5), 70, 420) * 1.5 + band(noise(5), 400, 2600) * .7 + band(noise(5), 2600, 10000) * .3
    return seamless(x * (1 + .12 * np.sin(2 * np.pi * 9 * times(5)) * np.sin(2 * np.pi * .7 * times(5))), 1)


def plant_pop():
    return room(mix(1.4, (0, thump(130, 45, .35, .16), 1.2), (0, puff(1.2, 120, 5000, .5), 1), (.01, ring(410, IRON, .4), .3)), 1.6, .35)


def plant_reseat():
    return room(mix(.9, (0, puff(.2, 500, 5000, .07), .5), (.05, ring(690, IRON, .35), .8), (.05, thump(170, 80, .15, .06), .7), (.13, ring(720, IRON, .2), .25)), 1.2, .3)


def _lumps(seconds, count, loud=lambda t: 1):
    """Coal knocking on coal and on iron."""
    x = silence(seconds)
    for _ in range(count):
        at = dice.uniform(0, seconds - .1)
        p = dice.uniform(180, 1100)
        knock = mix(.08, (0, ring(p, IRON if dice.random() < .25 else WOOD, .06), .5), (0, decay(band(noise(.07), p, p * 5), .018), 1))
        i = int(at * RATE)
        knock = knock[:len(x) - i]
        x[i:i + len(knock)] += knock * dice.uniform(.1, .7) * loud(at / seconds)
    return x


def loop_plant_coal():
    """Coal running down an iron chute."""
    return seamless(_lumps(4, 420) * .6 + band(noise(4), 90, 900) * .5 + band(noise(4), 1200, 5000) * .12, 1)


def plant_coal_fall():
    """A whole bucket let go at once."""
    fall = lambda k: min(k / .12, 1) * (1 - k) ** 1.4
    n = 2.6
    swell = np.interp(times(n) / n, [0, .12, .4, 1], [0, 1, .5, 0])
    return room(_lumps(n, 420, fall) * .8 + band(noise(n), 50, 700) * swell * 1.1 + mix(n, (.25, thump(90, 38, .5, .3), 1)), 1.8, .3)


def loop_plant_rail():
    """A loaded trolley on an overhead rail, with a joint now and then."""
    t = times(3)
    x = seamless(band(noise(4), 120, 1300), 1) * .5 + sum(np.sin(2 * np.pi * f * t) * a for f, a in ((72, 1), (144, .5), (433, .12))) * .35
    for at in (.2, .32, 1.7, 1.82):
        knock = mix(.2, (0, ring(330, IRON, .16), 1), (0, thump(140, 80, .16, .05), 1))
        i = int(at * RATE)
        x[i:i + len(knock)] += knock * .5
    return x


def loop_plant_screw():
    """A long screw pushing coal along a trough."""
    turn = 1 + .5 * np.sin(2 * np.pi * 1.25 * times(5))
    return seamless(band(noise(5), 150, 1600) * turn * .6 + _lumps(5, 150) * .4 + sine(63, 5) * .25, 1)


def loop_plant_ice():
    """A block of ice sliding on wet tile."""
    return seamless(band(noise(4), 250, 1500) * .5 + band(noise(4), 3000, 8000) * (.25 + .1 * np.sin(2 * np.pi * 11 * times(4))), 1)


def plant_ice_knock():
    return room(mix(.6, (0, ring(980, GLASS, .12), .8), (0, ring(410, WOOD, .15), 1), (0, decay(band(noise(.06), 1500, 7000), .012), .6)), .9, .25)


def plant_ice_out():
    """A block letting go of its can."""
    scrape = band(noise(.6), 400, 2600) * np.interp(times(.6), [0, .1, .5, .6], [0, 1, .7, 0])
    return room(mix(1.3, (0, scrape, .5), (.55, thump(120, 55, .25, .1), 1), (.55, ring(520, WOOD, .2), .7), (.57, ring(1250, GLASS, .15), .4)), 1.0, .25)


if __name__ == "__main__":
    known = [n for n, f in list(globals().items()) if n.startswith(("plant_", "loop_plant_")) and callable(f)]
    for name in sys.argv[1:] or known:
        if sys.argv[1:] or not (OUT / f"{name}.ogg").exists():
            save(name, globals()[name](), quality=1)
    table = OUT.parents[1] / "docs/assets.csv"
    listed = {row[0] for row in csv.reader(table.open())}
    with table.open("a", newline="") as file:
        write = csv.writer(file, lineterminator="\n")
        made = [(f"art/sounds/{n}.ogg", "Made by tools/audio/basement_plant.py") for n in known]
        made += [(f"art/textures/plant_{n}/", "Drawn by tools/assets/basement_plant.py") for n in ("wall", "checker", "quarry", "rivet", "coal")]
        for path, how in made:
            if path not in listed:
                write.writerow([path, how, "Made for Skyrise", "Skyrise", "Own work"])
