#!/usr/bin/env python3
"""Makes the sounds of the Evenholm's ballroom, card room and cloakroom.

  tools/audio/hotel_ballroom.py               Make whatever is missing
  tools/audio/hotel_ballroom.py hotel_chips   Make these again

All the dance tunes were written for Skyrise. Each function's name is its file's name.
"""
import sys

from synth import *


# --- Records

def old_record(x, wow=0.0016, dust=1.0):
    """A shellac disc: no lows or highs, a little wow, and crackle. It still loops."""
    t = np.arange(len(x)) / RATE
    span = len(x) / RATE
    turns = round(span * 1.3)
    x = np.interp((t + wow * np.sin(2 * np.pi * turns * t / span)) % span, t, x)
    x = band(echo_loop(x, 1.1, 0.3, 3200), 190, 4300)
    x /= np.max(np.abs(x))
    clicks = (dice.random(len(x)) > 0.99985) * dice.uniform(0.2, 1.0, len(x))
    return x + (band(clicks, 900, 7000) * 0.35 + band(noise(span + .01), 1500, 6000)[: len(x)] * 0.012) * dust


def chord_stabs(chords, beats_in_bar, hits, length, loud):
    return [(bar * beats_in_bar + h, n, length, loud) for bar, (_, notes) in enumerate(chords) for h in hits for n in notes]


G, C, D7 = (43, [59, 62, 67]), (48, [60, 64, 67]), (50, [60, 66, 69])
EM, AM, B7 = (40, [59, 64, 67]), (45, [60, 64, 69]), (47, [59, 63, 69])
CM = (48, [60, 63, 67])
WALTZ_A = [G, EM, C, D7, G, EM, AM, D7]
WALTZ_END = [G, B7, C, CM, G, D7, G, G]
WALTZ_B = [AM, D7, G, EM, B7, EM, AM, D7]
#                (beat, note, beats)
TUNE_A = [(0, 74, 2), (2, 71, 1), (3, 67, 2.8), (6, 72, 2), (8, 76, 1), (9, 74, 2.8), (12, 74, 2), (14, 79, 1), (15, 78, 1), (16, 76, 1), (17, 71, 1), (18, 72, 2), (20, 69, 1), (21, 66, 2.6)]
TUNE_END = [(0, 74, 2), (2, 71, 1), (3, 75, 2), (5, 78, 1), (6, 79, 2), (8, 76, 1), (9, 75, 2.8), (12, 74, 2), (14, 71, 1), (15, 69, 1), (16, 74, 1), (17, 66, 1), (18, 67, 5)]
TUNE_B = [(0, 76, 1), (1, 72, 1), (2, 69, 1), (3, 72, 2), (5, 74, 1), (6, 71, 1), (7, 74, 1), (8, 79, 1), (9, 76, 2.8), (12, 75, 1), (13, 78, 1), (14, 81, 1), (15, 79, 2), (17, 76, 1), (18, 72, 1.5), (19.5, 71, .5), (20, 69, 1), (21, 74, 2.8)]
WALTZ = 88


def _waltz(lead=strings, second=clarinet, full=True):
    chords = WALTZ_A + WALTZ_END + WALTZ_B + WALTZ_END
    tune = [(s + at, n, l, 0.8) for at, part in ((0, TUNE_A), (24, TUNE_END), (48, TUNE_B), (72, TUNE_END)) for s, n, l in part]
    x = play(bass, [(i * 3, c[0], 1.6, 0.9) for i, c in enumerate(chords)], WALTZ, 96)
    x += play(piano, chord_stabs(chords, 3, (1, 2), 0.6, 0.35), WALTZ, 96) * 0.5
    if full:
        x += play(lead, tune[: len(TUNE_A) + len(TUNE_END)] + [(s, n, l, v * .7) for s, n, l, v in tune[len(TUNE_A) + len(TUNE_END):]], WALTZ, 96) * 0.6
        x += play(second, [(s, n, l, 0.5) for s, n, l, _ in tune if s >= 48], WALTZ, 96) * 0.6
        x += play(strings, [(i * 3, c[1][1] + 12, 2.9, 0.25) for i, c in enumerate(chords)], WALTZ, 96) * 0.4
    return x


