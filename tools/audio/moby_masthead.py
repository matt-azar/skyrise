#!/usr/bin/env python3
"""Makes the sounds of the Pequod's mastheads, gallery and sail loft: art/sounds/moby_masthead_*.ogg

  python3 tools/audio/moby_masthead.py [NAME...]
"""
import sys

from synth import *


def creaking(seconds, pitch, grains, loud=1.0):
    """Rope or wood under strain: a run of tiny slips that gather and thin out."""
    out = silence(seconds)
    at = 0.02
    while at < seconds - 0.05:
        t = at / seconds
        here = pitch * (1 + 0.25 * np.sin(t * 5) + dice.uniform(-0.04, 0.04))
        x = decay(sine(here, 0.03, dice.uniform(0, 6)) + 0.5 * sine(here * 2.3, 0.03), 0.02, 0.0008)
        i = int(at * RATE)
        out[i:i + len(x)] += x * np.sin(np.pi * t) ** 0.6 * dice.uniform(0.4, 1) * loud
        at += dice.uniform(0.6, 1.4) * seconds / grains
    return band(out, 120, 5000)


def rub(seconds, low, high, rough=0.4):
    """Hemp sliding through hands or a hole."""
    x = band(noise(seconds), low, high)
    slow = np.interp(times(seconds), np.linspace(0, seconds, 40), dice.uniform(1 - rough, 1, 40))
    return shape(x * slow, 0.03, 0.08)


def thump(pitch, seconds=0.18):
    return decay(sine(slide(pitch * 1.5, pitch, seconds, 0.4), seconds), seconds * 0.8) + 0.3 * decay(band(noise(seconds), 200, 1400), 0.04)


def gusts(seconds, low, high, slow=9):
    x = band(noise(seconds), low, high)
    return x * np.interp(times(seconds), np.linspace(0, seconds, slow), dice.uniform(0.25, 1, slow))


def step(): return room(mix(0.5, (0, thump(150, 0.12), 0.7), (0.03, creaking(0.4, 520, 26), 0.5)), 0.3, 0.1)
def hand(): return mix(0.3, (0, rub(0.12, 900, 5000), 0.5), (0.07, thump(210, 0.08), 0.8), (0.09, band(decay(noise(0.1), 0.05), 600, 3500), 0.6))
def creak(): return room(creaking(1.3, 310, 70), 0.5, 0.15)


def blow():
    # A whale's breath, a mile off over a city: a soft burst, a long hiss, then the drops.
    t = times(2.6)
    burst = band(noise(2.6), 180, 1500) * np.minimum(t / 0.07, 1) * np.exp(-t * 1.9)
    drops = band(noise(2.6), 1500, 4200) * np.clip((t - 0.5) * 1.4, 0, 1) * np.exp(-t * 1.8) * 0.5
    return room(burst + drops, 1.8, 0.7, 1800)


def flukes(): return room(mix(1.4, (0.1, band(decay(noise(1.0), 0.5), 60, 900), 1.0), (0.1, thump(52, 0.5), 1.0), (0.4, band(decay(noise(0.9), 0.7), 700, 2600), 0.35)), 2.2, 0.7, 1500)


def wind():
    x = gusts(13, 120, 620, 14) + 0.35 * gusts(13, 700, 1500, 17)
    whistle = sine(720 + 60 * np.sin(times(13) * 0.9) + 40 * np.sin(times(13) * 2.3), 13) * np.interp(times(13), np.linspace(0, 13, 12), dice.uniform(0, 1, 12)) ** 3
    return seamless(x + 0.05 * whistle + 0.3 * mix(13, (2.1, creaking(1.2, 260, 60), 1), (6.4, creaking(1.6, 210, 70), 0.8), (10.2, creaking(0.9, 330, 50), 0.6)), 2)


def reverie():
    # The blending cadence of waves with thoughts.
    n = 15
    t = times(n)
    swell = (0.5 - 0.5 * np.cos(2 * np.pi * t / 5)) ** 1.6
    x = band(noise(n), 90, 900) * swell + band(noise(n), 1500, 5000) * np.roll(swell, int(0.7 * RATE)) * 0.25
    hum = sum(sine(p, n) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 5 * k + k)) for k, p in enumerate((110, 164.8, 220, 277.2, 329.6), 1))
    return seamless(x * 0.8 + hum * 0.05, 0.01)


def gasp():
    t = times(0.7)
    return room(band(noise(0.7), 700, 3800) * np.minimum(t / 0.3, 1) ** 2 * (t < 0.42) + 0.8 * mix(0.7, (0.44, thump(70, 0.2), 1)), 0.4, 0.1)


def spyglass():
    return mix(0.6, *[(0.02 + i * 0.16, decay(ring(1900 + 260 * i, METAL, 0.2), 0.05) * 0.3 + shape(band(noise(0.2), 1800, 6500), 0.01, 0.1) * 0.6, 1) for i in range(3)])


