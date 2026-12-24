#!/usr/bin/env python3
"""Makes the sounds of the midway games and prizes in Cloud Pier's rolling area. Name some to make only those again."""
import sys

from synth import *

COIN = [(1, 1, 0.12), (1.83, 0.7, 0.1), (2.71, 0.5, 0.07), (4.1, 0.35, 0.05), (5.6, 0.2, 0.03)]


def _thump(pitch, seconds=0.16):
    return decay(sine(slide(pitch * 1.7, pitch * 0.7, seconds, 0.5), seconds), seconds * 0.8)


def _knock(pitch, soft=0.0):
    x = ring(pitch, WOOD, 0.18) + decay(band(noise(0.18), 300, 2600 * (1 - soft) + 300), 0.02) * 0.6
    return x


# Whack-a-gull

def pier_rolling_thump():
    """Padding on a gull, with the planks under it."""
    return room(mix(0.4, (0, _thump(95, 0.22), 1), (0, decay(band(noise(0.12), 200, 1600), 0.05), 0.7), (0.004, _knock(210, 0.6), 0.5)), 0.4, 0.15)


def pier_rolling_thud():
    return room(mix(0.4, (0, _thump(72, 0.2), 0.9), (0, _knock(165, 0.5), 0.9), (0.03, decay(band(noise(0.1), 400, 1500), 0.04), 0.2)), 0.5, 0.18)


def pier_rolling_pop():
    """Air in an old cylinder, and a clack at the top."""
    puff = shape(band(noise(0.12), 500, 3000) * np.linspace(1, 0.2, int(0.12 * RATE)), 0.005, 0.05)
    return mix(0.3, (0, puff, 0.5), (0.07, _knock(420), 0.7), (0.105, _knock(380), 0.25))


def _gull(start, top, end, seconds, rough=0.3):
    n = int(seconds * RATE)
    t = np.linspace(0, 1, n)
    pitch = np.interp(t, [0, 0.22, 1], [start, top, end]) * (1 + 0.012 * np.sin(2 * np.pi * 31 * times(seconds)[:n]))
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    x = sum(np.sin(phase * k) / k ** 0.7 for k in range(1, 8))
    x = x * (1 - rough + rough * noise(seconds)) + band(noise(seconds), 1200, 5000) * 0.15
    return shape(band(x, 700, 5200), 0.02, 0.09)


def pier_rolling_gull():
    return room(mix(0.9, (0, _gull(760, 1150, 830, 0.3), 1), (0.38, _gull(740, 1080, 760, 0.34), 0.8)), 0.6, 0.2)


def pier_rolling_squawk():
    """Cut short."""
    return room(mix(0.4, (0, _gull(980, 1500, 620, 0.2, 0.5), 1), (0.17, _gull(700, 760, 420, 0.13, 0.6), 0.6)), 0.4, 0.15)


def pier_rolling_buzzer():
    t = times(0.7)
    x = np.sign(np.sin(2 * np.pi * 118 * t)) * (0.8 + 0.2 * np.sin(2 * np.pi * 21 * t))
    return room(shape(band(x, 150, 2600), 0.01, 0.06), 0.5, 0.2)


def pier_rolling_reel():
    return mix(0.09, (0, ring(1500, METAL, 0.05), 0.4), (0.002, _knock(680), 0.7))


def pier_rolling_chime():
    return room(mix(1.2, (0, ring(1568, BELL, 0.9), 0.8), (0.09, ring(2093, BELL, 1.0), 0.8)), 0.6, 0.2)


# Pennies

def _coin(pitch, bounces=3):
    placed, at, loud = [], 0.0, 1.0
    for i in range(bounces):
        placed.append((at, ring(pitch * dice.uniform(0.97, 1.03), COIN, 0.2, 0.01), loud))
        at += 0.075 * 0.62 ** i
        loud *= 0.45
    return mix(0.4, *placed)


def pier_rolling_coin_0():
    return _coin(3300)


def pier_rolling_coin_1():
    return _coin(3850, 2)


def pier_rolling_coin_2():
    return _coin(2900, 4)


def pier_rolling_coin_in():
    return mix(0.25, (0, _knock(900), 0.4), (0.015, ring(2700, COIN, 0.18), 0.6), (0.07, decay(band(noise(0.1), 2000, 6000), 0.06), 0.25))


