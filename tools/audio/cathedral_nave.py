#!/usr/bin/env python3
"""Makes the sounds of the cathedral's nave: candles, the font, the winch, doors and echoes.

  python3 tools/audio/cathedral_nave.py            All of them
  python3 tools/audio/cathedral_nave.py coin bar   Only these
"""
import sys

from synth import *

IRON = [(1, 1, 0.5), (1.51, 0.8, 0.4), (2.31, 0.6, 0.3), (3.17, 0.5, 0.2), (4.6, 0.3, 0.1)]


def thud(pitch, seconds=0.35):
    return decay(sine(slide(pitch * 1.5, pitch, seconds, 0.4), seconds), seconds * 0.7) + decay(band(noise(seconds), 60, 700), seconds * 0.25) * 0.8


def creak(seconds, low, high, rate=38):
    """Wood or iron that sticks and slips."""
    t = times(seconds)
    pace = rate * (0.55 + 0.45 * np.sin(np.pi * t / seconds)) * (1 + 0.15 * np.sin(2 * np.pi * 1.3 * t))
    ticks = np.diff(np.floor(np.cumsum(pace) / RATE), prepend=0)
    body = sum(ring(p, [(1, 1, 0.03), (2.4, 0.4, 0.02)], 0.06) for p in (low, high * 0.7, high))
    return shape(fftconvolve(ticks * (0.6 + 0.4 * dice.random(len(ticks))), body)[: len(t)], 0.05, 0.2)


def church(x, tail=2.2, wet=0.35):
    """A little of the nave's own echo, for things that are heard from far away."""
    room = band(noise(tail), 150, 2600) * np.exp(-times(tail) / tail * 5)
    room[: int(0.03 * RATE)] = 0
    out = np.concatenate([x, silence(tail)])
    out = out[: len(x) + len(room) - 1]
    echo = fftconvolve(x, room)[: len(out)]
    return out + echo / max(np.abs(echo).max(), 1e-6) * np.abs(x).max() * wet


def book(): # Shut, and pushed back on its ledge
    return mix(0.6, (0.0, thud(150, 0.16), 0.9), (0.0, decay(band(noise(0.12), 800, 5000), 0.05), 0.35), (0.22, shape(band(noise(0.2), 300, 1800), 0.05, 0.12), 0.25), (0.40, thud(210, 0.1), 0.4))


def hassock():
    return mix(0.7, (0.0, decay(band(noise(0.1), 1500, 6000), 0.04), 0.2), (0.28, thud(85, 0.3), 1.0), (0.28, decay(band(noise(0.35), 100, 900), 0.18, 0.01), 0.7))


def middle(): # A low bell-like note with the fifth above, slow to come and slow to go
    out = silence(8.0)
    for pitch, loud, late in ((98, 1.0, 0), (147, 0.6, 0.5), (196, 0.45, 0.9), (294, 0.25, 1.4), (392, 0.12, 1.9)):
        t = times(8.0 - late)
        tone = (np.sin(2 * np.pi * pitch * t) + 0.5 * np.sin(2 * np.pi * pitch * 1.0035 * t + 1)) * (1 - np.exp(-t / 0.5)) * np.exp(-t / 2.4)
        out[int(late * RATE):][: len(t)] += tone * loud
    return shape(out + mix(8.0, (0.0, ring(196, BELL, 4.0), 0.25)), 0.02, 1.0)


def taper():
    return mix(0.5, (0.0, decay(band(noise(0.08), 1200, 5000), 0.03), 0.5), (0.10, shape(band(noise(0.3), 900, 3600), 0.08, 0.2), 0.25), (0.05, ring(620, WOOD, 0.1), 0.2))


def wick(): # A wick catching
    out = shape(band(noise(0.9), 500, 4200), 0.12, 0.6) * (0.5 + 0.5 * np.exp(-times(0.9) / 0.2))
    for i in range(16):
        out = out + mix(0.9, (dice.uniform(0.02, 0.5), decay(band(noise(0.01), 2500), 0.004), dice.uniform(0.2, 0.7)))
    return out


def snuff():
    return shape(band(noise(0.7), 250, 2200), 0.03, 0.55) * np.exp(-times(0.7) / 0.16)


def loop_winch(): # Two seconds: a pawl on a ratchet, a rope under load
    out = band(noise(2.0), 120, 600) * 0.05
    for i in range(12):
        click = mix(0.14, (0.0, ring(dice.uniform(880, 960), IRON, 0.12), 0.5), (0.0, thud(190, 0.08), 0.8))
        out = out + mix(2.0, (i / 6 + 0.01, click, dice.uniform(0.8, 1.0)))
    groan = creak(1.8, 210, 520, 26)
    out[: len(groan)] += groan * 0.16
    fade = int(0.05 * RATE)
    out[-fade:] *= np.linspace(1, 0, fade)
    out[:fade] *= np.linspace(0, 1, fade)
    return out


def latch():
    return mix(0.5, (0.0, ring(720, IRON, 0.3), 0.6), (0.0, thud(160, 0.15), 0.9), (0.09, ring(560, IRON, 0.3), 0.4))


def chain(): # 2.6 seconds of links over two pulleys
    out = silence(3.0)
    for i in range(64):
        at = 0.05 + 2.45 * i / 64 + dice.uniform(-0.012, 0.012)
        out += mix(3.0, (at, ring(dice.uniform(1500, 2500), IRON, 0.12), dice.uniform(0.15, 0.4) * np.sin(np.pi * (i + 4) / 72)))
    squeak = creak(2.4, 900, 1700, 60)
    out[int(0.1 * RATE):][: len(squeak)] += squeak * 0.10
    return out + mix(3.0, (2.55, thud(95, 0.3), 0.5))


