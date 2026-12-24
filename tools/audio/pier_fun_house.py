#!/usr/bin/env python3
"""Makes the sounds of the Topsy-Turvy House and its hall of mirrors. Name some to make only those again."""
import sys

from synth import *
from scipy.signal import lfilter as _filter

# The laughing sailor: when each "ha" begins, how long it lasts and how high it is.
# PierFunHouseSailor.LAUGH has the same times, for his jaw.
LAUGH = [(0.15, 0.2, 210), (0.42, 0.17, 236), (0.65, 0.17, 228), (0.87, 0.17, 214), (1.09, 0.17, 200), (1.31, 0.26, 184),
         (1.95, 0.3, 262), (2.32, 0.16, 250), (2.53, 0.16, 238), (2.74, 0.16, 226), (2.95, 0.16, 214), (3.16, 0.16, 203), (3.37, 0.3, 186),
         (4.1, 0.5, 170), (4.75, 0.55, 158), (5.5, 0.14, 240), (5.68, 0.14, 232), (5.86, 0.14, 224), (6.04, 0.14, 214), (6.22, 0.5, 190)]


def _formant(x, pitch, width):
    r = np.exp(-np.pi * width / RATE)
    a = [1, -2 * r * np.cos(2 * np.pi * pitch / RATE), r * r]
    return _filter([sum(a)], a, x)


def _voice(seconds, pitch, vowel, rough=0.06):
    """A throat: a buzz of air pushed through the shape of a mouth."""
    n = int(seconds * RATE)
    fall = pitch * np.linspace(1.1, 0.9, n) * (1 + rough * band(noise(seconds), high=30))
    phase = np.cumsum(fall) / RATE % 1
    buzz = np.where(phase < 0.6, np.sin(np.pi * phase / 0.6) ** 2, 0)
    for _ in range(2): # Each pass brightens it, as an open mouth does.
        buzz = np.diff(buzz, prepend=0) * 9 + 0.12 * buzz
    buzz = buzz / np.max(np.abs(buzz)) + 0.03 * noise(seconds)
    return sum(_formant(buzz, f, w) * loud for f, w, loud in vowel)


AH = [(760, 90, 1.0), (1180, 110, 0.7), (2550, 170, 0.35), (3400, 250, 0.18)]
OH = [(480, 80, 1.0), (860, 90, 0.6), (2450, 170, 0.18), (3300, 250, 0.1)]


def pier_fun_house_laugh():
    """A big mechanical laugh off a worn record inside the case."""
    parts = []
    for i, (start, long, pitch) in enumerate(LAUGH):
        vowel = OH if i in (13, 14) else AH
        breath = shape(sum(_formant(noise(0.09), f, w * 3) * l for f, w, l in vowel), 0.02, 0.03)
        ha = shape(_voice(long, pitch, vowel), 0.018, min(0.09, long * 0.5))
        parts += [(start - 0.06, breath / np.max(np.abs(breath)), 0.22), (start, ha / np.max(np.abs(ha)), 0.95 - 0.02 * i)]
    x = mix(7.0, *parts)
    t = times(7.0)
    drift = np.interp(t + 0.004 * np.sin(2 * np.pi * 0.78 * t * 2), t, x) # The record is off center.
    crackle = band((dice.random(len(x)) > 0.9994) * noise(7.0), 800, 6000) * 1.6 + band(noise(7.0), 1500, 6000) * 0.012
    return room(np.tanh(band(drift, 260, 4600) * 1.7) + crackle, 0.4, 0.15)


def pier_fun_house_hiss():
    """A jet of air from the floor."""
    puff = shape(band(noise(0.75), 900, 9000), 0.012, 0.6) * slide(1, 0.15, 0.75, 0.5)
    return room(mix(0.85, (0, ring(180, METAL, 0.2), 0.4), (0.02, puff, 1), (0.02, decay(band(noise(0.3), 120, 700), 0.2), 0.6)), 0.4, 0.15)


def pier_fun_house_boing():
    """The hat's spring."""
    pitch = 150 + 70 * np.exp(-times(0.9) * 3) + 46 * np.sin(2 * np.pi * 13 * times(0.9)) * np.exp(-times(0.9) * 4)
    return mix(0.95, (0, decay(np.tanh(sine(pitch, 0.9) * 2) + 0.4 * sine(pitch * 2.76, 0.9), 0.8), 1), (0, ring(700, METAL, 0.2), 0.2))


def pier_fun_house_knock():
    """A wooden ball dropping into a basket."""
    return mix(0.7, (0, ring(410, WOOD, 0.2), 1), (0.13, ring(450, WOOD, 0.2), 0.45), (0.22, ring(430, WOOD, 0.2), 0.25), (0.02, decay(band(noise(0.2), 600, 3500), 0.12), 0.2))


def loop_pier_fun_house_roll():
    """A wooden ball on a wooden track."""
    t = times(4)
    turn = 0.6 + 0.4 * np.sin(2 * np.pi * 5 * t)
    return seamless(band(noise(4), 140, 900) * turn + 0.25 * band(noise(4), 900, 2600) * np.maximum(np.sin(2 * np.pi * 10 * t), 0) ** 6)