def pier_rolling_pin():
    return ring(4600, COIN, 0.1)


def pier_rolling_tray():
    """A penny in a tin tray."""
    tin = ring(640, METAL, 0.35) + ring(1010, METAL, 0.35) * 0.6
    return room(mix(0.6, (0, tin, 0.6), (0, _coin(3100, 4), 0.9)), 0.3, 0.12)


def pier_rolling_cup():
    return mix(0.6, *[(0.02 * i + dice.uniform(0, 0.012), ring(dice.uniform(2700, 4300), COIN, 0.14), dice.uniform(0.2, 0.6)) for i in range(16)], (0.3, _knock(300, 0.7), 0.5))


def loop_pier_rolling_shelf():
    """In and out: the motor strains a little each way. Two trips."""
    seconds = 2 / 0.42 + 1.0
    t = times(seconds)
    load = 0.6 + 0.4 * np.sin(2 * np.pi * 0.42 * t)
    hum = np.tanh(np.sin(2 * np.pi * 50 * t) * 2) * 0.3 * load
    slide_ = band(noise(seconds), 1200, 5200) * np.abs(np.cos(2 * np.pi * 0.42 * t)) ** 1.5 * 0.35
    teeth = np.maximum(np.sin(2 * np.pi * 13 * t), 0) ** 20 * band(noise(seconds), 700, 2400) * 0.4 * load
    return seamless(band(hum, high=600) + slide_ + teeth, 1.0)


# Ducks

def _water(seconds, low=350, high=2600, blobs=24):
    placed = [(0, decay(band(noise(seconds), low, high), seconds * 0.45), 0.5)]
    for _ in range(blobs):
        long = dice.uniform(0.02, 0.07)
        p = dice.uniform(450, 1500)
        placed.append((dice.uniform(0, seconds * 0.7) ** 1.3, decay(sine(slide(p, p * dice.uniform(1.3, 2.1), long), long), long), dice.uniform(0.15, 0.5)))
    return mix(seconds, *placed)


def pier_rolling_splash():
    return room(_water(0.55), 0.4, 0.15)


def pier_rolling_drip():
    return room(mix(0.8, *[(t, decay(sine(slide(p, p * 1.9, 0.05), 0.05), 0.045), l) for t, p, l in ((0, 900, 1), (0.16, 1150, 0.7), (0.37, 820, 0.6), (0.6, 1010, 0.35))]), 0.5, 0.2)


def pier_rolling_hook():
    return mix(0.3, (0, ring(2300, METAL, 0.2), 0.7), (0.05, ring(2900, METAL, 0.2), 0.35))


def pier_rolling_duck():
    """The reed inside a tin duck."""
    def quack(seconds, pitch):
        t = times(seconds)
        x = sum(np.sin(2 * np.pi * pitch * k * t * (1 - 0.12 * t / seconds)) / k ** 0.4 for k in range(1, 12))
        return shape(band(x * (0.7 + 0.3 * noise(seconds)), 600, 3200), 0.012, 0.05)
    return room(mix(0.5, (0, quack(0.13, 265), 1), (0.17, quack(0.16, 250), 0.9)), 0.3, 0.1)


def loop_pier_rolling_pond():
    seconds = 8
    placed = [(0, band(noise(seconds), 250, 900) * 0.1, 1)]
    for _ in range(80):
        p, long = dice.uniform(380, 1250), dice.uniform(0.03, 0.11)
        placed.append((dice.uniform(0, seconds - 0.2), decay(sine(slide(p, p * dice.uniform(1.1, 1.8), long), long), long, 0.008), dice.uniform(0.05, 0.3)))
    return seamless(mix(seconds, *placed))


# The claw

def loop_pier_rolling_claw():
    t = times(4)
    whine = np.tanh(np.sin(2 * np.pi * 212 * t + 2 * np.sin(2 * np.pi * 3 * t)) * 2) * 0.2
    teeth = np.maximum(np.sin(2 * np.pi * 24 * t), 0) ** 10 * band(noise(4), 900, 3800)
    return seamless(band(whine, 150, 1500) + teeth * 0.6)