def haul():
    squeal = sine(slide(840, 1130, 0.5) + 30 * np.sin(times(0.5) * 70), 0.5) * np.sin(np.linspace(0, np.pi, int(0.5 * RATE))) * 0.16
    return room(mix(0.9, (0, rub(0.45, 500, 3200), 0.8), (0.04, squeal, 1), (0.42, thump(95, 0.2), 1.2), (0.1, creaking(0.6, 240, 40), 0.8)), 0.6, 0.2)


def slip(): return mix(0.6, (0, rub(0.4, 700, 4200, 0.7), 1), (0.38, thump(130, 0.12), 0.7))


def canvas(crack):
    t = times(1.8)
    flap = band(noise(1.8), 90, 1700) * np.exp(-t * 1.6) * (0.45 + 0.55 * np.abs(np.sin(2 * np.pi * (7 * t - 1.4 * t * t))) ** 2)
    return room(mix(1.9, (0, flap, 0.8), (0.12, band(decay(noise(0.3), 0.09), 200, 5000), crack), (0.12, thump(64, 0.35), crack)), 1.4, 0.35, 2500)


def sail_set(): return canvas(1.4)
def sail_furl(): return canvas(0.15) + 0.0
def cloth(): return shape(gusts(0.6, 300, 3800, 8), 0.05, 0.25)


NOTES = {"g": 67, "a": 69, "b": 71, "c": 72, "d": 74, "e": 76, "d_": 62, "e_": 64, "f": 65}


def bow(note, beats, beat):
    seconds = beats * beat
    pitch = 440 * 2 ** ((note - 69) / 12)
    t = times(seconds)
    wave = 2 * np.pi * np.cumsum(pitch * (1 + 0.005 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(t * 3, 1))) / RATE
    x = sum(np.sin(wave * k) / k ** 1.15 * (1.3 if k in (3, 4, 7) else 1) for k in range(1, 14))
    return shape(band(x + 0.12 * band(noise(seconds), 2000, 6000), 250, 5200), 0.05, 0.06)


def shanty():
    """Haul on the Bowline, a tune older than the ship, at 0.42 seconds a beat. The pull is on beat 7
    of each eight. game/props/moby/masthead_halyards.gd counts the same beats."""
    beat = 0.42
    lines = ["d_:1 g:1 g:1 a:1 b:1 a:1 g:1.5 .:0.5", "b:1 d:1 d:1 e:1 d:1 b:1 a:1.5 .:0.5",
             "d_:1 g:1 g:1 a:1 b:1 c:1 d:1.5 .:0.5", "e:1 d:1 b:1 g:1 a:1 f:1 g:1.5 .:0.5"]
    placed, at = [], 0.0
    for line in lines:
        start = at
        for word in line.split():
            name, beats = word.split(":")
            if name != ".":
                placed.append((at * beat, bow(NOTES[name], float(beats) * 0.96, beat), 0.34))
                placed.append((at * beat, bow(NOTES[name] - 12, float(beats) * 0.96, beat), 0.14))
            at += float(beats)
        for k in range(8):
            placed.append(((start + k) * beat, thump(88 if k % 2 == 0 else 120, 0.14), 0.7 if k != 6 else 2.6))
    x = mix(32 * beat, *placed)
    return echo_loop(x, 0.7, 0.18)


def chain():
    return room(mix(0.9, *[(dice.uniform(0, 0.6), ring(dice.uniform(1300, 2600), METAL, 0.35, 0.03), dice.uniform(0.3, 1)) for _ in range(12)]), 0.5, 0.15)


def corpusants():
    n = 8
    hiss = band(noise(n), 3000, 9000) * np.interp(times(n), np.linspace(0, n, 60), dice.uniform(0.4, 1, 60))
    sparks = silence(n)
    for at in dice.uniform(0, n - 0.1, 260):
        i = int(at * RATE)
        x = decay(band(noise(0.02), 2000), 0.006, 0.0003)
        sparks[i:i + len(x)] += x * dice.uniform(0.2, 1) ** 2
    hum = sine(118, n) + 0.6 * sine(237, n) + 0.4 * sine(354.5, n)
    choir = sum(sine(p * (1 + 0.002 * np.sin(times(n) * 2 * np.pi * k / 8)), n) for k, p in enumerate((587.3, 880, 1174.7), 1))
    return seamless(0.35 * hiss + 0.8 * sparks + 0.06 * hum + 0.05 * choir, 1)


def thunder():
    t = times(5)
    x = band(noise(5), 25, 260) * np.interp(t, [0, 0.15, 0.6, 1.1, 1.6, 2.6, 5], [0, 1, 0.4, 0.8, 0.35, 0.3, 0])
    return room(x, 2.2, 0.5, 700)


def hawk():
    n = 1.25
    t = times(n)
    pitch = np.interp(t, [0, 0.08, 0.35, n], [2300, 3150, 2900, 1750])
    x = (sine(pitch, n) + 0.5 * sine(pitch * 2, n) + 0.3 * np.sign(sine(pitch, n))) * (1 + 0.5 * band(noise(n), None, 90) * 3)
    return room(shape(x + 0.25 * band(noise(n), 2500, 6000), 0.03, 0.4), 1.2, 0.35, 5000)