def cover():
    return mix(1.0, (0.0, thud(62, 0.6), 1.0), (0.0, ring(240, WOOD, 0.3), 0.6), (0.05, decay(band(noise(0.4), 200, 1500), 0.2), 0.25))


def drop():
    plip = lambda p: decay(sine(slide(p, p * 1.9, 0.09, 1.6), 0.09), 0.07)
    return church(mix(1.2, (0.0, decay(band(noise(0.12), 900, 6000), 0.05), 0.25), (0.02, plip(620), 0.8), (0.21, plip(880), 0.4), (0.45, plip(760), 0.22), (0.83, plip(990), 0.1)), 1.6, 0.3)


def letter(): # A dry tick of a nail on parchment
    return mix(0.14, (0.0, decay(band(noise(0.05), 1500, 7000), 0.015), 0.8), (0.0, ring(480, WOOD, 0.08), 0.5))


def ink(): # A name settling: a breath of paper and one clear small tone
    return mix(1.6, (0.0, shape(band(noise(0.4), 1200, 5000), 0.1, 0.25), 0.18), (0.08, ring(784, [(1, 1, 1.2), (2.01, 0.3, 0.6), (3.0, 0.1, 0.3)], 1.4), 0.7))


def tile():
    return mix(0.35, (0.0, ring(430, WOOD, 0.12), 0.8), (0.09, ring(520, WOOD, 0.12), 0.6), (0.17, ring(390, WOOD, 0.15), 0.9), (0.17, decay(band(noise(0.05), 800, 4000), 0.02), 0.3))


def coin():
    out = mix(1.3, (0.0, ring(3100, METAL, 0.3), 0.5))
    at, gap, loud = 0.24, 0.13, 0.7
    while gap > 0.012:
        out = out + mix(1.3, (at, ring(dice.uniform(2500, 2800), METAL, 0.25), loud), (at, thud(240, 0.06), loud * 0.5))
        at, gap, loud = at + gap, gap * 0.66, loud * 0.72
    return out


def bar(): # Big doors shaken against a beam
    out = silence(1.4)
    for at, loud in ((0.0, 1.0), (0.17, 0.8), (0.36, 0.9), (0.55, 0.45)):
        out += mix(1.4, (at, thud(58, 0.4), loud), (at + 0.01, ring(230, WOOD, 0.2), loud * 0.5), (at + 0.03, ring(340, IRON, 0.4), loud * 0.25))
    return church(out, 2.4, 0.5)


def wicket():
    return mix(1.6, (0.0, latch(), 0.6), (0.18, creak(1.05, 260, 820, 44), 0.55), (1.2, thud(110, 0.25), 0.4))


def brick():
    return shape(band(noise(0.55), 250, 2400), 0.05, 0.12) * (0.5 + 0.5 * band(noise(0.55), None, 30) / 0.05).clip(0.2, 1.4) + mix(0.55, (0.42, thud(170, 0.12), 0.7))


def loop_wind(): # Six seconds at a gap 76 floors up
    n = int(6 * RATE)
    t = np.arange(n) / RATE
    breath = 0.55 + 0.3 * np.sin(2 * np.pi * t / 6) + 0.15 * np.sin(2 * np.pi * t / 2 + 1)
    raw = noise(7.0)
    low, high = band(raw, 200, 700), band(raw, 780, 1050, 3)
    out = low * 0.9 + high * 0.8
    over = int(1.0 * RATE)
    joined = out[:n].copy()
    ramp = np.linspace(0, 1, over)
    joined[:over] = out[:over] * np.sqrt(ramp) + out[n: n + over] * np.sqrt(1 - ramp)
    return joined * breath


def echo(): # A footstep come back from the far end
    step = band(mix(0.25, (0.0, thud(120, 0.15), 1.0), (0.0, decay(band(noise(0.1), 500, 2500), 0.04), 0.5)), None, 1300)
    return church(step, 2.4, 0.9)


def staff():
    return church(mix(0.5, (0.0, thud(105, 0.25), 1.0), (0.0, ring(610, WOOD, 0.2), 0.9), (0.0, ring(1900, IRON, 0.2), 0.08)), 2.6, 0.5)


def gull(): # A fingernail on hollow brass
    return ring(1040, BELL, 1.1) * 0.6 + mix(1.1, (0.0, decay(band(noise(0.04), 1500), 0.01), 0.3))


def purr(): # From somewhere else, for a moment
    t = times(2.6)
    beat = np.maximum(0, np.sin(2 * np.pi * 25 * t)) ** 3
    breath = 0.55 + 0.45 * np.sin(2 * np.pi * t / 1.3 - 1)
    return shape(band(noise(2.6), 70, 420) * beat * breath, 0.4, 0.8)


ALL = [book, hassock, middle, taper, wick, snuff, loop_winch, latch, chain, cover, drop, letter, ink, tile, coin, bar, wicket, brick, loop_wind, echo, staff, gull, purr]

if __name__ == "__main__":
    for make in ALL:
        if len(sys.argv) > 1 and make.__name__ not in sys.argv[1:]:
            continue
        name = make.__name__
        save(f"loop_cathedral_nave_{name[5:]}" if name.startswith("loop_") else f"cathedral_nave_{name}", make())