def pier_rolling_ratchet():
    """The winch pays out."""
    clicks = [(0.045 * i + dice.uniform(0, 0.006), mix(0.05, (0, ring(1250, METAL, 0.04), 0.5), (0, _knock(600)[:2000], 0.5)), dice.uniform(0.6, 1)) for i in range(24)]
    whine = shape(sine(slide(170, 150, 1.15), 1.15) * 0.12 + band(noise(1.15), 300, 900) * 0.1, 0.05, 0.1)
    return room(mix(1.3, (0, whine, 1), *clicks), 0.4, 0.12)


def pier_rolling_clank():
    return room(mix(0.5, (0, ring(520, METAL, 0.4), 0.8), (0.045, ring(760, METAL, 0.3), 0.5), (0, _knock(260), 0.6)), 0.5, 0.2)


def pier_rolling_creak():
    rate = slide(30, 60, 0.5)
    teeth = np.maximum(np.sin(2 * np.pi * np.cumsum(rate) / RATE), 0) ** 10
    return room(shape(band(teeth * noise(0.5), 700, 1500), 0.03, 0.15), 0.4, 0.2)


def pier_rolling_soft():
    return mix(0.25, (0, _thump(120, 0.15), 0.7), (0, decay(band(noise(0.2), 200, 1400), 0.09, 0.01), 0.6))


def pier_rolling_chute():
    slip = shape(band(noise(0.35), 300, 1800), 0.06, 0.08) * 0.5
    return room(mix(0.95, (0, slip, 0.7), (0.32, _thump(100, 0.18), 0.8), (0.36, ring(430, METAL, 0.35), 0.5), (0.5, ring(450, METAL, 0.25), 0.25), (0.6, ring(445, METAL, 0.2), 0.12)), 0.4, 0.15)


# Roll-a-ball

def loop_pier_rolling_ball():
    t = times(5)
    boards = 0.8 + 0.2 * np.sin(2 * np.pi * 7.3 * t)
    x = band(noise(5), 70, 420) + band(noise(5), 420, 1400) * 0.25
    return seamless(x * boards)


def pier_rolling_release():
    return mix(0.3, (0, _knock(230, 0.4), 0.8), (0.02, shape(band(noise(0.25), 90, 600), 0.03, 0.15), 0.6))


def pier_rolling_rack():
    """Nine wooden balls run down to the front."""
    placed = [(0, shape(band(noise(1.1), 90, 700), 0.1, 0.3), 0.35)]
    placed += [(0.3 + 0.075 * i + dice.uniform(0, 0.02), _knock(dice.uniform(760, 960)), 0.9 - 0.05 * i) for i in range(9)]
    return room(mix(1.4, *placed), 0.5, 0.15)


def pier_rolling_wall():
    return room(_knock(330), 0.3, 0.12)


def pier_rolling_cork():
    return room(mix(0.3, (0, _thump(150, 0.12), 0.6), (0, _knock(250, 0.5), 0.8)), 0.3, 0.12)


def pier_rolling_rim():
    return room(mix(0.3, (0, _knock(620), 0.9), (0, ring(1450, METAL, 0.12), 0.18)), 0.3, 0.12)


def pier_rolling_sink():
    placed = [(0, _knock(300, 0.4), 1), (0.09, shape(band(noise(0.6), 90, 600), 0.05, 0.3), 0.5), (0.13, _knock(240, 0.5), 0.5), (0.5, _knock(420), 0.3)]
    return room(mix(0.9, *placed), 0.5, 0.2)


def pier_rolling_flag():
    return mix(0.25, (0, ring(900, METAL, 0.12), 0.5), (0.06, ring(1150, METAL, 0.15), 0.7), (0.09, ring(1130, METAL, 0.1), 0.25))


# The water race

def loop_pier_rolling_spray():
    t = times(4)
    return seamless(band(noise(4), 1800, 8000) * (0.85 + 0.15 * np.sin(2 * np.pi * 9 * t)) + band(noise(4), 300, 900) * 0.2)


def loop_pier_rolling_gurgle():
    placed = []
    for _ in range(150):
        p, long = dice.uniform(220, 800), dice.uniform(0.03, 0.09)
        placed.append((dice.uniform(0, 4.8), decay(sine(slide(p, p * dice.uniform(1.2, 2.2), long), long), long, 0.006), dice.uniform(0.2, 0.8)))
    return seamless(mix(5, *placed) + band(noise(5), 200, 700) * 0.12)