def loop_pier_fun_house_barrel():
    """The barrel: heavy staves over iron rollers, and one that is loose."""
    t = times(9)
    rumble = band(noise(9), 45, 190) * (0.8 + 0.2 * np.sin(2 * np.pi * 0.5 * t))
    staves = np.zeros(len(t))
    for i in range(36):
        knock = decay(band(noise(0.12), 160, 900), 0.07)
        k = int((i * 0.25 + dice.uniform(0, 0.02)) * RATE)
        staves[k:k + len(knock)] += knock * (1.0 if i % 8 == 3 else 0.35)
    groan = band(np.tanh(np.sin(2 * np.pi * np.cumsum(118 + 14 * np.sin(2 * np.pi * 0.5 * t)) / RATE) * 4) * noise(9), 200, 1400) * np.maximum(np.sin(2 * np.pi * 0.5 * t - 1), 0) ** 4
    return seamless(rumble + staves * 0.6 + groan * 0.5)


def loop_pier_fun_house_bridge():
    """Ropes and planks working, with somebody's idea of the sea behind them."""
    t = times(9)
    sea = band(noise(9), 250, 2600) * (0.25 + 0.75 * np.maximum(np.sin(2 * np.pi * t / 4), 0) ** 2) * 0.35
    rope = np.zeros(len(t))
    for start, pitch, long in ((0.4, 300, 0.7), (1.9, 240, 0.9), (3.3, 330, 0.5), (4.4, 270, 0.8), (5.9, 230, 0.9), (7.2, 310, 0.6)):
        n = int(long * RATE)
        teeth = np.maximum(np.sin(2 * np.pi * np.cumsum(slide(26, 44, long)) / RATE), 0) ** 10
        k = int(start * RATE)
        rope[k:k + n] += shape(band(teeth * noise(long), pitch, pitch * 3.2), 0.1, 0.2)
    return seamless(sea + rope * 1.5)


def pier_fun_house_tick():
    """The backward clock: the soft half of each tick comes first."""
    return (mix(0.12, (0, ring(1900, WOOD, 0.08), 1), (0.0, decay(band(noise(0.03), 2000, 8000), 0.012), 0.5)))[::-1]


def pier_fun_house_chime():
    """The same clock strikes, and each stroke swells before it lands."""
    x = mix(4.6, *[(i * 0.95, ring(392 if i % 2 else 494, BELL, 1.6), 0.8) for i in range(4)])
    return shape(x[::-1], 0.05, 0.03)


def _waltz():
    """A small tune of our own, for music box and a wheezing organ. 24 bars of three."""
    chords = [(48, 64, 67), (48, 64, 67), (43, 62, 65), (43, 62, 65), (43, 62, 65), (43, 59, 65), (48, 60, 64), (48, 60, 64),
              (45, 60, 64), (45, 60, 64), (50, 62, 65), (50, 62, 65), (43, 62, 65), (43, 59, 65), (48, 60, 64), (48, 60, 64)]
    tune = [[(0, 76, 2), (2, 79, 1)], [(0, 76, 2), (2, 72, 1)], [(0, 74, 1), (1, 77, 1), (2, 81, 1)], [(0, 79, 3)],
            [(0, 77, 2), (2, 74, 1)], [(0, 71, 1), (1, 74, 1), (2, 77, 1)], [(0, 76, 1), (1, 75, 1), (2, 76, 1)], [(0, 72, 3)],
            [(0, 81, 2), (2, 76, 1)], [(0, 72, 1), (1, 76, 1), (2, 81, 1)], [(0, 77, 2), (2, 74, 1)], [(0, 69, 3)],
            [(0, 71, 1), (1, 74, 1), (2, 79, 1)], [(0, 77, 1), (1, 74, 1), (2, 71, 1)], [(0, 72, 2), (2, 76, 1)], [(0, 72, 3)]]
    box, wheeze = [], []
    for bar, ((low, a, b), notes) in enumerate(zip(chords, tune)):
        wheeze += [(bar * 3, low, 0.9, 0.5), (bar * 3 + 1, a, 0.5, 0.22), (bar * 3 + 1, b, 0.5, 0.22), (bar * 3 + 2, a, 0.5, 0.2), (bar * 3 + 2, b, 0.5, 0.2)]
        box += [(bar * 3 + at, note, long, 0.5) for at, note, long in notes]
    x = play(vibes, box, 138, 48) + play(organ, wheeze, 138, 48) * 0.7
    t = np.arange(len(x)) / RATE
    turns = round(len(x) / RATE * 1.3)
    x = np.interp(t + 0.0032 * np.sin(2 * np.pi * turns * t / t[-1]), t, x) # A warped record
    crackle = band((dice.random(len(x)) > 0.9996) * noise(len(x) / RATE)[: len(x)], 700, 6000) * 1.4
    return band(x, 300, 4200) + crackle


def loop_pier_fun_house_waltz():
    return _waltz()


def loop_pier_fun_house_waltz_backward():
    return _waltz()[::-1]


for name, made in list(globals().items()):
    if name.startswith(("pier_", "loop_")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
