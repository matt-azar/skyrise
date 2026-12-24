#!/usr/bin/env python3
"""Makes the sounds of Evening Acres, floor `suburb`.

  tools/audio/suburb.py            All of them
  tools/audio/suburb.py bark       Those with "bark" in the name
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from synth import *

MADE = {}


def made(function):
    MADE[function.__name__] = function
    return function


def chirp(pitch, pulses=3, loud=1.0):
    return mix(0.25, *[(i * 0.034, shape(sine(pitch, 0.022), 0.006, 0.009), loud * (0.6 + 0.4 * i / pulses)) for i in range(pulses)])


@made
def loop_suburb_evening():
    """A big room with fans, pretending to be outdoors."""
    long = 13.0
    air = band(noise(long), 60, 240) * 0.5 + band(noise(long), 300, 1400) * 0.05
    slow = 1 + 0.25 * np.sin(2 * np.pi * times(long) / 6.0)
    return seamless(air * slow + sine(60, long) * 0.05 + sine(120.05, long) * 0.045 + sine(179.9, long) * 0.012), 0.35


@made
def loop_suburb_crickets():
    """Three crickets on a tape 24 seconds long."""
    long, placed = 25.0, []
    for pitch, every, loud, late in ((4350, 0.62, 1.0, 0.1), (4720, 0.81, 0.6, 0.35), (3980, 1.13, 0.45, 0.6)):
        t = late
        while t < long - 0.4:
            if (t * 0.37 + late * 5) % 1 > 0.16:
                placed.append((t, chirp(pitch * dice.uniform(0.997, 1.003)), loud * dice.uniform(0.7, 1)))
            t += every * dice.uniform(0.98, 1.02)
    return seamless(mix(long, *placed) + band(noise(long), 2000, 8000) * 0.02), 0.3


@made
def loop_suburb_chime():
    """A music box tune for an ice cream truck, our own, through a small horn."""
    tune = [(0, 72, 1), (1, 76, .5), (1.5, 79, .5), (2, 84, 1), (3, 79, 1), (4, 81, 1), (5, 77, .5), (5.5, 81, .5), (6, 79, 2),
            (8, 76, 1), (9, 79, .5), (9.5, 76, .5), (10, 74, 1), (11, 77, 1), (12, 76, .5), (12.5, 74, .5), (13, 71, 1), (14, 72, 1.6)]
    low = [(b, [48, 55, 52, 55][i % 4], 1) for i, b in enumerate(range(0, 16))]
    notes = [(b, n, d, 0.9) for b, n, d in tune] + [(b, n + 12, d, 0.3) for b, n, d in low]
    x = play(vibes, notes, 118, 20)
    x = band(x, 420, 3400)
    return np.tanh(x * 2.2 / np.max(np.abs(x))), 0.6


@made
def loop_suburb_sprinkler():
    beat = 0.17
    hits = [(i * beat, decay(band(noise(0.12), 1200, 7000), 0.07) + 0.4 * ring(1500, WOOD, 0.12), 0.8 if i % 2 else 0.65) for i in range(int(6.9 / beat))]
    hiss = band(noise(8), 2500, 9000) * 0.12
    return seamless(mix(8, *hits)[:len(hiss)] + hiss, 1.02), 0.5


@made
def loop_suburb_mower():
    long, rate = 5.0, 46.0
    t = times(long)
    puff = np.maximum(np.sin(2 * np.pi * rate * t), 0) ** 6
    x = puff * band(noise(long), 80, 900) * 3 + sum(np.sin(2 * np.pi * rate * k * t + k) / k for k in (1, 2, 3, 4, 6)) * 0.3
    x += band(noise(long), 900, 4000) * 0.12 * (0.7 + 0.3 * np.sin(2 * np.pi * rate / 2 * t))
    return seamless(np.tanh(x * 1.4), 1.0), 0.65


@made
def loop_suburb_static():
    x = band(noise(6), 400, 5200) * (0.8 + 0.2 * np.sin(2 * np.pi * 0.5 * times(6))) + sine(60, 6) * 0.05
    return seamless(x), 0.4


@made
def loop_suburb_tv():
    return seamless(sine(120, 4) * 0.4 + sine(240, 4) * 0.2 + band(noise(4), 3000, 9000) * 0.06), 0.25


@made
def loop_suburb_tone():
    return sine(1000, 2.0) * 0.8, 0.22


@made
def loop_suburb_trolley():
    beat = 0.41
    x = mix(8.2, *[(i * beat, ring(620 + 40 * (i % 2), METAL, 0.2), 0.3) for i in range(19)]) + band(noise(8.2), 150, 700) * 0.25
    return seamless(x), 0.35


@made
def suburb_garage_door():
    long = 4.2
    chain = [(i * 0.11, ring(700 + 60 * (i % 3), METAL, 0.12), 0.22) for i in range(35)]
    motor = shape(sine(98, long) * 0.35 + sine(196.4, long) * 0.2 + band(noise(long), 200, 1100) * 0.35, 0.15, 0.3)
    return mix(long + 0.6, (0, motor, 1), *chain, (long - 0.05, decay(band(noise(0.4), 50, 500), 0.25), 1.4)), 0.6


def struck(pitch, seconds=1.8): return ring(pitch, [(1, 1, seconds * 0.8), (2.76, 0.4, 0.5), (5.4, 0.2, 0.2), (0.5, 0.15, seconds)], seconds)


@made
def suburb_bell_4(): return mix(2.6, (0, struck(659), 1), (0.55, struck(523), 1)), 0.6


@made
def suburb_bell_6(): return mix(4.4, *[(i * 0.62, struck(f), 0.9) for i, f in enumerate((415, 523, 466, 311))]), 0.55


@made
def suburb_bell_8():
    long = 0.9
    t = times(long)
    return shape(np.tanh(np.sign(np.sin(2 * np.pi * 120 * t)) * 0.6 + band(noise(long), 800, 4000) * 0.3) * 0.7, 0.01, 0.04), 0.45


@made
def suburb_bell_10():
    """Ding. The dong never comes."""
    return mix(2.2, (0, struck(659), 1)), 0.6


@made
def suburb_trike(): return mix(1.2, (0, ring(2100, METAL, 0.7), 1), (0.09, ring(2100, METAL, 0.7), 0.8), (0.3, ring(2100, METAL, 0.8), 0.9), (0.39, ring(2100, METAL, 0.8), 0.7)), 0.5


@made
def suburb_coin(): return mix(0.6, (0, ring(3900, GLASS, 0.3), 1), (0.07, ring(4400, GLASS, 0.3), 0.6), (0.15, ring(3600, GLASS, 0.3), 0.4)), 0.5


@made
def suburb_pull():
    whirr = shape(band(noise(0.5), 200, 2600) * np.linspace(0.3, 1, int(0.5 * RATE)), 0.03, 0.12)
    clicks = [(i * 0.034, ring(900, WOOD, 0.05), 0.5) for i in range(13)]
    return mix(0.75, (0, whirr, 0.8), *clicks), 0.55


@made
def suburb_sputter():
    t, placed = 0.0, []
    for i in range(16):
        placed.append((t, decay(band(noise(0.1), 70, 700), 0.07), 1.2 - i * 0.05))
        t += 0.03 + i * 0.006
    return mix(1.7, *placed), 0.6


@made
def suburb_bark():
    def one(start, end, seconds, loud):
        t = times(seconds)
        pitch = np.interp(t / seconds, [0, 0.2, 1], [start, start * 1.35, end])
        voice = sum(sine(pitch * k, seconds) / k ** 0.8 for k in range(1, 9))
        rough = voice * (1 + 0.5 * np.sin(2 * np.pi * 70 * t)) + band(noise(seconds), 500, 2600)[: len(t)] * 1.2
        return shape(band(rough, 250, 2600), 0.012, seconds * 0.6) * loud
    return room(mix(1.1, (0, one(330, 210, 0.2, 1), 1), (0.38, one(350, 220, 0.22, 1), 1)), 0.5, 0.2, 2500), 0.6


@made
def suburb_leash(): return mix(0.7, *[(t, ring(p, METAL, 0.18), 0.6) for t, p in ((0, 2600), (0.06, 3100), (0.13, 2800), (0.22, 3400), (0.33, 2500))]), 0.4


@made
def suburb_swing():
    pitch = 620 + 160 * np.sin(np.linspace(0, 3.0, int(0.55 * RATE)))
    x = sum(sine(pitch * k, 0.55) * w for k, w in ((1, 1), (2.02, 0.5), (3.1, 0.35))) * (0.6 + 0.4 * band(noise(0.55), None, 60) * 8)
    return shape(x, 0.12, 0.2), 0.3


@made
def suburb_tape():
    return mix(0.9, (0, shape(band(noise(0.6), 1200, 8000) * (0.7 + 0.3 * np.sign(sine(43, 0.6))), 0.02, 0.05), 1), (0.62, decay(band(noise(0.2), 200, 1500), 0.12), 0.6)), 0.55


@made
def suburb_lever(): return mix(1.4, (0, ring(180, METAL, 0.4), 1), (0.02, decay(band(noise(0.2), 60, 900), 0.12), 1.5), (0.35, ring(420, METAL, 0.3), 0.35), (0.7, decay(sine(58, 0.6), 0.5), 0.7)), 0.7


@made
def suburb_thump(): return mix(0.9, (0, ring(140, METAL, 0.8), 1), (0, decay(band(noise(0.1), 80, 700), 0.08), 1)), 0.6


@made
def suburb_key(): return mix(0.25, (0, decay(band(noise(0.06), 300, 3000), 0.04), 1), (0.1, decay(band(noise(0.06), 200, 1500), 0.04), 0.5)), 0.5


@made
def suburb_blind():
    slats = [(i * 0.028, decay(band(noise(0.03), 1500, 7000), 0.02), 0.5 + 0.5 * dice.random()) for i in range(26)]
    return mix(1.1, *slats, (0.78, decay(band(noise(0.1), 200, 2000), 0.08), 1.2)), 0.5


@made
def suburb_pencil(): return shape(band(noise(0.45), 1800, 7000) * (0.5 + 0.5 * np.abs(sine(5, 0.45))), 0.03, 0.08), 0.3


@made
def suburb_drip(): return ring(980, [(1, 1, 0.12), (1.6, 0.4, 0.06)], 0.25), 0.3


@made
def suburb_brush(): return mix(1.0, *[(i * 0.3, shape(band(noise(0.26), 600, 4200), 0.08, 0.12), 0.8) for i in range(3)]), 0.35


@made
def suburb_flag(): return mix(0.4, (0, ring(840, METAL, 0.2), 1), (0.05, ring(620, METAL, 0.2), 0.5)), 0.4


@made
def suburb_line(): return mix(1.4, *[(i * 0.09 + i * i * 0.002, ring(1250, WOOD, 0.05), 0.7 - i * 0.04) for i in range(13)]), 0.35


for name, function in MADE.items():
    if len(sys.argv) < 2 or sys.argv[1] in name:
        sound, peak = function()
        save(name, sound, peak)
        print(name)
