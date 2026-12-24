#!/usr/bin/env python3
"""Makes the sounds of the captain's cabin, the mess and the mates' rooms on the Moby Dick floor.

  tools/audio/moby_cabin.py            All of them, into art/sounds/moby_cabin_*.ogg
  tools/audio/moby_cabin.py leg bell   Only these
"""
import sys

from synth import *


def knock(pitch, seconds=0.18, loud=1.0, body=0.4):
    return (ring(pitch, WOOD, seconds) + decay(band(noise(seconds), pitch * 0.8, pitch * 5), 0.03) * body) * loud


def scratch(seconds, low=2200, high=7500, rough=60):
    n = len(times(seconds))
    wobble = 0.55 + 0.45 * band(noise(seconds + 0.2), None, rough)[:n] / 0.12
    return band(noise(seconds), low, high) * np.clip(wobble, 0, 1.6)


def creaking(seconds, start, end, clicks=70):
    """Wood or rope under load: a train of small slips that speeds up and slows."""
    t = times(seconds)
    rate = clicks * (0.5 + np.sin(np.pi * t / seconds) + 0.25 * np.sin(2 * np.pi * 1.7 * t))
    phase = np.cumsum(rate) / RATE
    hits = (np.diff(np.floor(phase), prepend=0) > 0).astype(float) * dice.uniform(0.3, 1.0, len(t))
    body = band(hits, start * 0.8, start * 1.5) * 2 + band(hits, end * 0.8, end * 1.5) + band(hits, 1500, 4000) * 0.3
    return shape(body, 0.05, 0.12)


def jingle(pitches, seconds, count, spread, loud=0.5, partials=GLASS):
    return mix(seconds + 0.6, *[(max(0, dice.uniform(0, spread)), ring(dice.choice(pitches) * dice.uniform(0.98, 1.02), partials, 0.5), dice.uniform(0.2, 1) * loud) for _ in range(count)])


def prick(): return mix(0.25, (0, decay(band(noise(0.05), 2500, 8000), 0.018), 0.5), (0.012, knock(420, 0.12), 0.8))
def pencil(): return mix(1.0, (0, shape(scratch(0.8, 1800, 6500, 26), 0.05, 0.15), 1.0))
def quill(): return mix(0.9, *[(0.13 * i + dice.uniform(0, 0.03), shape(scratch(dice.uniform(0.06, 0.12), 3000, 9000, 120), 0.01, 0.03), dice.uniform(0.5, 1)) for i in range(6)])
def ruler(): return mix(0.5, (0, shape(band(noise(0.32), 300, 1500), 0.04, 0.1), 0.35), (0.02, creaking(0.3, 900, 1700, 60), 0.3), (0.33, knock(700, 0.1), 0.35))
def dividers(): return mix(0.3, (0, ring(3400, METAL, 0.12), 0.22), (0.02, knock(520, 0.1), 0.7), (0.0, decay(band(noise(0.03), 3000, 9000), 0.012), 0.4))
def paper(): return mix(1.1, *[(0.1 * i + dice.uniform(0, 0.05), shape(band(noise(dice.uniform(0.12, 0.28)), 900, 7000), 0.03, 0.1), dice.uniform(0.2, 0.8)) for i in range(8)])
def glass_tap(): return mix(0.4, (0, ring(2100, GLASS, 0.25), 0.35), (0, knock(900, 0.08), 0.5), (0.13, ring(2100, GLASS, 0.2), 0.25), (0.13, knock(900, 0.08), 0.4))


def leg(): # One ivory step on the deck, heard from below
    return room(band(mix(0.5, (0, knock(230, 0.25, body=0.9), 1.0), (0, ring(95, [(1, 1, 0.12), (2.1, 0.5, 0.07)], 0.3), 0.8), (0.004, knock(1200, 0.05), 0.2)), None, 1500), 0.5, 0.35, 1100)


def boot(): # And one that isn't ivory
    return room(band(mix(0.45, (0, decay(band(noise(0.2), 60, 420), 0.09), 0.8), (0.05, decay(band(noise(0.2), 200, 900), 0.06), 0.3)), None, 800), 0.5, 0.3, 900)


def window_up(): return mix(1.3, (0, knock(260, 0.2), 0.8), (0.12, shape(band(noise(0.8), 250, 1300) * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * times(0.8))), 0.05, 0.1), 0.35), (0.15, creaking(0.75, 480, 1100, 90), 0.5), (0.95, knock(330, 0.2), 0.7), (0.95, jingle([2900, 3300], 0.3, 6, 0.06), 0.2))
def window_down(): return mix(1.1, (0, shape(band(noise(0.55), 250, 1300), 0.05, 0.05), 0.35), (0.02, creaking(0.5, 520, 1000, 80), 0.35), (0.55, knock(170, 0.3, body=1.0), 1.0), (0.55, jingle([2700, 3200, 3600], 0.4, 9, 0.08), 0.25))
def bell(): return room(mix(2.4, *[(0.24 * i + dice.uniform(0, 0.02), ring(1320, BELL, 1.3), 0.6 + 0.4 * (i % 2)) for i in range(5)]), 0.7, 0.2)


