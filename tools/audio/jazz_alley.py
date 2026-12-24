#!/usr/bin/env python3
"""Makes the sounds of the alley behind the jazz club.

  tools/audio/jazz_alley.py                    Make whatever is missing
  tools/audio/jazz_alley.py jazz_alley_lid     Make these again
"""
import sys

from synth import *


def both(*sounds):
    """Lays sounds of any length on top of each other."""
    return mix(max(map(len, sounds)) / RATE + .001, *[(0, x, 1) for x in sounds])


# --- Music behind three doors. All three tunes are our own.

def through_a_door(x, high=900, boom=1.5):
    """What a door lets out: the low end, a little middle and the room behind it."""
    x = echo_loop(x, 1.1, 0.5, 2000)
    return band(x, 45, high, 2) + band(x, 60, 160) * boom + band(x, 1200, 2600) * 0.05


def loop_jazz_alley_door_canary():
    """Stride piano, fast, alone, with a foot on the floor."""
    tempo = 184
    chords = [(41, (57, 60, 63)), (41, (57, 60, 63)), (46, (58, 62, 65)), (46, (58, 61, 65)), (41, (57, 60, 65)), (38, (57, 60, 66)), (43, (58, 62, 65)), (36, (58, 60, 64)),
              (41, (57, 60, 63)), (34, (58, 62, 68)), (41, (57, 60, 65)), (38, (57, 60, 66)), (43, (59, 62, 65)), (36, (58, 60, 64)), (41, (57, 60, 65)), (36, (58, 60, 64))]
    left, right, foot = [], [], []
    licks = [[(0, 77), (.5, 75), (1, 72), (1.5, 74), (2, 75), (3, 72)], [(0, 81), (1, 80), (1.5, 77), (2, 75), (2.5, 72), (3, 69), (3.5, 72)], [(0, 74), (.5, 77), (1, 82), (2, 81), (2.5, 77), (3, 74)], [(.5, 73), (1, 77), (1.5, 82), (2.5, 80), (3, 77)]]
    for bar, (low, chord) in enumerate(chords):
        t = bar * 4
        left += [(t, low, .8, .8), (t, low - 12 if low > 40 else low + 12, .8, .35), (t + 2, low + (7 if low < 40 else -5), .8, .7)] + [(t + b, n, .4, .34) for b in (1, 3) for n in chord]
        near = lambda n: min((c + 12 * k for c in chord for k in (1, 2)), key=lambda c: abs(c - n)) if (n * 7 + bar) % 3 else n
        right += [(t + s, near(n), .45, .62) for s, n in licks[(bar * 5 + bar // 4) % 4]] if bar % 8 != 7 else [(t, 77, 1.5, .7), (t, 72, 1.5, .5), (t + 2, 76, 1, .5)]
        foot += [(t + b, 0, .2, .5) for b in range(4)]
    beats = len(chords) * 4
    thump = lambda _, seconds, loud: decay(sine(slide(90, 50, 0.16), 0.16), 0.1) * loud
    x = play(piano, left, tempo, beats) + play(piano, right, tempo, beats, .12) + play(thump, foot, tempo, beats) * .5
    return through_a_door(x, 1100)


def loop_jazz_alley_door_perdita():
    """A slow rumba for clarinet, bass, a wooden block and a shaker."""
    tempo, beats = 104, 64
    chords = [(45, (57, 60, 64)), (45, (57, 60, 64)), (50, (57, 62, 65)), (50, (57, 62, 65)), (40, (56, 62, 64)), (40, (56, 59, 64)), (45, (57, 60, 64)), (45, (57, 61, 67)),
              (50, (57, 62, 65)), (50, (57, 62, 65)), (45, (57, 60, 64)), (45, (57, 60, 64)), (47, (57, 62, 65)), (40, (56, 62, 64)), (45, (57, 60, 64)), (40, (56, 62, 64))]
    low, hands, block, shake = [], [], [], []
    for bar, (root, notes) in enumerate(chords):
        t = bar * 4
        low += [(t, root, 1.3, .7), (t + 1.5, root + 7 if root < 47 else root - 5, .9, .5), (t + 3, root, .8, .55)]
        hands += [(t + b, n, .3, .3) for b in (.5, 1.5, 2.5, 3.5) for n in notes]
        block += [(t + b, 0, .1, .6) for b in ((0, 1.5, 3) if bar % 2 == 0 else (1, 2))]
        shake += [(t + b / 2, 0, .1, .4 if b % 2 else .22) for b in range(8)]
    lead = [(0, 76, 3), (3, 74, .5), (3.5, 72, .5), (4, 71, 2), (6, 72, 1.5), (8, 74, 3), (11, 77, 1), (12, 76, 1.5), (13.5, 74, 2), (16, 71, 3), (19, 74, 1), (20, 72, 1), (21, 71, 1), (22, 68, 1.8), (24, 69, 5.5),
            (32, 77, 3), (35, 76, .5), (35.5, 74, .5), (36, 72, 1), (37, 74, 2.5), (40, 76, 3), (43, 72, 1), (44, 69, 3), (48, 74, 1.5), (49.5, 71, 1.5), (52, 68, 2), (54, 71, 1.6), (56, 69, 5)]
    tick = lambda _, seconds, loud: ring(1150, WOOD, 0.12) * loud
    sift = lambda _, seconds, loud: decay(band(noise(0.09), 3500, 9000), 0.05, 0.02) * loud
    x = play(bass, low, tempo, beats) * 1.0 + play(piano, hands, tempo, beats) * .6 + play(clarinet, [(s, n - 12, l * .95, .6) for s, n, l in lead], tempo, beats) * .8 + play(tick, block, tempo, beats) * .4 + play(sift, shake, tempo, beats) * .3
    return through_a_door(x, 1000)


def loop_jazz_alley_door_stair():
    """A slow blues in E for one guitar, far down some stairs."""
    tempo, beats = 66, 48
    roots = [40, 40, 40, 40, 45, 45, 40, 40, 47, 45, 40, 47]
    notes = []
    for bar, r in enumerate(roots):
        t = bar * 4
        notes += [(t + b, r, .9, .8 if b % 2 == 0 else .55) for b in range(4)] + [(t + b + .66, r + (7 if b % 2 == 0 else 9), .35, .45) for b in range(4)]
    for s, n, l in [(1.0, 64, .6), (1.66, 67, .3), (2, 69, 1.4), (3.66, 67, .3), (4, 64, 2), (6.66, 62, .3), (7, 64, 1), (9, 71, .6), (9.66, 69, .3), (10, 67, 1), (11, 64, 1), (12, 62, .6), (12.66, 64, 2), (17, 69, .6), (17.66, 72, .3), (18, 69, 1), (19, 67, 1),
                    (20, 64, 2), (25, 64, .6), (25.66, 67, .3), (26, 64, 2), (29, 62, .6), (29.66, 59, 1.6), (33, 71, .6), (33.66, 74, .3), (34, 71, 1.6), (37, 69, .6), (37.66, 72, .3), (38, 69, 1), (39, 67, .6), (40, 64, 2), (44, 59, .6), (44.66, 62, .3), (45, 64, .6), (45.66, 65, .3), (46, 66, 1)]:
        notes.append((s, n, l, .9))
    x = play(pluck, notes, tempo, beats, .16)
    return through_a_door(x, 1300, .8)


# --- Horns, held as long as a breath. The window's has the alley in it.

def blown(note, seconds=3.4):
    f, t = hertz(note), times(seconds)
    into = np.minimum(t / 0.09, 1)
    wobble = 0.0045 * np.sin(2 * np.pi * 5.1 * t) * np.clip((t - 0.5) / 0.6, 0, 1)
    glide = -0.018 * np.exp(-t / 0.035)
    phase = 2 * np.pi * np.cumsum(f * (1 + wobble + glide)) / RATE
    x = 0
    for k in range(1, 15):
        if f * k > 9000:
            break
        level = np.exp(-((np.log2(f * k / 1150)) / 1.35) ** 2) * (0.55 + 0.45 / k)
        x = x + np.sin(k * phase + k * 0.7) * level * into ** (0.6 + 0.24 * k) * (1 + 0.1 * np.sin(2 * np.pi * 5.1 * t + 1) * np.clip(t - 0.5, 0, 1))
    air = band(noise(seconds), 900, 5200) * 0.022 * (1 + 5 * np.exp(-t / 0.03))
    return shape(x + air[:len(x)], 0.012, 0.25)


for _note in range(55, 80, 4):
    globals()[f"jazz_alley_cornet_{_note}"] = lambda n=_note: blown(n)
    globals()[f"jazz_alley_window_{_note}"] = lambda n=_note: band(room(clarinet(n, 3.2, 0.8), 1.8, 0.7, 2600)[: int(3.4 * RATE)], 180, 2600) * np.minimum(np.linspace(14, 0, int(3.4 * RATE)), 1)


# --- Weather and pipes

def loop_jazz_alley_rain():
    x = band(noise(7), 700, 6500) * 0.22
    for _ in range(900): # Drops on tin, each with its own small note.
        at = dice.uniform(0, 6.9)
        x += mix(7, (at, ring(dice.uniform(900, 2700), METAL, 0.09), dice.uniform(0.05, 0.4) ** 2 * 3.2)) if _ % 2 else mix(7, (at, decay(band(noise(0.03), 1200, 7000), 0.012), dice.uniform(0.1, 0.8)))
    return seamless(x, 1.0)


def loop_jazz_alley_drip():
    drop = lambda p: decay(sine(slide(p, p * 1.9, 0.07, 0.6), 0.07), 0.05)
    return seamless(room(mix(8, *[(t, drop(p), 1) for t, p in ((0.4, 620), (1.9, 540), (2.6, 700), (4.4, 600), (5.0, 520), (6.7, 660))]), 1.2, 0.5, 3000, tail=False), 0.3)


def loop_jazz_alley_steam():
    x = band(noise(5), 1800, 9000) * (0.7 + 0.3 * np.clip(band(noise(5), high=2.5) * 30, -1, 1)) + band(noise(5), 200, 700) * 0.15
    return seamless(x, 0.8)


def loop_jazz_alley_neon():
    t = times(4)
    x = sum(np.sin(2 * np.pi * 120 * k * t + k) / k ** 0.7 for k in range(1, 26)) * (1 + 0.15 * np.clip(band(noise(4), high=9) * 25, -1, 1)[: len(t)])
    return seamless(band(x, 100, 3200) + band(noise(4), 3000, 8000) * 0.4, 0.5)


def jazz_alley_strike():
    x = silence(1.5)
    for at, long, loud in ((0, .05, 1), (.13, .04, .7), (.3, .1, 1), (.55, .06, .7), (.72, .7, .5)):
        t = times(long)
        x += mix(1.5, (at, shape(sum(np.sin(2 * np.pi * 120 * k * t) / k ** .5 for k in range(1, 30)), .002, .02), loud * .2), (at, decay(band(noise(.04), 1500, 9000), .012), loud))
    return x


def jazz_alley_dies():
    x = mix(0.8, (0, ring(2100, GLASS, 0.4), .5), (0, decay(band(noise(.1), 1500, 9000), .03), 1), (.05, decay(sine(slide(400, 60, .5, .5), .5), .3), .3))
    return x


# --- Things

def can(pitch, seconds):
    return ring(pitch, [(1, 1, seconds), (1.34, .8, seconds * .8), (1.93, .7, seconds * .6), (2.71, .5, seconds * .5), (3.3, .4, seconds * .35), (4.9, .3, .2)], seconds + .3, .02)


def jazz_alley_lid():
    return room(mix(1.6, (0, can(330, .5), .6), (0, decay(band(noise(.2), 700, 6000), .09), .8), (.16, can(345, .7), .5), (.27, can(338, .5), .25)), 1.4, .35)


def jazz_alley_lid_on():
    wobble = [(0.05 + .22 * (1 - .82 ** i) * 2.4, can(325 + i, .25), .9 * .8 ** i) for i in range(12)]
    return room(mix(1.9, (0, can(310, .8), 1), (0, decay(band(noise(.1), 400, 5000), .04), 1), *wobble), 1.4, .35)


def jazz_alley_ladder():
    parts = [(i * .055 * (1 + i * .012), can(520 + dice.uniform(-60, 60), .12), .5) for i in range(22)]
    return room(mix(2.4, (0, band(noise(1.5), 500, 4000) * np.linspace(.1, .3, int(1.5 * RATE)), 1), *parts, (1.52, can(190, 1.1), 1.6), (1.52, decay(band(noise(.2), 100, 2500), .09), 1.6), (1.7, can(205, .6), .5)), 1.8, .45)


def jazz_alley_rung():
    return room(mix(.5, (0, can(410, .22), .6), (0, decay(band(noise(.1), 200, 2500), .04), 1)), .8, .3)


def jazz_alley_bell():
    """A stage door's bell: a clapper on a cup, for as long as a thumb."""
    strike = lambda: ring(1480, BELL, .5, .004)
    return room(mix(1.5, *[(i * .043, strike(), .35 + .1 * (i % 2)) for i in range(17)]), 1.0, .3)


def jazz_alley_penny():
    return room(mix(.7, (0, ring(4300, METAL, .3), .7), (0, decay(band(noise(.02), 2000, 9000), .008), .8)), .9, .25, 7000)


def jazz_alley_penny_wall():
    return room(mix(.5, (0, ring(3300, METAL, .12), .5), (0, decay(band(noise(.05), 700, 5000), .015), 1)), .9, .25)


def jazz_alley_penny_spin():
    hits = [(.5 * (1 - (1 - i / 34) ** 1.7), ring(3900 + 12 * i, METAL, .07), .5 * (1 - i / 50)) for i in range(34)]
    return room(mix(.8, *hits), .7, .2, 7000)


def jazz_alley_mew():
    n = int(.62 * RATE)
    u = np.linspace(0, 1, n)
    f = 540 + 270 * np.sin(np.pi * np.minimum(u * 1.15, 1)) ** .8 - 70 * u
    phase = 2 * np.pi * np.cumsum(f * (1 + .008 * np.sin(2 * np.pi * 7 * times(.62)))) / RATE
    x = sum(np.sin(k * phase) * np.exp(-((f * k - (900 + 1700 * np.sin(np.pi * u))) / 1100) ** 2) for k in range(1, 9))
    return room(shape(x + band(noise(.62), 2500, 7000) * .05, .07, .2), .9, .2)


def jazz_alley_chirrup():
    n = int(.3 * RATE)
    f = np.linspace(330, 620, n)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    x = sum(np.sin(k * phase) / k for k in range(1, 7)) * (.55 + .45 * np.sign(np.sin(2 * np.pi * 27 * times(.3))))
    return room(shape(band(x, 250, 3200), .03, .08), .7, .15)


def loop_jazz_alley_lap():
    lick = lambda: both(decay(band(noise(.07), 900, 4200), .03, .012), decay(sine(slide(700, 1300, .05), .05), .02) * .25)
    return mix(3.0, *[(i * .272 + dice.uniform(0, .02), lick(), dice.uniform(.6, 1)) for i in range(11)])


def jazz_alley_tin():
    curl = shape(band(noise(.9), 1200, 7000), .05, .2) * (.5 + .5 * np.abs(np.sin(2 * np.pi * 9 * times(.9))))
    return mix(1.3, (0, decay(band(noise(.03), 1000, 6000), .012), 1), (.1, curl, .5), (.98, can(900, .12), .5))


def jazz_alley_tear():
    n = int(.95 * RATE)
    x = band((dice.random(n) > np.linspace(.985, .9, n)) * dice.uniform(-1, 1, n), 700, 9000) + band(noise(.95), 2000, 9000) * .12
    return shape(x * np.interp(np.linspace(0, 1, n), [0, .1, .5, .8, 1], [.2, .7, .4, 1, .1]), .02, .1)


def jazz_alley_bike_bell():
    return room(mix(1.5, *[(i * .06, ring(2350, BELL, 1.0, .002), .5) for i in range(4)], (.42, ring(2350, BELL, 1.0, .002), .8)), 1.0, .25, 7000)


def loop_jazz_alley_freewheel():
    return mix(2.0, *[(i * .05, both(ring(3100, WOOD, .03), decay(band(noise(.02), 2500, 8000), .004)), .6 + .1 * (i % 3)) for i in range(40)])


def jazz_alley_pulley():
    def cry(p, long):
        f = p * (1 + .04 * np.sin(2 * np.pi * 11 * times(long)))
        phase = 2 * np.pi * np.cumsum(f) / RATE
        return shape(np.sin(phase) + .6 * np.sin(2.4 * phase) + .3 * np.sin(3.8 * phase), .04, .08)
    return room(mix(1.5, (0, cry(980, .28), .5), (.42, cry(1080, .26), .6), (.85, cry(960, .3), .4), (0, shape(band(noise(1.3), 300, 1500), .1, .3), .3)), 1.2, .35)


def jazz_alley_knock():
    hit = lambda: both(decay(sine(slide(210, 120, .16), .16), .08), decay(band(noise(.05), 300, 2500), .018))
    return room(mix(.9, (0, hit(), 1), (.19, hit(), .8), (.36, hit(), 1)), .9, .3)


def jazz_alley_slot():
    return room(mix(.5, (0, shape(band(noise(.16), 600, 4500), .02, .03), .6), (.16, can(700, .12), .9), (.16, decay(band(noise(.05), 300, 3000), .02), 1)), .8, .25)


def loop_jazz_alley_perk():
    glug = lambda: decay(sine(slide(dice.uniform(180, 260), dice.uniform(420, 620), .11, .7), .11), .07, .015)
    return seamless(mix(4.5, (0, band(noise(4.5), 1500, 6000), .03), *[(dice.uniform(0, 4.2), glug(), dice.uniform(.3, 1)) for _ in range(34)]), .4)


def jazz_alley_applause():
    """One person, a palm on a window sill."""
    pat = lambda: both(decay(sine(slide(170, 95, .1), .1), .05), decay(band(noise(.05), 500, 2600), .015) * .7)
    return band(room(mix(1.6, *[(t, pat(), .7 + .3 * (i % 2)) for i, t in enumerate((0, .2, .4, .58, .77, 1.0))]), 1.6, .6), 90, 2600)


def jazz_alley_tap():
    """The test lamp's needle on a brass post."""
    return mix(.25, (0, ring(2600, METAL, .08), .6), (0, decay(band(noise(.02), 2000, 9000), .006), .7))


def jazz_alley_bite():
    t = times(.35)
    return mix(.5, (0, decay(np.sign(np.sin(2 * np.pi * 120 * t)) * noise(.35), .16), 1), (0, decay(band(noise(.1), 2000, 9000), .02), 1.6))


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if name.startswith(("jazz_alley_", "loop_jazz_alley_")) and callable(make):
            if name in wanted or not wanted and not (OUT / f"{name}.ogg").exists():
                save(name, make(), quality=1 if "door_" in name else 2)
                print(name, (OUT / f"{name}.ogg").stat().st_size // 1024, "KB")