def loop_hotel_waltz():
    return old_record(_waltz())


def loop_hotel_foxtrot():
    f, d, g, c7, bb, a7 = (41, [57, 60, 65]), (38, [57, 62, 65]), (43, [58, 62, 65]), (48, [58, 64, 67]), (46, [58, 62, 65]), (45, [57, 61, 67])
    a = [f, d, g, c7, f, a7, bb, c7]
    b = [bb, bb, f, d, g, g, c7, c7]
    ta = [(0, 72, 1), (1, 69, .5), (1.5, 72, 1.5), (3.5, 74, .5), (4, 72, 1), (5, 69, .5), (5.5, 65, 2), (8, 70, 1), (9, 67, .5), (9.5, 70, 1.5), (11.5, 72, .5), (12, 70, 1), (13, 67, .5), (13.5, 64, 2),
          (16, 65, .5), (16.5, 69, .5), (17, 72, .5), (17.5, 77, 1.5), (20, 76, .5), (20.5, 73, .5), (21, 69, .5), (21.5, 73, 1.5), (24, 74, 1), (25, 77, .5), (25.5, 74, 1.5), (28, 72, .5), (28.5, 70, .5), (29, 67, .5), (29.5, 65, 2)]
    tb = [(0, 74, 1.5), (1.5, 77, .5), (2, 74, 1), (4, 73, 1.5), (5.5, 77, .5), (6, 73, 1), (8, 72, 1), (9, 69, 1), (10, 72, 1), (12, 69, 2.5), (16, 70, 1), (17, 71, 1), (18, 74, 1.5), (20, 77, 1), (21, 76, 1), (22, 74, 1), (24, 72, 1), (25, 74, .5), (25.5, 72, 1.5), (28, 67, .5), (28.5, 70, .5), (29, 72, 2)]
    chords = a + b + a
    tune = [(s, n, l, .8) for s, n, l in ta] + [(s + 32, n, l, .75) for s, n, l in tb] + [(s + 64, n, l, .8) for s, n, l in ta]
    beats, tempo = 96, 132
    x = play(bass, [(i * 4 + k, c[0] + (7 if k else 0), 1.2, .9) for i, c in enumerate(chords) for k in (0, 2)], tempo, beats)
    x += play(pluck, chord_stabs(chords, 4, (0, 1, 2, 3), .3, .4), tempo, beats) * 0.7
    x += play(muted_trumpet, [q for q in tune if q[0] < 32 or q[0] >= 64], tempo, beats, 0.12) * 0.9
    x += play(clarinet, [q for q in tune if 32 <= q[0] < 64] + [(s, n - 9, l, .35) for s, n, l, _ in tune if s >= 64], tempo, beats, 0.12) * 0.6
    beat = 60 / tempo
    for i in range(beats):
        x += mix(len(x) / RATE, (i * beat, brush(.1, .35 if i % 2 else .16), 1), ((i + .62) * beat, brush(.04, .16 if i % 2 else 0.0), 1))
    return old_record(x)