def crockery(): # What hangs in the pantry, when the steward has a fit of the palsy
    return room(mix(2.6, *[(abs(dice.normal(0.5, 0.45)), ring(dice.choice([1500, 1850, 2250, 2700, 3300]) * dice.uniform(0.97, 1.03), GLASS, 0.35), dice.uniform(0.15, 0.7)) for _ in range(46)],
                    *[(abs(dice.normal(0.5, 0.4)), knock(dice.uniform(600, 1100), 0.08), dice.uniform(0.1, 0.4)) for _ in range(22)]), 0.4, 0.2)


def plate(): return mix(0.5, (0, ring(1750, GLASS, 0.3), 0.4), (0, knock(520, 0.1), 0.6), (0.06, ring(1900, GLASS, 0.25), 0.2))
def pewter(): return mix(0.5, (0, ring(1150, METAL, 0.3), 0.35), (0, knock(420, 0.12), 0.7), (0.05, ring(1240, METAL, 0.2), 0.15))
def susan(): return mix(2.2, (0, shape(band(noise(2.0), 90, 520) * (0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(slide(9, 2, 2.0)) / RATE)), 0.1, 0.5), 0.6), (0.1, creaking(1.7, 700, 1500, 26), 0.35), (0.1, jingle([2100, 2500, 3100], 1.4, 14, 1.3), 0.3), (1.95, knock(300, 0.12), 0.35))
def lid(): return mix(0.6, (0, creaking(0.32, 600, 1300, 60), 0.6), (0.36, knock(210, 0.2, body=0.8), 0.9))
def cork(): return mix(0.3, (0, creaking(0.2, 1800, 2600, 160)[: int(0.1 * RATE)], 0.5), (0.1, decay(sine(slide(320, 760, 0.07), 0.07), 0.06), 0.9), (0.1, decay(band(noise(0.05), 500, 2500), 0.02), 0.4))


def drops():
    x = silence(1.5)
    for i in range(7):
        f = dice.uniform(900, 1500)
        x += mix(1.5, (0.1 + 0.17 * i, decay(sine(slide(f, f * 1.7, 0.06), 0.06), 0.05), dice.uniform(0.5, 1)))
    return room(x, 0.2, 0.15)


def sip(): return mix(0.9, (0, shape(band(noise(0.3), 700, 3200) * slide(0.2, 1, 0.3), 0.05, 0.05), 0.45), (0.42, decay(sine(slide(240, 120, 0.14), 0.14), 0.12), 0.8), (0.62, decay(sine(slide(210, 110, 0.12), 0.12), 0.1), 0.5))
def puff(): return mix(1.4, (0, shape(band(noise(0.5), 900, 3500) * slide(0.3, 1, 0.5), 0.1, 0.05), 0.25), (0.12, creaking(0.35, 1700, 3000, 45), 0.18), (0.62, shape(band(noise(0.7), 300, 1500) * slide(1, 0.1, 0.7), 0.04, 0.3), 0.4))
def match(): return mix(1.0, (0, shape(band(noise(0.12), 2000, 8000), 0.005, 0.03), 0.7), (0.1, decay(band(noise(0.7), 700, 6000), 0.4, 0.03), 1.0))


def pump():
    x = mix(2.0, (0, creaking(0.5, 520, 1300, 50), 0.8), (0.55, knock(180, 0.2, body=0.9), 0.6), (0.75, creaking(0.45, 600, 1500, 60), 0.7))
    gush = shape(band(noise(1.1), 500, 4200) * (0.5 + 0.5 * np.clip(band(noise(1.1), None, 14) / 0.02, -1, 1)), 0.08, 0.4)
    return x + mix(2.0, (0.6, gush, 0.45))