# The counter and what it sells

def pier_rolling_tick():
    return _knock(850)[: int(0.08 * RATE)]


def pier_rolling_chew():
    """Rollers, teeth and a strip of card, for as long as it takes."""
    t = times(1.6)
    grind = np.maximum(np.sin(2 * np.pi * 17 * t), 0) ** 4 * band(noise(1.6), 700, 5200)
    hum = np.tanh(np.sin(2 * np.pi * 63 * t) * 2.5) * 0.25
    bites = [(0.095 * i, decay(band(noise(0.07), 1500, 7500), 0.035), 0.8) for i in range(15)]
    return room(mix(2.0, (0, shape(grind * 0.6 + band(hum, high=700), 0.08, 0.15), 1), *bites, (1.62, ring(1050, METAL, 0.2), 0.4), (1.7, _knock(300), 0.5)), 0.3, 0.1)


def pier_rolling_crackle():
    clicks = np.zeros(int(0.35 * RATE))
    for _ in range(60):
        i = dice.integers(0, len(clicks) - 400)
        clicks[i:i + 300] += decay(band(noise(300 / RATE + 1e-4)[:300], 2500, 9000), 0.004) * dice.uniform(0.2, 1)
    return clicks


def pier_rolling_whistle():
    """Tin, with a pea in it."""
    t = times(0.75)
    pea = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 27 * t))
    x = np.sin(2 * np.pi * np.cumsum(2550 + 60 * pea) / RATE) + 0.5 * np.sin(2 * np.pi * np.cumsum(2790 + 70 * pea) / RATE)
    return room(shape((x + band(noise(0.75), 2000, 6000) * 0.4) * band(pea, high=200), 0.02, 0.07), 0.9, 0.25)


def _kazoo(notes):
    out, at = [], 0.0
    for note, long in notes:
        t = times(long)
        pitch = hertz(note) * (1 + 0.012 * np.sin(2 * np.pi * 6 * t)) * np.interp(t, [0, 0.05], [0.94, 1])
        phase = 2 * np.pi * np.cumsum(pitch) / RATE
        x = np.tanh(np.sin(phase) * 5) + 0.5 * np.sin(phase * 3 + 1) + band(np.sign(np.sin(phase)) * noise(long), 1500, 5000) * 0.8
        out.append((at, shape(band(x, 300, 4200), 0.02, 0.05), 1))
        at += long * 1.04
    return room(mix(at + 0.1, *out), 0.4, 0.12)


def pier_rolling_kazoo_0():
    return _kazoo([(67, 0.18), (67, 0.18), (69, 0.18), (67, 0.18), (72, 0.32), (71, 0.5)])


def pier_rolling_kazoo_1():
    return _kazoo([(60, 0.16), (64, 0.16), (67, 0.16), (72, 0.3), (67, 0.16), (72, 0.55)])


def pier_rolling_kazoo_2():
    return _kazoo([(70, 0.28), (69, 0.28), (68, 0.28), (67, 0.9)])


def pier_rolling_honk():
    t = times(0.28)
    x = sum(np.sin(2 * np.pi * 330 * k * t * (1 - 0.15 * t / 0.28)) / k ** 0.5 for k in range(1, 10))
    return room(mix(0.5, (0, shape(band(x, 300, 2600), 0.015, 0.06), 1), (0.3, shape(band(noise(0.15), 500, 2500), 0.03, 0.08), 0.15)), 0.3, 0.12)


def pier_rolling_squeak():
    t = times(0.24)
    p = np.interp(t, [0, 0.08, 0.24], [900, 1500, 1050])
    x = np.sin(2 * np.pi * np.cumsum(p) / RATE) + 0.4 * np.sin(4 * np.pi * np.cumsum(p) / RATE)
    return shape(x + band(noise(0.24), 1500, 5000) * 0.25, 0.02, 0.08)


def pier_rolling_frog():
    return room(mix(0.25, (0, ring(1900, METAL, 0.06), 0.8), (0.002, _knock(1200), 0.6), (0.055, ring(1500, METAL, 0.05), 0.6)), 0.2, 0.1)


def pier_rolling_blow():
    return shape(band(noise(0.7), 500, 3500), 0.12, 0.4)