def loop_hotel_tango():
    dm, gm, a7, bb = (38, [57, 62, 65]), (43, [58, 62, 67]), (45, [57, 61, 67]), (46, [58, 62, 65])
    chords = [dm, dm, a7, a7, a7, a7, dm, dm, gm, gm, dm, dm, a7, a7, dm, dm, bb, bb, dm, dm, gm, a7, dm, dm]
    ta = [(0, 69, .5), (.5, 68, .5), (1, 69, .5), (1.5, 74, 1), (2.5, 77, 1.3), (4, 76, .5), (4.5, 74, .5), (5, 73, .5), (5.5, 74, 2), (8, 67, .5), (8.5, 66, .5), (9, 67, .5), (9.5, 73, 1), (10.5, 76, 1.3), (12, 74, .5), (12.5, 73, .5), (13, 70, .5), (13.5, 69, 2)]
    tb = [(16, 69, .5), (16.5, 68, .5), (17, 69, .5), (17.5, 73, 1), (18.5, 79, 1.3), (20, 77, .5), (20.5, 76, .5), (21, 73, .5), (21.5, 76, 2), (24, 77, .75), (24.75, 76, .25), (25, 74, 1), (26, 69, 1), (27, 65, 1), (28, 62, 2.5)]
    tc = [(32, 74, 1.5), (33.5, 70, .5), (34, 67, 2), (36, 72, .5), (36.5, 70, .5), (37, 67, .5), (37.5, 70, 2), (40, 69, 1.5), (41.5, 65, .5), (42, 62, 2), (44, 65, .5), (44.5, 69, .5), (45, 74, .5), (45.5, 77, 2),
          (48, 76, .5), (48.5, 73, .5), (49, 69, .5), (49.5, 67, 2), (52, 69, .5), (52.5, 73, .5), (53, 76, .5), (53.5, 79, 2), (56, 77, 1), (57, 76, .5), (57.5, 74, 1.5), (60, 62, 2),
          (64, 77, 3), (67, 74, 1), (68, 70, 3), (72, 74, 3), (75, 69, 1), (76, 65, 3), (80, 70, 1), (81, 67, 1), (82, 74, 1), (83, 70, 1), (84, 69, 1), (85, 73, 1), (86, 76, 1), (87, 79, 1), (88, 77, .75), (88.75, 76, .25), (89, 74, 2), (92, 69, .5), (92.5, 73, .5), (93, 74, 1)]
    tune = [(s, n, l, .8) for s, n, l in ta + tb + tc]
    x = play(bass, [(i * 4 + k, c[0] + up, .5, .95) for i, c in enumerate(chords) for k, up in ((0, 0), (1.5, 7), (2, 12), (3, 7))], 124, 96)
    x += play(piano, chord_stabs(chords, 4, (0, 1.5, 2, 3), .25, .5), 124, 96) * .55
    x += play(organ, [(s, n, l * .85, v) for s, n, l, v in tune], 124, 96) * .55
    x += play(strings, [(s, n + 12, l, .3) for s, n, l, _ in tune if s >= 64], 124, 96) * .6
    return old_record(x)


def loop_hotel_blank():
    """The record with no label: the same waltz, from another room, with feet."""
    x = _waltz(full=False)
    span = len(x) / RATE
    x = band(echo_loop(x, 2.8, 0.9, 1200), 120, 900)
    x /= np.max(np.abs(x))
    beat = 60 / WALTZ
    for i in range(96):
        for _ in range(3):
            x += mix(span, (max(0, i * beat + dice.normal(0, .035)), decay(band(noise(.16), 180, 1500), .1) * dice.uniform(.04, .13) * (1 if i % 3 == 0 else .6), 1))
    return old_record(x, .003, 1.4)


def hotel_needle():
    return mix(1.3, (0, decay(band(noise(.1), 300, 2500), .05), 1), (.08, shape(band(noise(1.1), 1200, 6000), .1, .5), .12), *[(.15 + dice.random(), decay(band(noise(.03), 1500, 6000), .008), .5) for _ in range(9)])


def hotel_crank():
    return mix(1.5, *[(i * .075, decay(band(noise(.05), 900, 4500), .018), .7 + .3 * (i % 3 == 0)) for i in range(17)], (0, shape(band(noise(1.4), 90, 380), .1, .2), .4))


# --- The band's instruments: one long note each, pitched in the game

def hotel_note_trumpet():
    return room(muted_trumpet(69, 1.0, 1), 1.0, .3)


def hotel_note_clarinet():
    return room(clarinet(69, 1.0, 1), 1.0, .3)


def hotel_note_violin():
    return room(band(strings(69, 1.0, 1), 250, 6000), 1.0, .3)


def hotel_note_bass():
    return room(mix(1.4, (0, pluck(45, 1.3, 1), 1), (0, bass(45, 1.3, .7), 1)), .8, .2)