def musket(): return mix(0.8, (0, ring(780, METAL, 0.2), 0.18), (0.02, knock(240, 0.2, body=0.8), 0.9), (0.16, ring(1900, METAL, 0.12), 0.2), (0.17, knock(330, 0.15), 0.7), (0.4, knock(150, 0.25), 0.5))
def chair_above(): return room(band(mix(1.2, (0, shape(band(noise(0.7), 110, 620) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 38 * times(0.7)))), 0.05, 0.1), 0.9), (0.75, knock(150, 0.2), 0.8)), None, 1500), 0.4, 0.2, 1500)
def chair(): return mix(0.6, (0, shape(band(noise(0.35), 160, 900) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 44 * times(0.35)))), 0.03, 0.06), 0.7), (0.38, knock(230, 0.15), 0.6))
def kick(): return room(mix(0.7, (0, ring(82, [(1, 1, 0.16), (2.2, 0.4, 0.08)], 0.4), 1.0), (0, knock(520, 0.12, body=1.0), 0.6)), 0.6, 0.35, 1600)
def cot(): return mix(2.2, (0, creaking(0.9, 380, 900, 30), 0.7), (1.0, creaking(1.0, 340, 820, 26), 0.6))
def smash(): return mix(1.1, (0, knock(190, 0.2, body=1), 0.7), (0.0, jingle([2600, 3400, 4300, 5200], 0.6, 24, 0.22, 0.6), 0.8), (0.03, ring(1450, METAL, 0.4), 0.5), (0.3, jingle([3000, 4100], 0.4, 8, 0.4, 0.3), 0.5))
def brass(): return mix(0.4, (0, ring(2600, METAL, 0.2), 0.3), (0.0, decay(band(noise(0.03), 1500, 6000), 0.012), 0.6), (0.07, ring(3100, METAL, 0.12), 0.15))
def ratchet(): return mix(0.4, *[(0.045 * i, ring(3600, METAL, 0.05) + decay(band(noise(0.05), 2000, 7000), 0.01), 0.3) for i in range(6)])
def hiss(): return mix(1.2, (0, decay(sine(slide(520, 210, 0.09), 0.09), 0.07), 0.7), (0.03, decay(band(noise(1.0), 2200, 9000), 0.7, 0.02), 0.6), (0.1, decay(band(noise(0.4), 500, 1800), 0.2), 0.3))
def splash(): return mix(1.0, (0, decay(band(noise(0.5), 500, 4000), 0.25, 0.01), 0.6), *[(0.05 + 0.09 * i, decay(sine(slide(500 + 90 * i, 900 + 160 * i, 0.07), 0.07), 0.06), 0.4) for i in range(6)])
def latch(): return mix(0.3, (0, ring(1500, METAL, 0.1), 0.25), (0.01, knock(560, 0.1), 0.7), (0.1, knock(420, 0.1), 0.5))
def weevils(): return mix(1.3, *[(dice.uniform(0, 1.1), decay(band(noise(0.02), 2500, 9000), 0.008), dice.uniform(0.1, 0.5)) for _ in range(46)])
def biscuit(): return mix(0.5, *[(0.07 * i, knock(dice.uniform(650, 900), 0.07, body=1.2), 0.8) for i in range(4)])
def chew(): return mix(1.3, *[(0.3 * i + 0.05 * k, decay(band(noise(0.08), 400, 2600), 0.035), dice.uniform(0.3, 1)) for i in range(4) for k in range(3)])
def chest(): return mix(1.1, (0, ring(900, METAL, 0.15), 0.2), (0.05, creaking(0.6, 420, 950, 40), 0.7), (0.72, knock(160, 0.25, body=0.8), 0.7))
def cloth(): return mix(0.6, (0, shape(band(noise(0.45), 500, 3500), 0.08, 0.2), 0.8), (0.12, shape(band(noise(0.25), 900, 5000), 0.05, 0.1), 0.4))
def dream(): return room(shape(sum(sine(f * (1 + 0.004 * np.sin(2 * np.pi * 0.3 * times(5))), 5) * w for f, w in ((73, 1), (110, 0.5), (146.8, 0.4), (174.6, 0.25))), 1.6, 2.0), 1.2, 0.4)




def loop_window():
    t = times(9.0)
    gust = 0.55 + 0.45 * np.interp(t, np.linspace(0, 9, 10), dice.uniform(0, 1, 10))
    x = band(noise(9.0), 160, 700) * gust + band(noise(9.0), 1400, 2600) * gust ** 3 * 0.18
    return seamless(x, 1.5)


ONE_SHOT = [prick, pencil, quill, ruler, dividers, paper, glass_tap, leg, boot, window_up, window_down, bell, crockery, plate, pewter, susan, lid, cork, drops, sip, puff, match, pump, musket,
            chair_above, chair, kick, cot, smash, brass, ratchet, hiss, splash, latch, weevils, biscuit, chew, chest, cloth, dream]
if __name__ == "__main__":
    wanted = sys.argv[1:]
    for make in ONE_SHOT:
        if not wanted or make.__name__ in wanted:
            save("moby_cabin_" + make.__name__, make(), 0.7, 1)
    if not wanted or "loop_window" in wanted:
        save("loop_moby_cabin_window", loop_window(), 0.5, 1)