def pier_rolling_yoyo():
    seconds = 1.5
    t = times(seconds)
    p = np.interp(t, [0, 0.42, 1.1, 1.5], [70, 240, 200, 80])
    whirr = np.sin(2 * np.pi * np.cumsum(p) / RATE) ** 3
    return shape(band(whirr, 100, 1500) * 0.5 + band(noise(seconds), 700, 2400) * 0.12 * np.interp(t, [0, 0.42, 1.5], [0.2, 1, 0.4]), 0.05, 0.12)


def pier_rolling_catch():
    return mix(0.2, (0, _knock(360, 0.4), 0.8), (0, _thump(140, 0.1), 0.4))


def pier_rolling_globe():
    placed = [(0.18 * i, shape(band(noise(0.2), 500, 1900), 0.06, 0.1), 0.35) for i in range(4)]
    placed += [(dice.uniform(0, 0.75), decay(sine(slide(p, p * 1.6, 0.04), 0.04), 0.035), 0.3) for p in dice.uniform(500, 1300, 14)]
    return mix(1.0, *placed)


def pier_rolling_stick():
    return mix(0.2, (0, _thump(260, 0.06), 0.6), (0.01, ring(2600, GLASS, 0.18), 0.25))


def pier_rolling_bear():
    """The growler in his belly, tired but willing."""
    seconds = 1.1
    t = times(seconds)
    p = np.interp(t, [0, 0.25, 1.1], [92, 118, 74])
    x = sum(np.sin(2 * np.pi * np.cumsum(p) / RATE * k) / k ** 0.8 for k in range(1, 14))
    flutter = 0.7 + 0.3 * np.sin(2 * np.pi * 23 * t)
    return room(mix(1.4, (0, shape(band(x * flutter, 90, 1300), 0.08, 0.35), 1), (0, shape(band(noise(1.1), 300, 1500), 0.2, 0.5), 0.12)), 0.3, 0.1)


def loop_pier_rolling_airship():
    t = times(3)
    tick = np.maximum(np.sin(2 * np.pi * 21 * t), 0) ** 14 * band(noise(3), 1500, 5000)
    return seamless(tick + np.sin(2 * np.pi * 126 * t) * 0.08 + band(noise(3), 600, 1800) * 0.06)


def loop_pier_rolling_music_box():
    """A slow waltz of our own, plucked on a comb with a tooth missing."""
    tune = [(0, 76), (1, 79), (2, 84), (3, 83), (5, 79), (6, 77), (7, 81), (8, 86), (9, 84), (12, 83), (13, 86), (14, 91), (15, 89), (17, 86), (18, 84), (19, 88), (20, 91), (21, 84),
            (24, 81), (25, 84), (26, 89), (27, 88), (29, 84), (30, 79), (31, 84), (32, 88), (33, 86), (36, 77), (37, 81), (38, 84), (39, 83), (41, 79), (42, 84), (45, 72)]
    bass = [48, 55, 53, 48, 55, 53, 52, 48, 53, 48, 57, 50, 53, 55, 48, 48]
    notes = [(b, n, 2.5, 0.8) for b, n in tune if n != 86 or b != 33] + [(i * 3, bass[i] + 12, 2, 0.5) for i in range(16)]
    notes += [(i * 3 + k, bass[i] + 12 + (16 if k == 1 else 19), 1, 0.25) for i in range(16) for k in (1, 2)]

    def comb(note, seconds, loud):
        f = hertz(note)
        t = times(seconds + 1.4)
        x = np.sin(2 * np.pi * f * t) * np.exp(-t * 2.6) + 0.35 * np.sin(2 * np.pi * f * 2.99 * t) * np.exp(-t * 7) + 0.2 * np.sin(2 * np.pi * f * 6.2 * t) * np.exp(-t * 18)
        x[: int(0.006 * RATE)] += band(noise(0.006), 2000, 8000)[: int(0.006 * RATE)] * 0.15
        return shape(x * loud, 0.001, 0.3)
    return echo_loop(play(comb, notes, 104, 48), 0.6, 0.12)


for name, made in list(globals().items()):
    if name.startswith(("pier_", "loop_pier")) and getattr(made, "__module__", "") == "__main__":
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