def wings():
    return mix(1.5, *[(i * 0.17, shape(band(noise(0.15), 90, 900 + 90 * i), 0.05, 0.08), 1 - abs(i - 3) * 0.17) for i in range(8)])


def needle(): return mix(0.35, (0, thump(240, 0.06), 0.6), (0.03, rub(0.22, 1500, 6000, 0.6), 0.8), (0.24, decay(band(noise(0.05), 1200, 5000), 0.012), 1.3))
def thread(): return shape(rub(0.55, 900, 5200, 0.3) * np.linspace(0.3, 1, int(0.55 * RATE)), 0.05, 0.05)
def rope(): return rub(0.5, 500, 3000, 0.5)
def tight(): return mix(0.7, (0, creaking(0.55, 430, 60), 1), (0.4, thump(170, 0.12), 0.8))
def toggle(): return mix(0.25, (0, ring(900, WOOD, 0.2), 0.7), (0.03, rub(0.15, 600, 4000), 0.5))
def hoist(): return mix(1.7, *[(i * 0.36, rub(0.32, 600, 3600), 0.7) for i in range(4)], *[(i * 0.36 + 0.05, sine(slide(1250, 1500, 0.2), 0.2) * np.hanning(int(0.2 * RATE)), 0.12) for i in range(4)], (1.45, thump(200, 0.1), 0.5))


def flutter():
    n = 5
    t = times(n)
    beat = np.abs(np.sin(2 * np.pi * (4.2 * t + 0.4 * np.sin(2 * np.pi * t / n * 2)))) ** 3
    return seamless(band(noise(n), 150, 2200) * (0.2 + beat) * (0.7 + 0.3 * np.sin(2 * np.pi * t / 2.5)), 0.6)


def vane():
    n = 2.2
    t = times(n)
    turns = np.cumsum(np.interp(t, [0, n], [9, 0.7])) / RATE
    pitch = 1500 + 260 * np.sin(2 * np.pi * turns)
    return room(sine(pitch, n) * np.clip(np.sin(2 * np.pi * turns), 0, 1) ** 2 * np.linspace(1, 0.2, len(t)) + 0.2 * band(noise(n), 900, 3000) * np.linspace(1, 0, len(t)), 0.5, 0.15)


def bale(): return room(mix(0.7, (0, thump(58, 0.4), 1.4), (0, cloth()[: int(0.5 * RATE)], 0.8)), 0.5, 0.2)


def bottle():
    pop = decay(sine(slide(420, 900, 0.07), 0.07), 0.04)
    gulps = [(0.75 + i * 0.34, decay(sine(slide(330 - i * 25, 190, 0.13), 0.13), 0.09, 0.01), 0.8) for i in range(3)]
    return mix(2.4, (0.05, pop, 1), *gulps, (1.95, thump(260, 0.07), 0.6), (1.95, ring(1500, GLASS, 0.3), 0.15))


def hatch(): return room(mix(0.9, (0, creaking(0.5, 380, 50), 0.7), (0.5, thump(120, 0.2), 1.3), (0.5, ring(420, WOOD, 0.2), 0.6)), 0.3, 0.2)
def screen(): return mix(0.8, (0, creaking(0.7, 560, 80), 0.9), (0.62, ring(500, WOOD, 0.15), 0.7))
def brolly(): return mix(0.6, (0, shape(band(noise(0.3), 300, 4500), 0.02, 0.1), 0.5), (0.24, thump(110, 0.2), 1), (0.24, cloth()[: int(0.3 * RATE)], 0.8))
def match(): return mix(1.6, (0, shape(band(noise(0.35), 1800, 8000), 0.01, 0.2), 0.8), (0.25, band(noise(1.0), 200, 2400) * np.exp(-times(1.0) * 3), 0.6), (0.9, shape(band(noise(0.6), 400, 1800), 0.2, 0.2), 0.35))
def lid(): return room(mix(0.6, (0, creaking(0.35, 470, 40), 0.6), (0.36, ring(330, WOOD, 0.2), 1), (0.36, thump(140, 0.1), 0.7)), 0.3, 0.15)
def hammock(): return creaking(1.8, 230, 50) + 0.0


SOUNDS = dict(step=step, hand=hand, creak=creak, blow=blow, flukes=flukes, loop_wind=wind, loop_reverie=reverie, gasp=gasp, spyglass=spyglass, haul=haul, slip=slip,
              sail_set=sail_set, sail_furl=sail_furl, cloth=cloth, loop_shanty=shanty, chain=chain, loop_corpusants=corpusants, thunder=thunder, hawk=hawk, wings=wings,
              needle=needle, thread=thread, rope=rope, tight=tight, toggle=toggle, hoist=hoist, loop_flutter=flutter, vane=vane, bale=bale, bottle=bottle, hatch=hatch,
              screen=screen, brolly=brolly, match=match, lid=lid, hammock=hammock)
for name, make in SOUNDS.items():
    if len(sys.argv) > 1 and name not in sys.argv[1:]:
        continue
    loops = name.startswith("loop_")
    save(("loop_moby_masthead_" + name[5:]) if loops else "moby_masthead_" + name, make(), 0.5 if loops else 0.7, 1)