def hotel_drum():
    return room(mix(.6, (0, snare(.9), 1), (.11, snare(.4), 1), (.2, snare(.9), 1)), .7, .25)


def hotel_cymbal():
    x = sum(sine(f, 1.8, dice.uniform(0, 6)) for f in dice.uniform(2500, 9000, 40))
    return decay(x / 12 + band(noise(1.8), 5000, 12000), 1.5)


# --- The ballroom

def hotel_balloon_pop():
    return room(mix(.25, (0, decay(noise(.1), .03), 1), (.004, decay(band(noise(.2), 200, 1800), .07), .8)), .9, .35, 6000)


def hotel_mic_tap():
    return mix(.4, (0, decay(sine(slide(140, 60, .25, .5), .25), .16), 1), (0, decay(band(noise(.05), 300, 2500), .02), .5))


def hotel_mic_squeal():
    return shape(sine(slide(1850, 1910, 1.1), 1.1) * np.linspace(.05, 1, int(1.1 * RATE)) ** 2, .1, .25)


def hotel_curtain():
    pulley = mix(2.6, *[(i * .11, decay(band(noise(.05), 700, 3000), .02), .5) for i in range(22)])
    return pulley * .5 + shape(band(noise(2.6), 150, 1100), .5, .9) * .5


def hotel_dimmer():
    return mix(.3, (0, decay(band(noise(.05), 300, 1800), .02), 1), (.05, decay(band(noise(.2), 120, 600), .08), .5))


def hotel_glass():
    return mix(.9, (0, ring(2250, GLASS, .8), 1), (.05, ring(2610, GLASS, .7), .6))


# --- Cards

def hotel_card():
    return shape(band(noise(.2), 1200, 6500) * np.linspace(1, .2, int(.2 * RATE)), .02, .1)


def hotel_card_flip():
    return mix(.22, (0, shape(band(noise(.09), 1500, 7000), .02, .05), .6), (.09, decay(band(noise(.06), 500, 4000), .02), 1))


def hotel_shuffle():
    return mix(1.5, *[(.05 + i * .017 + dice.random() * .006, decay(band(noise(.03), 1500, 7000), .009), .4 + .6 * np.sin(np.pi * i / 34)) for i in range(34)],
               *[(.8 + i * .013, decay(band(noise(.03), 1200, 6000), .009), .5) for i in range(26)], (1.3, decay(band(noise(.08), 300, 2500), .03), .8))


def hotel_chips():
    return mix(.5, *[(i * .045 + dice.random() * .015, ring(dice.uniform(2700, 3500), [(1, 1, .035), (1.7, .6, .025), (2.9, .4, .015)], .1), .9 - .13 * i) for i in range(5)])


def loop_hotel_ball_roll():
    return seamless(band(noise(3), 700, 3200) * (.7 + 2 * band(noise(3), high=25)) + band(noise(3), 120, 380) * .5, .5)


def hotel_ball_hop():
    return mix(.18, (0, ring(2050, [(1, 1, .04), (2.4, .6, .02), (4.1, .3, .012)], .12), 1), (0, decay(band(noise(.04), 700, 3500), .012), .7))


# --- The cloakroom

def hotel_coat_rail():
    ticks = mix(3.2, *[(i * .085, ring(dice.uniform(900, 1100), METAL, .12), .4) for i in range(36)])
    return shape(ticks + band(noise(3.2), 300, 1500) * .25, .15, .4)


def hotel_coat():
    return shape(band(noise(.45), 250, 2600) * (.6 + 2 * band(noise(.45), high=16)), .06, .2)


LOUD = {"loop_hotel_blank": .45, "hotel_mic_squeal": .25, "hotel_coat": .35, "hotel_card": .4}


def main():
    wanted = sys.argv[1:]
    for name, made in list(globals().items()):
        if name.startswith(("hotel_", "loop_hotel_")) and ((wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists())):
            save(name, made(), LOUD.get(name, .7))
            print("made", name)


if __name__ == "__main__":
    main()
