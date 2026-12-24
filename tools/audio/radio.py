#!/usr/bin/env python3
"""Makes the sounds of the radio station floor, as tools/audio/sounds.py does.

  tools/audio/radio.py                 Make whatever is missing
  tools/audio/radio.py radio_needle    Make these again

Each function's name is its file's name in art/sounds, starting with radio_ or
loop_radio_.
"""
import sys

from synth import *


# Control room

def _singers(notes, seconds, loud=1.0, vowel=((700, 130, 1.0), (1150, 160, 0.5), (2750, 250, 0.16))):
    """Three people a note, singing "ah" the way station jingles do."""
    t = times(seconds)
    out = silence(seconds)
    for note in notes:
        for k in range(3):
            f = hertz(note) * (1 + dice.normal(0, 0.0025))
            slip = 0.35 * np.exp(-t / 0.05) + 0.018 * np.minimum(t / 0.5, 1) * 6 * np.sin(2 * np.pi * (5.1 + 0.3 * k) * t + k)
            turn = 2 * np.pi * np.cumsum(f * 2 ** (-slip / 12)) / RATE
            for h in range(1, int(4200 / f) + 1):
                weight = 0.05 + sum(w * np.exp(-((f * h - c) / b) ** 2 / 2) for c, b, w in vowel)
                out += np.sin(h * turn + h * k) * weight / h ** 0.5
    return shape(out * loud / len(notes) / 3, 0.05, min(0.35, seconds / 3))


def _jingle(length, sung, struck, low=(), bells=(), wet=0.3):
    """Voices as (start, notes, seconds), vibraphone, bass and bells as (start, note, loudness)."""
    from radio_music import hall, upright, vibraphone
    x = mix(length, *[(at, _singers(notes, seconds), 0.62) for at, notes, seconds in sung],
            *[(at, vibraphone(note, 0.7, loud), 0.5) for at, note, loud in struck],
            *[(at, upright(note, 1.4, loud), 0.42) for at, note, loud in low],
            *[(at, ring(hertz(note), BELL, 3.0), loud) for at, note, loud in bells])
    return shape(hall(x, 1.5, wet, 4200), 0.003, 0.5)


def radio_jingle_1():
    # "Half-light", then "one-oh-eight point three" on the five notes of Blue Hour, Standing.
    chords = [(0.0, (62, 65, 69, 74), 0.5), (0.46, (60, 65, 69, 72), 0.75)]
    tune = [(1.3, 69), (1.58, 72), (1.86, 76), (2.42, 74), (2.7, 67)]
    chords += [(at, (note - 12, note - 5 if note != 76 else 69, note), 0.36) for at, note in tune[:4]] + [(2.7, (57, 60, 64, 67), 1.7)]
    struck = [(at, note + 12, 0.6) for at, note in tune] + [(0.0, 74, 0.5), (0.46, 72, 0.5), (2.98, 84, 0.3), (3.12, 88, 0.3), (3.26, 91, 0.35)]
    return _jingle(5.2, chords, struck, [(0, 38, 0.8), (0.46, 41, 0.7), (1.3, 43, 0.6), (1.86, 36, 0.7), (2.7, 41, 0.9)], [(3.4, 79, 0.16)])


def radio_jingle_2():
    # The five notes in a hurry.
    struck = [(0.32 + 0.09 * i, note, 0.65) for i, note in enumerate((81, 84, 88, 86, 79))]
    rush = band(noise(0.45), 700, 6000) * np.linspace(0, 1, int(0.45 * RATE)) ** 2.5
    x = _jingle(2.1, [(0.68, (57, 64, 67, 72), 0.9)], struck, [(0.68, 41, 0.9)], [(0.72, 91, 0.08)])
    return x + mix(2.1, (0.0, shape(rush, 0.01, 0.05), 0.1))[: len(x)]


def radio_jingle_3():
    # The top of the hour: four quarters, the same tune, and one bell that is not on the chord.
    quarters = [(0.0, 76, 0.55), (0.42, 72, 0.5), (0.84, 74, 0.55), (1.26, 67, 0.6)]
    chords = [(1.9, (57, 60, 64, 69), 0.5), (2.36, (58, 62, 65, 72), 0.5), (2.82, (57, 60, 67, 76), 0.8), (3.6, (58, 62, 65, 74), 0.5), (4.06, (57, 60, 64, 67), 2.0)]
    struck = quarters + [(at, notes[-1] + 12, 0.55) for at, notes, _ in chords]
    return _jingle(7.0, chords, struck, [(1.9, 38, 0.8), (2.36, 34, 0.8), (2.82, 41, 0.8), (3.6, 36, 0.8), (4.06, 41, 0.95)],
                   [(0.0, 64, 0.1), (4.5, 71, 0.2)], 0.36)


def voice_tone(pitch, seconds, formants):
    """A rough sung or crowed note: a buzz through a few resonances."""
    buzz = np.sign(sine(pitch, seconds)) * 0.4 + sine(pitch, seconds) * 0.6 + noise(seconds) * 0.05
    return sum(band(buzz, f * 0.88, f * 1.14) * loud for f, loud in formants)


def radio_ctl_button():
    return mix(0.2, (0, ring(420, WOOD, 0.12), 0.7), (0.0, decay(band(noise(0.04), 1200, 6000), 0.015), 0.8), (0.07, decay(band(noise(0.04), 900, 4000), 0.012), 0.35))


def radio_ctl_cart():
    return mix(0.6, (0, decay(band(noise(0.1), 200, 2500), 0.05), 1), (0.05, ring(260, WOOD, 0.2), 0.9), (0.16, ring(900, METAL, 0.2), 0.3), (0.2, decay(band(noise(0.1), 500, 3000), 0.04), 0.5))


def radio_deck_drop():
    crackle = [(0.12 + 0.6 * dice.random(), decay(band(noise(0.02), 1500, 9000), 0.004), 0.15 + 0.25 * dice.random()) for _ in range(16)]
    return mix(0.9, (0.06, decay(band(noise(0.12), 60, 500), 0.06), 1.0), (0.06, ring(140, WOOD, 0.15), 0.6), *crackle)


def radio_deck_lift():
    return mix(0.4, (0, decay(band(noise(0.1), 300, 3500), 0.03), 0.8), (0.03, decay(sine(slide(300, 90, 0.12), 0.12), 0.08), 0.6))


def radio_deck_switch():
    return mix(0.3, (0, ring(700, WOOD, 0.12), 0.8), (0.05, ring(190, WOOD, 0.2), 0.7), (0.05, decay(band(noise(0.05), 800, 5000), 0.012), 0.6))


def loop_radio_runout():
    turn = 60 / 33.333
    x = band(noise(turn * 3), 400, 5000) * 0.02
    for i in range(3):
        for off, loud in ((0.3, 1.0), (0.36, 0.5), (1.1, 0.12)):
            click = decay(band(noise(0.05), 250, 4200), 0.012) * loud
            at = int((i * turn + off) * RATE)
            x[at:at + len(click)] += click
    return x


def loop_radio_cue():
    x = band(noise(9), 60, 420) * 0.5 + sine(60, 9) * 0.03
    breath = np.zeros(len(x))
    for start in (0.8, 4.6):
        inhale, exhale = shape(band(noise(1.3), 900, 3200), 0.6, 0.4), shape(band(noise(1.7), 500, 1900), 0.3, 1.2)
        for at, puff, loud in ((start, inhale, 0.16), (start + 1.5, exhale, 0.2)):
            i = int(at * RATE)
            breath[i:i + len(puff)] += puff * loud
    return seamless(x + breath, 0.8)


def radio_ctl_spring():
    t = times(0.7)
    return shape(sine(520 + 160 * np.sin(2 * np.pi * 7 * t) * np.exp(-t * 4), 0.7) * np.exp(-t * 6) * 0.4 + decay(band(noise(0.7), 700, 3000), 0.12) * 0.5, 0.005, 0.1)


def radio_ctl_pen():
    return mix(0.6, (0.02, shape(band(noise(0.12), 1800, 7000), 0.03, 0.05), 0.7), (0.2, shape(band(noise(0.26), 1800, 7500) * slide(0.5, 1, 0.26), 0.02, 0.05), 1))


def radio_ctl_chair():
    pitch = 210 + 70 * np.sin(np.linspace(0, 5, int(0.8 * RATE))) + 12 * band(noise(0.8), high=30) * 20
    x = band(np.sign(sine(pitch, 0.8)), 300, 2200) * (0.4 + 0.6 * np.abs(sine(5.5, 0.8)))
    return shape(x * np.linspace(1, 0.3, len(x)), 0.05, 0.3) * 0.5


def radio_ctl_static():
    return shape(band(noise(1.4), 400, 6000) * (0.4 + 0.6 * np.abs(band(noise(1.4), high=9) * 30).clip(0, 1)) + sine(slide(2600, 700, 1.4, 0.5), 1.4) * 0.12, 0.03, 0.3)


def radio_cart_sweeper():
    rise = band(noise(1.5), 500, 9000) * np.linspace(0, 1, int(1.5 * RATE)) ** 2.5
    wow = sine(slide(180, 1900, 1.5, 2.2), 1.5) * np.linspace(0, 0.6, int(1.5 * RATE))
    hits = [(1.5 + i * 0.11, electric_piano(n, 1.4 - i * 0.1, 0.8), 0.5) for i, n in enumerate((62, 69, 72, 76, 81))]
    return room(mix(3.4, (0, rise, 0.5), (0, wow, 0.4), (1.5, kick(1.0), 1), *hits), 1.4, 0.35)


def clapping(seconds, people, build=0.4):
    claps = []
    for _ in range(people):
        t, gap, pitch = dice.random() * build, dice.uniform(0.17, 0.27), dice.uniform(900, 1700)
        while t < seconds - 0.4:
            fade = min(1, (seconds - t) / 1.6)
            claps.append((t, decay(band(noise(0.05), pitch * 0.6, pitch * 1.8), 0.016), dice.uniform(0.3, 0.8) * fade))
            t += gap * dice.uniform(0.9, 1.1)
            gap *= 1.004
    return claps


def radio_cart_applause():
    # Everyone stops but one.
    last = [(5.2 + i * 0.42, decay(band(noise(0.06), 700, 2300), 0.02), 1.1) for i in range(4)]
    return room(mix(7.2, *clapping(5, 34), *last), 0.9, 0.35)


def radio_cart_foghorn():
    low = sum(sine(82 * k * (1 + 0.002 * d), 3.0) / k ** 0.8 for k in range(1, 9) for d in (-1, 1))
    horn = shape(band(low, 60, 900), 0.25, 0.5)
    drop = shape(band(sum(sine(slide(82, 55, 0.7, 2) * k, 0.7) / k ** 0.8 for k in range(1, 8)), 40, 700), 0.05, 0.3)
    # A second one answers from farther off.
    away = band(shape(band(sum(sine(73.4 * k, 2.2) / k for k in range(1, 6)), 50, 500), 0.4, 0.8), high=280)
    return room(mix(7.5, (0, horn, 1), (2.7, drop, 0.8), (4.9, away, 0.28)), 2.6, 0.5, 1600)


def radio_cart_rooster():
    def crow(start, end, seconds):
        wobble = 1 + 0.03 * sine(27, seconds)
        n = int(seconds * RATE)
        return shape(voice_tone(slide(start, end, seconds, 0.6) * wobble[:n], seconds, ((900, 1), (1500, 1.1), (2700, 0.7), (3900, 0.3))), 0.03, 0.06)
    return room(mix(2.6, (0, crow(520, 640, 0.18), 0.8), (0.24, crow(640, 760, 0.17), 0.9), (0.46, crow(860, 940, 0.34), 1.1), (0.84, crow(900, 480, 1.1), 1)), 1.2, 0.3)


def radio_cart_blank():
    # This room. Someone walks in, sits, and is about to speak.
    steps = []
    for i in range(6):
        thud = decay(band(noise(0.2), 60, 420), 0.07) + decay(band(noise(0.2), 1200, 3500), 0.03) * 0.12
        steps.append((0.9 + i * 0.62 + dice.random() * 0.04, thud, 0.25 + i * 0.14))
    breath = shape(band(noise(0.8), 900, 3400), 0.5, 0.12)
    return mix(7.6, (0, band(noise(7.6), 60, 500) * 0.05, 1), *steps, (5.0, radio_ctl_chair(), 0.7), (6.5, breath, 0.35), (7.35, decay(noise(0.1), 0.01), 0.7))


def radio_cart_rain():
    x = band(noise(9), 700, 7500) * 0.12 + band(noise(9), 90, 500) * 0.12
    drops = [(9 * dice.random(), ring(dice.uniform(900, 2600), GLASS, 0.08), dice.uniform(0.03, 0.2)) for _ in range(120)]
    rumble = shape(band(noise(3.2), 30, 130), 0.4, 2) * 3
    return shape(mix(9, (0, x, 1), *drops, (4.6, rumble, 0.7)), 0.6, 1.2)


def radio_cart_laughter():
    ha = []
    for _ in range(16):
        t, base, rate = dice.random() * 0.8, dice.uniform(130, 330), dice.uniform(0.15, 0.21)
        for i in range(int(dice.uniform(6, 14))):
            pitch = slide(base * 1.15, base * 0.9, 0.12) * (1 - i * 0.012)
            ha.append((t + i * rate, shape(voice_tone(pitch, 0.12, ((700, 1), (1150, 0.8), (2600, 0.25))) + band(noise(0.12), 800, 3000) * 0.12, 0.02, 0.05), dice.uniform(0.3, 0.8) * 0.94 ** i))
    lone = [(3.9 + i * 0.2, shape(voice_tone(slide(250, 200, 0.12), 0.12, ((700, 1), (1150, 0.8))), 0.02, 0.05), 0.4 * 0.8 ** i) for i in range(5)]
    return room(mix(5.2, *ha, *lone), 0.8, 0.3)


def radio_cart_telephone():
    def bell():
        warble = 0.5 + 0.5 * np.sign(sine(22, 1.7))
        return shape((ring(1180, [(1, 1, 9), (2.4, 0.5, 9)], 1.7) + ring(1490, [(1, 1, 9), (2.7, 0.4, 9)], 1.7)) * warble, 0.01, 0.12)
    pickup = mix(0.4, (0, ring(320, WOOD, 0.2), 1), (0.08, decay(band(noise(0.1), 500, 3000), 0.03), 0.8))
    return room(mix(8.6, (0, bell(), 0.5), (3.4, bell(), 0.5), (6.2, pickup, 0.6), (6.6, band(noise(1.8), 300, 2500) * 0.04, 1)), 0.7, 0.25)


# Control room: the call-in phone

def radio_phone_ring():
    """A desk set turned down low: two soft warbles."""
    warble = np.where(sine(17, 0.42) > 0, sine(740, 0.42) + 0.3 * sine(1480, 0.42), sine(620, 0.42) + 0.3 * sine(1240, 0.42))
    warble = shape(band(warble, 400, 2600), 0.02, 0.12)
    return room(mix(1.1, (0, warble, 0.8), (0.52, warble, 0.7)), 0.4, 0.12)


def radio_phone_pick():
    return mix(0.45, (0, ring(520, WOOD, 0.1), 0.6), (0.01, decay(band(noise(0.05), 1200, 5000), 0.02), 0.8),
               (0.09, band(decay(noise(0.3), 0.2), 400, 2800), 0.12), (0.1, decay(sine(95, 0.1), 0.05), 0.4))


def radio_phone_down():
    return mix(0.5, (0, ring(240, WOOD, 0.2), 0.9), (0.05, ring(330, WOOD, 0.15), 0.6), (0.06, ring(1900, METAL, 0.3), 0.08))


def radio_phone_tone():
    """They have gone: a click and the exchange's tone."""
    return mix(1.5, (0, decay(band(noise(0.05), 800, 3000), 0.02), 0.9), (0.3, shape(sine(350, 1.1) + sine(440, 1.1), 0.01, 0.3), 0.22))


def radio_phone_four():
    """A line with nothing on the other end. Near the close, someone sets something down."""
    air = band(noise(5.0), 300, 1400) * 0.12 + sine(60, 5.0) * 0.05
    return shape(mix(5.0, (0, air, 1), (3.4, ring(1350, GLASS, 0.4), 0.18), (3.44, ring(300, WOOD, 0.1), 0.25)), 0.4, 0.8)


def loop_radio_hold():
    """Hold music: a small waltz for electric piano and vibes, heard down a wire."""
    chords = [(48, 64, 67), (45, 60, 64), (50, 65, 69), (43, 62, 65), (52, 67, 71), (45, 61, 67), (50, 65, 69), (43, 59, 65)]
    notes = []
    for i, (low, a, c) in enumerate(chords):
        notes += [(i * 3, low, 2.6, 0.55), (i * 3 + 1, a, 0.6, 0.3), (i * 3 + 1, c, 0.6, 0.3), (i * 3 + 2, a, 0.6, 0.25), (i * 3 + 2, c, 0.6, 0.25)]
    tune = [(0, 76, 2, 0.5), (2, 79, 1, 0.4), (3, 76, 3, 0.45), (6, 77, 2, 0.5), (8, 74, 1, 0.4), (9, 71, 3, 0.45),
            (12, 79, 2, 0.5), (14, 83, 1, 0.4), (15, 81, 3, 0.45), (18, 77, 1.5, 0.45), (19.5, 74, 1.5, 0.4), (21, 71, 2, 0.4)]
    x = play(electric_piano, notes, 108, 24) + play(vibes, tune, 108, 24) * 0.7
    return band(np.concatenate([x, x])[len(x) // 2: len(x) // 2 + len(x)], 320, 3000)


# Library


def radio_lib_flip():
    """One sleeve falling against the next."""
    return mix(0.3, (0, decay(band(noise(0.06), 900, 6000), 0.03), 0.35), (0.05, decay(band(noise(0.2), 120, 1400), 0.07, 0.004), 1.0),
               (0.05, decay(sine(150, 0.1), 0.04), 0.35), (0.085, decay(band(noise(0.1), 500, 3500), 0.03), 0.25))


def radio_lib_sleeve():
    """Cardboard sliding past cardboard."""
    n = band(noise(0.42), 700, 5200)
    return shape(n * (0.35 + 0.65 * np.sin(np.linspace(0, np.pi, len(n))) ** 2) * (1 + 0.4 * band(noise(0.42), high=40) * 20), 0.03, 0.14)


def radio_lib_drawer():
    """A small wooden drawer on wooden runners, with a stop at the end."""
    run = shape(band(noise(0.36), 160, 1700), 0.05, 0.06) * (1 + 0.5 * sine(31, 0.36))
    return mix(0.7, (0, run, 0.5), (0.34, ring(210, WOOD, 0.3), 0.9), (0.345, decay(band(noise(0.12), 200, 2500), 0.04), 0.6))


def radio_lib_stamp():
    """A date stamp: spring, thump, spring."""
    return mix(0.6, (0, ring(1900, METAL, 0.12), 0.12), (0.05, decay(sine(slide(130, 60, 0.15), 0.15), 0.08), 1.0),
               (0.05, decay(band(noise(0.1), 300, 2600), 0.03), 0.8), (0.24, ring(2300, METAL, 0.14), 0.16))


def radio_lib_stop():
    """The ladder meeting the end of its rail."""
    return room(mix(0.5, (0, ring(320, METAL, 0.45), 0.6), (0, decay(sine(85, 0.2), 0.09), 1.0), (0.02, ring(140, WOOD, 0.3), 0.8)), 0.4, 0.2)


def loop_radio_lib_ladder():
    """Small wheels on a brass rail."""
    x = band(noise(4.0), 90, 700) * (0.7 + 0.3 * sine(7.25, 4.0)) + band(noise(4.0), 1800, 4200) * 0.12 * (0.5 + 0.5 * sine(14.5, 4.0))
    for i in range(10):
        x = x + mix(4.0, (i * 0.4 + 0.02 * dice.uniform(0, 1), ring(900, METAL, 0.1), 0.06))
    return seamless(x, 0.5)


def radio_lib_knock():
    """A cracker tin, set down."""
    return ring(620, METAL, 0.4) * 0.6 + mix(0.4, (0, decay(band(noise(0.08), 300, 3000), 0.03), 0.8))


# Newsroom

def _clack(loud=1.0, pitch=1900):
    return (decay(band(noise(0.05), 1200, 6500), 0.018, 0.0005) + ring(pitch, METAL, 0.05) * 0.18 + decay(sine(170, 0.05), 0.03) * 0.5) * loud


def loop_radio_teletype():
    beats = [(i * 0.0667 + dice.uniform(0, 0.006), _clack(dice.uniform(0.6, 1), dice.uniform(1500, 2300)), 1) for i in range(90)]
    motor = (sine(118, 6) * 0.05 + sine(236, 6) * 0.03 + band(noise(6), 200, 900) * 0.05)
    return seamless(room(mix(6, *beats), 0.3, 0.2, tail=False) + motor, 0.4)


def radio_line_feed():
    zip_ = band(noise(0.22), 800, 4000) * np.linspace(0.2, 0.7, int(0.22 * RATE))
    return room(mix(0.45, (0, zip_, 0.5), (0.2, _clack(1.4, 700), 1), (0.2, decay(sine(95, 0.15), 0.1), 0.8)), 0.3, 0.2)


def radio_wire_bell():
    strike = ring(1760, BELL, 1.6)
    return room(mix(2.4, *[(i * 0.24, strike, 1 - i * 0.04) for i in range(5)]), 0.8, 0.2)


def radio_tear():
    x = band(noise(0.35), 1500, 9000) * (0.4 + 0.6 * np.abs(band(noise(0.35), high=60)) * 12)
    return shape(x, 0.02, 0.08)


def radio_type_key():
    return room(mix(0.15, (0, decay(sine(240, 0.05), 0.03), 0.4), (0.022, _clack(1, 1500), 1)), 0.2, 0.15)


def radio_type_return():
    zip_ = sum(np.concatenate([silence(i * 0.018), decay(band(noise(0.012), 2000, 7000), 0.008, 0.0005), silence(0.5 - i * 0.018 - 0.012 + 0.01)])[: int(0.5 * RATE)] for i in range(24))
    return room(mix(0.65, (0, zip_, 0.6), (0.44, _clack(1.5, 600), 1), (0.44, decay(sine(110, 0.12), 0.08), 0.8)), 0.3, 0.2)


def radio_type_bell():
    return ring(2637, BELL, 1.0)


def radio_clock_wind():
    return room(mix(0.9, *[(i * 0.055 + (0.12 if i > 6 else 0), decay(band(noise(0.02), 2500, 8000), 0.01, 0.0005) + ring(3100, METAL, 0.02) * 0.3, 0.8) for i in range(13)]), 0.2, 0.15)


def loop_radio_clock():
    tick = ring(2100, WOOD, 0.08) + decay(band(noise(0.08), 2500, 7000), 0.008, 0.0005) * 0.6
    tock = ring(1700, WOOD, 0.08) + decay(band(noise(0.08), 2000, 6000), 0.008, 0.0005) * 0.6
    return mix(4.0, *[(i * 0.5 + (0.03 if i == 5 else 0), tick if i % 2 == 0 else tock, 1) for i in range(8)])


def radio_drawer():
    roll = band(noise(0.5), 120, 900) * (0.5 + 0.2 * sine(38, 0.5)) * np.linspace(1, 0.4, int(0.5 * RATE))
    return room(mix(0.75, (0, roll, 0.6), (0.44, ring(210, METAL, 0.25), 0.5), (0.44, decay(sine(70, 0.15), 0.1), 0.8)), 0.4, 0.2)


def radio_blinds():
    hits = [(0.02 * i + dice.uniform(0, 0.012), decay(band(noise(0.03), 1800, 8000), 0.012, 0.0005), dice.uniform(0.3, 1)) for i in range(26)]
    return room(mix(0.75, *hits), 0.3, 0.2)


def loop_radio_scanner():
    x = band(noise(6), 500, 3800) * (1 + 0.25 * band(noise(6), high=3) * 40)
    return seamless(x + sine(1000, 6) * 0.012, 0.6)


def radio_squelch():
    return shape(band(noise(0.13), 700, 4000), 0.002, 0.012)


def loop_radio_news_reels():
    hiss = band(noise(5), 2500, 9000) * 0.08
    motor = sine(60, 5) * 0.2 + sine(120, 5) * 0.12 + band(noise(5), 100, 400) * 0.2
    rub = band(noise(5), 600, 1500) * (0.5 + 0.5 * sine(1.0, 5)) * 0.08
    return seamless(hiss + motor + rub, 0.5)


def radio_splice():
    snip = decay(band(noise(0.05), 3000, 9000), 0.03, 0.001)
    return room(mix(0.35, (0, snip, 0.7), (0.07, snip, 1), (0.16, ring(900, WOOD, 0.1), 0.8)), 0.2, 0.15)


def radio_tape_button():
    return room(mix(0.25, (0, decay(sine(130, 0.1), 0.06), 1), (0.004, _clack(0.8, 500), 1)), 0.2, 0.2)


def radio_tap_glass():
    return room(mix(0.5, (0, ring(2400, GLASS, 0.12), 0.7), (0, ring(700, WOOD, 0.1), 1), (0.14, ring(2400, GLASS, 0.12), 0.6), (0.14, ring(720, WOOD, 0.1), 0.9)), 0.2, 0.15)


def radio_flip():
    return room(mix(0.3, (0, band(noise(0.08), 900, 5000) * np.linspace(0, 1, int(0.08 * RATE)), 0.3), (0.08, ring(520, WOOD, 0.12), 1), (0.08, decay(band(noise(0.04), 800, 5000), 0.02), 0.7)), 0.2, 0.15)


def radio_receiver():
    return room(mix(0.3, (0, ring(480, WOOD, 0.1), 1), (0.05, ring(620, WOOD, 0.1), 0.6), (0.05, ring(2300, BELL, 0.2), 0.12)), 0.2, 0.15)


def radio_magnet():
    return room(mix(0.2, (0, ring(1100, WOOD, 0.08), 0.8), (0, decay(sine(160, 0.08), 0.05), 0.8)), 0.15, 0.1)



# Transmitter and break room

def _hum(pitch, loud, seconds=6.0):
    return sum(sine(pitch * k, seconds, k) * w for k, w in loud)


def loop_radio_hum():
    """Transformers and a blower. Whole cycles, so it repeats cleanly."""
    t = times(6)
    x = _hum(60, ((1, 0.5), (2, 1), (3, 0.25), (4, 0.4), (6, 0.2), (8, 0.12), (12, 0.06))) * (1 + 0.06 * np.sin(2 * np.pi * t / 2))
    air = seamless(band(noise(7), 120, 900))[: len(t)]
    return x + air * 1.1


def radio_spin_down():
    f = slide(120, 28, 3.2, 0.7)
    x = sine(f, 3.2) + 0.5 * sine(f * 2, 3.2) + 0.25 * sine(f * 3.01, 3.2)
    return shape(x * np.linspace(1, 0, len(x)) ** 1.6 + band(noise(3.2), 100, 700) * np.linspace(0.8, 0, len(x)) ** 2, 0.02, 0.4)


def radio_spin_up():
    f = slide(30, 120, 3.0, 0.5)
    x = sine(f, 3.0) + 0.5 * sine(f * 2, 3.0) + 0.25 * sine(f * 3.01, 3.0)
    return shape(x * np.linspace(0, 1, len(x)) ** 1.2 + band(noise(3.0), 100, 700) * np.linspace(0, 0.8, len(x)), 0.2, 0.5)


def radio_big_switch():
    x = ring(170, METAL, 0.7, 0.03) + 0.8 * decay(band(noise(0.7), 200, 3500), 0.05)
    return room(mix(0.9, (0.0, decay(band(noise(0.06), 900, 5000), 0.03), 0.4), (0.09, x, 1)), 0.7, 0.3)


def radio_small_switch():
    return mix(0.2, (0, ring(900, METAL, 0.12, 0.03), 0.4), (0, decay(band(noise(0.1), 1200, 6000), 0.02), 0.8), (0.03, decay(band(noise(0.1), 500, 3000), 0.03), 0.7))


def radio_trip():
    """A breaker lets go."""
    body = decay(sine(slide(120, 50, 0.5, 0.5), 0.5), 0.25) + 0.8 * decay(band(noise(0.5), 150, 2500), 0.09)
    buzz = shape(np.sign(sine(120, 0.16)) * band(noise(0.16), 500, 6000), 0.002, 0.05)
    return room(mix(1.0, (0, buzz, 0.7), (0.14, body, 1.2), (0.15, ring(230, METAL, 0.6, 0.04), 0.6), (0.23, ring(310, METAL, 0.4, 0.04), 0.3)), 1.0, 0.35)


def radio_plate_on():
    thump = decay(sine(slide(90, 60, 0.6, 0.5), 0.6), 0.4)
    return room(mix(1.2, (0, ring(200, METAL, 0.5, 0.03), 0.5), (0.05, thump, 1), (0.06, shape(_hum(60, ((2, 1), (4, 0.5), (6, 0.3)), 1.0), 0.02, 0.8), 0.5)), 0.6, 0.25)


def radio_tube_seat():
    return mix(0.5, (0, decay(band(noise(0.1), 1500, 7000), 0.03), 0.5), (0.06, ring(1500, GLASS, 0.3, 0.02), 0.35), (0.16, decay(band(noise(0.2), 300, 2500), 0.05), 1))


def radio_tube_die():
    crackle = band(noise(0.7), 1500, 9000) * (dice.uniform(0, 1, int(0.7 * RATE)) > 0.996) * 6
    return crackle * np.linspace(1, 0.2, len(crackle)) + mix(0.7, (0.5, ring(2100, GLASS, 0.2, 0.02), 0.4))


def loop_radio_static():
    """Shortwave between stations: hiss, crackle and something slow in it."""
    t = times(9)
    swell = 0.62 + 0.2 * np.sin(2 * np.pi * t / 4.0) + 0.14 * np.sin(2 * np.pi * t / 2.1 + 1)
    hiss = band(noise(9), 250, 3800) * swell
    pops = band((dice.uniform(0, 1, len(t)) > 0.9997) * dice.uniform(-1, 1, len(t)), 300, 3000) * 9
    return seamless(hiss + pops, 1.0)


def loop_radio_whistle():
    """The whine beside a signal. The dial bends its pitch."""
    return sine(500, 2.0) + 0.12 * sine(1000, 2.0)


def radio_numbers_tune():
    notes = [(0, 72, 1, 0.6), (1, 76, 1, 0.6), (2, 74, 1, 0.6), (3, 69, 2, 0.6), (6, 72, 1, 0.5), (7, 76, 1, 0.5), (8, 77, 1, 0.5), (9, 71, 2, 0.5)]
    x = play(lambda n, s, l: shape(sum(sine(hertz(n) * k, s) / k ** 1.4 for k in (1, 2, 3, 5)) * l, 0.02, 0.06), notes, 132, 13)
    return band(x, 300, 3200)


def radio_halveth_chime():
    notes = [(0, 67, 1, 0.6), (1, 74, 1, 0.6), (2, 71, 1, 0.6), (3, 78, 3, 0.6)]
    return band(play(vibes, notes, 110, 8), 300, 3500)


def radio_sea_bell():
    return band(room(mix(5.0, (0.1, ring(420, BELL, 3.0, 0.004), 1), (2.3, ring(420, BELL, 2.6, 0.004), 0.8)), 1.5, 0.4), 200, 2800)


def radio_ticks():
    tick = shape(sine(1000, 0.012), 0.001, 0.004)
    return mix(10.0, *[(i + 0.02, tick, 1) for i in range(10)])


def radio_tone():
    return shape(sine(1000, 1.0), 0.004, 0.01) * 0.6


def loop_radio_lonely():
    """A slow waltz on one piano in an empty room, nine bars long."""
    left = [45, 41, 48, 43, 45, 41, 40, 40, 45]
    chords = [(60, 64), (57, 60), (55, 60), (55, 59), (60, 64), (57, 62), (56, 62), (56, 59), (57, 64)]
    tune = [(0, 76, 3), (3, 77, 1), (4, 76, 1), (5, 72, 1), (6, 74, 2), (8, 72, 1), (9, 71, 3), (12, 72, 2), (14, 76, 1), (15, 81, 3), (18, 80, 2), (20, 77, 1), (21, 76, 3), (24, 69, 2.5)]
    notes = [(b * 3, n, 3, 0.4) for b, n in enumerate(left)]
    for b, pair in enumerate(chords):
        for beat in (1, 2):
            notes += [(b * 3 + beat, n, 0.9, 0.17) for n in pair]
    notes += [(s, n, d, 0.5) for s, n, d in tune]
    return band(echo_loop(play(piano, notes, 72, 27), 2.0, 0.5, 2500), 180, 3000)


def radio_breath():
    n = int(2.0 * RATE)
    t = np.linspace(0, 1, n)
    x = dice.uniform(-1, 1, n)
    into = band(x, 700, 2600) * np.sin(np.pi * t) ** 2
    out = band(dice.uniform(-1, 1, n), 350, 1500) * np.sin(np.pi * t) ** 1.5 * (1 - 0.4 * t)
    return mix(5.2, (0.1, into, 0.7), (2.3, out, 1))


def radio_far_phone():
    t = times(2.0)
    bell = sum(np.sin(2 * np.pi * f * t) * w for f, w in ((1180, 1), (1420, 0.8), (2960, 0.3))) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 20 * t)))
    return band(room(mix(6.0, (0.2, shape(bell, 0.01, 0.4), 1)), 1.8, 0.7, 2500, tail=False), 300, 2200)


def radio_patch_in():
    return mix(0.35, (0, decay(band(noise(0.2), 900, 6000), 0.03), 0.7), (0.05, ring(700, METAL, 0.2, 0.03), 0.3), (0.06, decay(sine(slide(200, 60, 0.2), 0.2), 0.08), 1))


def radio_patch_out():
    return mix(0.25, (0, decay(band(noise(0.2), 600, 4000), 0.04), 0.8), (0.03, ring(520, METAL, 0.15, 0.03), 0.3))


def radio_other_room():
    """Heard down a wire: a door, steps that cross a room and stop, a chair, then a cord being plugged in."""
    def step(loud):
        return decay(band(noise(0.25), 90, 900), 0.09) * loud + mix(0.25, (0.07, decay(band(noise(0.1), 400, 2500), 0.03), 0.3 * loud))
    door = mix(1.6, *[(0.05 * i, decay(sine(330 + 14 * i, 0.09), 0.08), 0.1) for i in range(12)], (0.75, decay(band(noise(0.5), 60, 700), 0.16), 1.4))
    chair = decay(band(noise(0.5), 200, 1500), 0.3) * 0.5 + mix(0.5, (0.1, decay(sine(slide(420, 300, 0.3), 0.3), 0.2), 0.15))
    steps = [(2.4 + 0.72 * i + dice.uniform(-0.03, 0.03), step(1), 0.35 + 0.08 * i) for i in range(9)]
    x = mix(15.0, (0.4, door, 0.8), *steps, (9.8, chair, 0.9), (12.6, radio_patch_in(), 0.8))
    return room(x, 1.3, 0.5, 2500, tail=False) + band(noise(15.0), 100, 900) * 0.02


def loop_radio_drip():
    x = seamless(band(noise(5), 200, 1400) * 0.12)
    out = x
    for i in range(14):
        at = 0.1 + i * 0.27 + dice.uniform(0, 0.12)
        f = dice.uniform(700, 1300)
        out = out + mix(4.0, (at, decay(sine(slide(f, f * 1.7, 0.08), 0.08), 0.05), 0.35))
    return out


def radio_perk():
    """The last gasp of a coffee maker."""
    t = times(1.6)
    return shape(band(noise(1.6), 300, 2600) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * (9 * t - 2 * t * t)))), 0.05, 0.7)


def radio_pour():
    t = times(1.8)
    x = band(noise(1.8), 500, 3500) * 0.5 + 0.35 * sine(slide(420, 1050, 1.8), 1.8) * band(noise(1.8), None, 30) * 8
    return shape(x, 0.08, 0.2)


def radio_vend():
    """A coil turns, and something drops."""
    motor = shape(_hum(97, ((1, 1), (2, 0.6), (3, 0.5), (5, 0.3)), 1.5) * 0.4 + band(noise(1.5), 400, 2500) * 0.25, 0.04, 0.05)
    thump = decay(band(noise(0.4), 80, 1100), 0.12) + 0.5 * decay(sine(slide(140, 70, 0.4), 0.4), 0.15)
    return mix(2.6, (0, motor, 0.8), (1.62, thump, 1.6), (1.78, thump, 0.6), (1.62, ring(260, METAL, 0.4, 0.04), 0.3))


def radio_keypad():
    return shape(sine(1850, 0.07), 0.002, 0.02)


def loop_radio_locker():
    t = times(8)
    return (sine(98, 8) + 0.5 * sine(98.5, 8) + 0.3 * sine(147, 8)) * (0.75 + 0.25 * np.sin(2 * np.pi * t / 4)) + 0.2 * sine(294, 8) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 8)) ** 2


def radio_locker_knock():
    k = ring(150, METAL, 0.4, 0.04) + 1.2 * decay(band(noise(0.4), 80, 900), 0.06)
    return mix(1.4, (0, k, 1), (0.28, k, 0.8), (0.56, k, 0.9))


def radio_card():
    return decay(band(noise(0.12), 1500, 8000), 0.05)



# Drama studio

def _drama_rumble(seconds, low=40, high=260, wobble=5.0):
    """A sheet of thin steel, shaken: low noise that shudders, with a tinny edge."""
    t = times(seconds)
    shudder = 0.55 + 0.45 * np.sin(2 * np.pi * wobble * t + 1.6 * np.sin(2 * np.pi * 0.7 * t))
    sheet = band(noise(seconds), low, high) * 3.0 * shudder
    for pitch in (58, 83, 117, 171, 233, 311):
        sheet += sine(pitch * (1 + 0.012 * band(noise(seconds), high=9) * 30), seconds, dice.uniform(0, 6)) * 0.22 * shudder ** 2
    return sheet + band(noise(seconds), 900, 3800) * 0.16 * shudder ** 3


def radio_thunder_roll():
    x = _drama_rumble(4.6)
    t = times(4.6)
    swell = np.minimum(t / 0.35, 1) * np.exp(-np.maximum(t - 1.1, 0) * 1.05) * (1 + 0.5 * np.exp(-((t - 1.9) / 0.35) ** 2))
    return room(shape(x * swell, 0.02, 0.5), 1.8, 0.35, 1800)


def radio_thunder_crack():
    x = _drama_rumble(4.2, 45, 420, 8.0) * np.exp(-times(4.2) * 1.2)
    snap = decay(band(noise(0.5), 500, 6500), 0.28) * 1.6
    return room(mix(4.2, (0, snap, 1), (0.02, x, 1), (0.16, decay(band(noise(0.4), 300, 3000), 0.3), 0.8)), 1.8, 0.35, 2400)


def loop_radio_wind():
    n = 8.0
    t = times(n)
    x = band(noise(n), 180, 900) * 1.5
    for middle, wide, way in ((430, 90, 0.23), (690, 120, 0.41), (1040, 130, 0.31)):
        tone = band(noise(n), middle - wide, middle + wide)
        x += tone * (0.9 + 0.8 * np.sin(2 * np.pi * way * t + middle))
    slats = 0.84 + 0.16 * np.sin(2 * np.pi * 9 * t)
    return seamless(x * slats, 1.0)


def _drama_squeak(length, start, end, rough=0.5):
    """Stick and slip: a hinge that has not been oiled on purpose."""
    n = int(length * RATE)
    rate = slide(start, end, length) * (1 + 0.16 * band(noise(length), high=5) * 40)
    phase = np.cumsum(np.clip(rate, 12, 400)) / RATE
    ticks = np.diff(np.floor(phase), prepend=0) * dice.uniform(1 - rough, 1, n)
    x = silence(length)
    for pitch, loud, fade in ((620, 1, 0.012), (1130, 0.8, 0.009), (1870, 0.55, 0.006), (2950, 0.3, 0.004)):
        kernel = decay(sine(pitch, 0.05), fade * 4.6)
        x += fftconvolve(ticks, kernel)[:n] * loud
    return x


def radio_hinge_creak():
    low = shape(_drama_squeak(1.0, 34, 74), 0.08, 0.1)
    high = shape(_drama_squeak(0.75, 95, 58), 0.05, 0.2)
    return room(mix(2.0, (0, low, 1), (1.08, high, 0.8)), 0.5, 0.22)


def _drama_thump(pitch, loud=1.0, seconds=0.3):
    wood = ring(pitch, WOOD, seconds) + decay(band(noise(seconds), 80, 900), 0.05) * 1.1
    return (wood + decay(sine(slide(pitch * 0.8, pitch * 0.45, seconds), seconds), 0.16)) * loud


def radio_door_knock():
    return room(mix(1.0, (0, _drama_thump(190, 0.8), 1), (0.24, _drama_thump(200), 1), (0.5, _drama_thump(184), 1.1)), 0.5, 0.25)


def radio_door_slam():
    body = _drama_thump(88, 1.5, 0.6) + decay(band(noise(0.6), 50, 1500), 0.16) * 1.6
    return room(mix(1.2, (0, body, 1), (0.018, ring(410, METAL, 0.3), 0.18), (0.07, _drama_thump(150, 0.4), 0.6), (0.13, ring(620, METAL, 0.2), 0.1)), 1.2, 0.35, 2500)


def radio_bolt():
    scrape = shape(band(noise(0.16), 1200, 5200) * slide(0.3, 1, 0.16), 0.01, 0.02)
    return mix(0.5, (0, scrape, 0.5), (0.16, ring(780, METAL, 0.25), 0.7), (0.165, _drama_thump(320, 0.6), 0.7))


def radio_rattle():
    return room(mix(0.8, *[(at, _drama_thump(260 + 30 * i, 0.5, 0.15) + ring(900 + 90 * i, METAL, 0.15) * 0.35, 1) for i, at in enumerate((0, 0.09, 0.19, 0.31, 0.4))]), 0.4, 0.15)


def radio_hoof():
    shell = ring(540, [(1, 1, 0.07), (1.62, 0.6, 0.045), (2.9, 0.25, 0.02)], 0.2)
    grit = decay(band(noise(0.14), 1500, 7000), 0.05) * 0.35
    return shell + mix(0.2, (0.006, grit, 1))


def radio_step_wood():
    return room(mix(0.45, (0, _drama_thump(130, 0.9), 1), (0.075, _drama_thump(210, 0.5), 0.8), (0.1, _drama_squeak(0.1, 80, 60), 0.05)), 0.4, 0.2)


def _drama_gravel(seconds, stones):
    parts = []
    for _ in range(stones):
        at = abs(dice.normal(0.3, 0.17)) * seconds
        parts.append((at, decay(band(noise(0.03), dice.uniform(900, 2200), dice.uniform(3500, 8500)), dice.uniform(0.006, 0.02)), dice.uniform(0.15, 0.8)))
    return mix(seconds, *parts)


def radio_step_gravel():
    return _drama_gravel(0.42, 80) + shape(band(noise(0.42), 700, 3500) * np.exp(-((times(0.42) - 0.12) / 0.07) ** 2), 0.01, 0.1) * 0.35


def radio_step_metal():
    deck = ring(196, [(1, 1, 0.5), (2.76, 0.6, 0.35), (4.1, 0.4, 0.2), (5.4, 0.3, 0.2), (8.9, 0.15, 0.1)], 0.7, 0.01)
    return room(mix(0.7, (0, deck, 0.5), (0, _drama_thump(120, 0.8), 0.7), (0.08, ring(300, METAL, 0.3), 0.25)), 0.7, 0.25)


def _drama_beads(seconds, rate):
    """Shot rolling over a drum skin. `rate` is how many land each second, over time."""
    n = int(seconds * RATE)
    hits = (dice.random(n) < np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(rate)), rate) / RATE) * dice.uniform(0.2, 1, n)
    skin = decay(sine(330, 0.04), 0.02) + decay(band(noise(0.04), 1800, 7500), 0.008) * 1.6
    return fftconvolve(hits, skin)[:n]


def radio_rain_drum():
    x = _drama_beads(4.6, [200, 1500, 2200, 1900, 2100, 1500, 700, 60]) + band(noise(4.6), 2500, 8000) * 0.12
    return shape(x, 0.3, 0.9)


def radio_surf():
    t = times(5.4)
    wash = np.exp(-((t - 1.3) / 0.75) ** 2) + 0.75 * np.exp(-((t - 3.6) / 0.85) ** 2)
    x = _drama_beads(5.4, [100, 1700, 3400, 1200, 700, 2300, 2900, 900, 60]) * 0.45 + band(noise(5.4), 250, 2600) * wash * 1.2
    return shape(x * (0.3 + wash), 0.3, 0.8)


def radio_crash_box():
    parts = [(0, _drama_thump(105, 1.4, 0.5), 1.0), (0, decay(band(noise(0.7), 600, 8000), 0.25), 0.9)]
    for _ in range(46):
        at = dice.exponential(0.3)
        kind = GLASS if dice.random() < 0.6 else METAL
        parts.append((at, ring(dice.uniform(900, 5200), kind, 0.35), dice.uniform(0.1, 0.55) * np.exp(-at)))
    parts += [(1.25 + i * 0.09 * 0.86 ** i, ring(1450, METAL, 0.3), 0.22 * 0.88 ** i) for i in range(10)] # A lid, settling.
    return room(mix(2.4, *parts), 0.9, 0.25, 6000)


def radio_phone_bell():
    parts = []
    for start in (0, 1.35):
        for i in range(20):
            pitch = 1180 if i % 2 else 1420
            parts.append((start + i * 0.043, ring(pitch, [(1, 1, 0.5), (2.71, 0.5, 0.3), (5.2, 0.25, 0.12)], 0.7), 0.4))
    return room(mix(3.0, *parts), 0.5, 0.2)


def radio_heartbeat():
    def beat(loud, pitch):
        return (decay(sine(slide(pitch, pitch * 0.55, 0.3, 0.5), 0.3), 0.2, 0.006) + decay(band(noise(0.3), 40, 220), 0.1) * 0.8) * loud
    return room(mix(0.75, (0, beat(1, 78), 1), (0.24, beat(0.75, 66), 1)), 0.6, 0.2, 500)


def radio_bell_tree():
    parts = [(i * 0.052, ring(1250 * 1.062 ** i, [(1, 1, 1.4), (2.4, 0.4, 0.7), (4.3, 0.2, 0.3)], 1.6), 0.35 + 0.01 * i) for i in range(24)]
    return room(mix(3.0, *parts), 1.2, 0.3, 9000)


def radio_ship_bell():
    x = ring(640, [(0.5, 0.25, 3.2), (1, 1, 2.8), (1.183, 0.5, 2.0), (1.506, 0.35, 1.4), (2, 0.6, 1.5), (2.52, 0.3, 0.8), (3.01, 0.3, 0.6), (4.1, 0.2, 0.3)], 3.2)
    x += mix(3.2, (0, decay(band(noise(0.05), 1500, 6000), 0.02), 0.6))
    return room(x * (1 + 0.12 * np.sin(2 * np.pi * 2.1 * times(3.2))), 1.4, 0.25)


def radio_glass_pour():
    n = 2.3
    x = band(noise(n), 900, 6000) * 0.16
    parts = []
    for i in range(130):
        at = dice.uniform(0.05, n - 0.25)
        pitch = 480 + 850 * (at / n) ** 1.3 + dice.uniform(-90, 160)
        parts.append((at, decay(sine(slide(pitch, pitch * 1.28, 0.06), 0.06), 0.045), dice.uniform(0.15, 0.6)))
    return shape(x + mix(n, *parts), 0.05, 0.25)


def loop_radio_lift_motor():
    n = 6.0
    t = times(n)
    wow = 1 + 0.004 * np.sin(2 * np.pi * 0.5 * t)
    x = sum(np.sin(2 * np.pi * np.cumsum(46.0 * k * wow) / RATE + k) / k ** 0.9 for k in (1, 2, 3, 4, 6, 9))
    x += band(noise(n), 60, 340) * 1.4 * (0.8 + 0.2 * np.sin(2 * np.pi * 11 * t))
    x += np.sin(2 * np.pi * np.cumsum(690 * wow) / RATE) * 0.05
    return seamless(x, 1.0)


def radio_lift_gate():
    parts = []
    for i in range(17):
        parts.append((0.045 * i + dice.uniform(0, 0.012), ring(dice.uniform(700, 1500), METAL, 0.16), dice.uniform(0.2, 0.45)))
    scrape = shape(band(noise(0.8), 700, 4200), 0.05, 0.05) * 0.18
    return room(mix(1.3, (0, scrape, 1), *parts, (0.82, ring(330, METAL, 0.45), 0.9), (0.82, _drama_thump(170, 0.8), 0.7)), 0.7, 0.22)


def radio_drapes():
    cloth = shape(band(noise(1.9), 250, 2600) * (0.6 + 0.4 * np.sin(2 * np.pi * 2.6 * times(1.9))), 0.25, 0.5) * 0.5
    rings = [(0.08 + 0.062 * i + dice.uniform(0, 0.02), ring(dice.uniform(2300, 3500), METAL, 0.12), 0.1) for i in range(25)]
    return mix(1.9, (0, cloth, 1), *rings)


def _drama_claps(seconds, people, fade_in=0.5, fade_out=1.6):
    n = int(seconds * RATE)
    out = silence(seconds)
    for _ in range(people):
        pace, at = dice.uniform(0.2, 0.31), dice.uniform(0, 0.8)
        palm = dice.uniform(800, 1700)
        near = dice.uniform(0.35, 1)
        stop = seconds - dice.uniform(0.2, fade_out)
        while at < stop:
            clap = decay(band(noise(0.06), palm * 0.7, palm * 2.3), dice.uniform(0.018, 0.035), 0.001)
            i = int(at * RATE)
            m = min(len(clap), n - i)
            if m > 0:
                out[i:i + m] += clap[:m] * near * dice.uniform(0.6, 1)
            at += pace * dice.uniform(0.88, 1.12)
    return shape(out, fade_in, 0.6)


def radio_applause():
    return room(_drama_claps(7.0, 24, 0.7, 2.6), 0.9, 0.35, 5000)


def radio_applause_polite():
    return room(_drama_claps(3.2, 7, 0.2, 1.5), 0.8, 0.35, 5000)


def radio_applause_one():
    claps = [(at, decay(band(noise(0.08), 700, 2600), 0.035, 0.001), loud) for at, loud in ((0.1, 1), (0.62, 0.9), (1.15, 0.7), (1.75, 0.35))]
    return room(mix(2.3, *claps), 1.0, 0.45, 4000)


def radio_seat():
    return room(mix(0.6, (0, _drama_squeak(0.2, 70, 110), 0.12), (0.2, _drama_thump(115, 1.0), 1), (0.27, _drama_thump(150, 0.4), 0.7)), 0.5, 0.25)


def radio_ribbon_tap():
    tap = decay(band(noise(0.16), 60, 700), 0.05) + decay(sine(slide(150, 70, 0.16), 0.16), 0.09)
    return band(mix(0.7, (0, tap, 1), (0.21, tap, 0.8)), 70, 3500)


def _drama_theater_organ(note, seconds, loud):
    f, t = hertz(note), times(seconds + 0.12)
    shake = 0.006 * np.sin(2 * np.pi * 6.1 * t)
    x = 0
    for k, w in ((0.5, 0.5), (1, 1), (2, 0.65), (3, 0.34), (4, 0.4), (5, 0.12), (6, 0.16), (8, 0.18)):
        if f * k < 7000:
            x = x + np.sin(2 * np.pi * f * k * t + k * shake * 14 + k) * w
    return shape(x * (1 + 0.14 * np.sin(2 * np.pi * 6.1 * t)) * loud * 0.3, 0.025, 0.12)


def _drama_organ_piece(chords, tempo, tail=1.6):
    """Chords are (beat, notes, beats long, loudness)."""
    beat = 60.0 / tempo
    parts = [(at * beat, _drama_theater_organ(note, long * beat, loud), 1) for at, notes, long, loud in chords for note in notes]
    return room(mix(max(c[0] + c[2] for c in chords) * beat + 0.2, *parts), tail, 0.4, 5000)


def radio_organ_elevator():
    rise = [(i * 0.5, [48 + n, 60 + n], 0.48, 0.5) for i, n in enumerate((0, 3, 6, 9, 12, 15))]
    return _drama_organ_piece(rise + [(3, [36, 48, 63, 66, 69, 72], 2.6, 0.8), (5.8, [35, 47, 62, 65, 68, 71], 3, 0.55)], 96)


def radio_organ_halloway():
    tune = [(0, 67, .5), (.5, 71, .5), (1, 74, .5), (1.5, 71, .5), (2, 79, 1), (3, 76, .5), (3.5, 74, .5), (4, 72, .5), (4.5, 69, .5), (5, 71, .5), (5.5, 66, .5), (6, 67, 1.6)]
    under = [(b, n, .4, .4) for b, n in ((0, [43]), (1, [59, 62]), (2, [43]), (3, [59, 62]), (4, [45]), (5, [54, 60]), (6, [43, 59, 62]), (7, [43, 55]))]
    return _drama_organ_piece([(b, [n, n + 12], l * 0.8, 0.45) for b, n, l in tune] + under, 132)


def radio_organ_sea():
    return _drama_organ_piece([(0, [38, 50, 57, 62, 65], 3, 0.6), (3, [36, 48, 55, 64, 67], 1.5, 0.6), (4.5, [34, 46, 58, 62, 65], 1.5, 0.65), (6, [33, 45, 57, 61, 64, 69], 3.2, 0.7)], 76)


def radio_organ_end():
    return _drama_organ_piece([(0, [41, 53, 60, 65, 69], 1, 0.6), (1, [43, 55, 59, 65, 71], 1, 0.65), (2, [36, 48, 60, 64, 67, 72], 3.4, 0.8)], 92)


def radio_sting_shock():
    return _drama_organ_piece([(0, [36, 42, 48, 54, 60, 63, 66, 69, 72], 2.2, 0.8)], 80)


def radio_sting_suspense():
    return _drama_organ_piece([(i * 0.5, [48, 49 + i % 2, 60 + i // 2], 0.5, 0.3 + 0.06 * i) for i in range(8)], 120)


def radio_sting_tender():
    return _drama_organ_piece([(0, [48, 64, 67, 72], 1, 0.4), (1, [47, 62, 67, 74], 1, 0.42), (2, [45, 60, 64, 76], 1, 0.45), (3, [41, 57, 65, 72], 1.4, 0.4), (4.4, [48, 60, 64, 71], 1.8, 0.38)], 74)


def radio_sting_comic():
    return _drama_organ_piece([(0, [72], .4, .5), (.5, [71], .4, .5), (1, [70], .4, .5), (1.5, [69], .7, .5), (2.6, [43, 55], .4, .6), (3.2, [48, 60, 64, 67], .5, .7)], 150, 0.8)


# Live room and lobby

def loop_radio_theremin():
    # 200 samples to a cycle, so every partial meets itself at the seam. A hair
    # of a second voice makes one slow beat for each turn of the loop.
    f, seconds = RATE / 200, 4.0
    x = sine(f, seconds) + 0.35 * sine(f + 0.25, seconds, 1.0)
    for ratio, loud in ((2, 0.26), (3, 0.12), (4, 0.045), (5, 0.02)):
        x = x + sine(f * ratio, seconds, ratio * 0.7) * loud
    return np.tanh(x * 0.8)


def _vibe(note):
    f = hertz(note)
    t = times(4.2)
    long = 3.0 - (note - 53) * 0.045
    x = np.sin(2 * np.pi * f * t) * np.exp(-t / long * 3.6)
    x += 0.22 * np.sin(2 * np.pi * f * 4.0 * t + 0.4) * np.exp(-t * 5)
    x += 0.07 * np.sin(2 * np.pi * f * 10.2 * t) * np.exp(-t * 26)
    felt = decay(band(noise(0.05), 300, 1500), 0.03) * 0.12
    x[:len(felt)] += felt
    return shape(x, 0.0015, 0.5)


def radio_vibe_53(): return _vibe(53)
def radio_vibe_59(): return _vibe(59)
def radio_vibe_65(): return _vibe(65)
def radio_vibe_71(): return _vibe(71)
def radio_vibe_77(): return _vibe(77)
def radio_vibe_83(): return _vibe(83)
def radio_vibe_89(): return _vibe(89)


def _double_bass(note):
    # A plucked gut string, the wooden body it sits on and the finger leaving it.
    seconds, f = 2.6, hertz(note)
    period = int(round(RATE / f))
    burst = np.zeros(int(seconds * RATE))
    push = band(dice.uniform(-1, 1, period * 3), None, 900)[period:period * 2]
    burst[:period] = push - np.mean(push)
    a = np.zeros(period + 2)
    a[0], a[period], a[period + 1] = 1, -0.4972, -0.4972
    string = lfilter([1], a, burst)
    string /= np.max(np.abs(string)) + 1e-9
    t = times(seconds)
    bloom = np.sin(2 * np.pi * f * t) * np.exp(-t * 1.9) * np.minimum(t / 0.018, 1) * 0.9
    second = np.sin(4 * np.pi * f * t + 0.5) * np.exp(-t * 3.2) * 0.45
    growl = np.sin(6 * np.pi * f * t) * np.exp(-t * 5) * 0.2
    knock = decay(band(noise(0.06), 90, 700), 0.04) * 0.5
    x = string * 0.55 + bloom + second + growl
    x[:len(knock)] += knock
    return shape(band(x, 32, 3200), 0.002, 0.4)


def radio_bass_28(): return _double_bass(28)
def radio_bass_33(): return _double_bass(33)
def radio_bass_38(): return _double_bass(38)
def radio_bass_43(): return _double_bass(43)
def radio_bass_48(): return _double_bass(48)


def radio_drum_kick():
    x = decay(sine(slide(98, 48, 0.5, 0.25), 0.5), 0.36, 0.003)
    felt = decay(band(noise(0.04), 200, 1800), 0.018) * 0.35
    x[:len(felt)] += felt
    return room(x, 0.3, 0.12, 1500)


def radio_drum_snare():
    # Wire brushes on a coated head.
    x = decay(band(noise(0.35), 1100, 8500), 0.17, 0.004) * 0.8
    x += decay(sine(slide(205, 180, 0.35), 0.35), 0.09) * 0.45
    x += decay(band(noise(0.35), 2500, 6000), 0.3, 0.004) * 0.18
    return room(x, 0.35, 0.18, 5000)


def radio_drum_sweep():
    x = band(noise(0.5), 1800, 7500)
    swell = np.sin(np.linspace(0, np.pi, len(x))) ** 1.4
    return room(x * swell, 0.3, 0.15, 5000)


def _cymbal(seconds, fade, low, partials=26):
    x = band(noise(seconds), low, 14000)
    x = decay(x, fade) * 0.4
    for i in range(partials):
        f = low * (1 + 2.6 * dice.uniform()) * 1.05
        x += decay(sine(f, seconds, dice.uniform(0, 6)), fade * dice.uniform(0.4, 1.1)) * 0.07
    return x


def radio_drum_hat(): return _cymbal(0.16, 0.07, 6500)
def radio_drum_foot(): return _cymbal(0.2, 0.09, 4200) * 0.8


def radio_drum_open():
    return shape(_cymbal(0.9, 0.7, 5600), 0.002, 0.2)


def radio_drum_ride():
    x = _cymbal(2.4, 2.0, 3300, 34) * 0.55
    ping = ring(3050, [(1, 0.5, 0.5), (1.34, 0.4, 0.4), (1.71, 0.3, 0.3)], 2.4)
    return shape(x + ping * 0.8, 0.001, 0.5)


def radio_drum_crash():
    x = _cymbal(3.2, 2.6, 2100, 44)
    return shape(x * np.minimum(times(3.2) / 0.012, 1), 0.001, 0.8)


def radio_drum_tom():
    x = decay(sine(slide(158, 128, 0.7, 0.4), 0.7), 0.5, 0.003)
    x += decay(sine(slide(262, 222, 0.7, 0.4), 0.7), 0.24, 0.003) * 0.3
    tap = decay(band(noise(0.05), 600, 4500), 0.03) * 0.3
    x[:len(tap)] += tap
    return room(x, 0.35, 0.15, 2500)


def loop_radio_brushes():
    # Two bars at 96: brushes stirring, a hat on two and four, a ride that swings.
    beat = 60 / 96
    total = beat * 8
    hat, ride, tap = radio_drum_foot(), radio_drum_ride()[:int(1.4 * RATE)], radio_drum_snare()
    low = radio_drum_kick()
    parts = []
    for i in range(8):
        parts.append((i * beat, ride, 0.16 if i % 2 else 0.12))
        if i % 2:
            parts.append(((i + 0.66) * beat, ride, 0.08))
            parts.append((i * beat, hat, 0.3))
            parts.append((i * beat, tap, 0.3))
        if i % 4 == 0:
            parts.append((i * beat, low, 0.32))
        sweep = band(noise(beat * 1.05), 1800, 7000)
        parts.append((i * beat, sweep * np.sin(np.linspace(0, np.pi, len(sweep))) ** 1.2, 0.09 if i % 2 else 0.13))
    parts.append((6.66 * beat, tap, 0.14))
    doubled = mix(total * 2, *parts, *[(start + total, x, loud) for start, x, loud in parts])
    return doubled[int(total * RATE):]


def loop_radio_amp():
    x = sine(60, 4) * 0.5 + sine(120, 4, 1) + sine(180, 4) * 0.35 + sine(240, 4, 2) * 0.3 + sine(360, 4) * 0.12
    return x + seamless(band(noise(5), 400, 5000), 1.0) * 0.1


def radio_tape_clunk():
    return mix(0.45, (0, ring(310, METAL, 0.3), 0.5), (0, ring(150, WOOD, 0.2), 1), (0.07, ring(420, WOOD, 0.2), 0.5), (0.02, band(noise(0.03), 800, 5000), 0.3))


def loop_radio_reels():
    x = seamless(band(noise(5), 200, 1400), 1.0) * 0.25
    t = times(4)
    return x * (1 + 0.3 * np.sin(2 * np.pi * 1.5 * t)) + sine(50, 4) * 0.1 + sine(100, 4) * 0.05


def radio_mic_tap():
    return room(mix(0.4, (0, decay(sine(slide(130, 70, 0.2, 0.5), 0.2), 0.1), 1), (0, decay(band(noise(0.1), 200, 2500), 0.03), 0.5)), 0.5, 0.2, 2500)


def radio_curtain():
    x = band(noise(1.1), 500, 4500) * np.sin(np.linspace(0, np.pi, int(1.1 * RATE))) * 0.35
    rings = [(0.08 + i * 0.07 + dice.uniform(0, 0.02), ring(2300 + 300 * dice.uniform(), GLASS, 0.12), 0.1) for i in range(12)]
    return mix(1.2, (0, x, 1), *rings)


def radio_wheel_tick():
    return mix(0.08, (0, ring(900, WOOD, 0.08), 1), (0, decay(band(noise(0.02), 1500, 6000), 0.01), 0.4))


def radio_tote():
    # Split-flap digits rolling over by one.
    return mix(0.5, *[(i * 0.045 + dice.uniform(0, 0.01), ring(700 + 120 * (i % 3), WOOD, 0.1), 0.7 if i < 4 else 1) for i in range(6)])


def radio_drip():
    f = slide(900, 1700, 0.09, 1.5)
    return room(decay(sine(f, 0.09), 0.06, 0.004), 0.5, 0.3, 5000)


def radio_pen():
    out = silence(1.1)
    for start, long in ((0, 0.16), (0.2, 0.1), (0.34, 0.2), (0.58, 0.12), (0.74, 0.28)):
        x = band(noise(long), 2200, 7500) * np.abs(sine(11, long, 0.4)) ** 0.5
        out = out + mix(1.1, (start, shape(x, 0.01, 0.03), dice.uniform(0.6, 1)))
    return out


def radio_desk_ring():
    # An old bell telephone, two rings.
    t = times(3.4)
    on = ((t % 1.7) < 0.95).astype(float)
    on = np.convolve(on, np.ones(400) / 400, "same")
    strikes = 0.55 + 0.45 * np.abs(np.sin(2 * np.pi * 10 * t))
    x = sum(np.sin(2 * np.pi * f * t + i) * w for i, (f, w) in enumerate(((1130, 1), (1410, 0.8), (2760, 0.3), (3480, 0.2))))
    return room(x * on * strikes, 0.5, 0.2)


def radio_handset():
    return mix(0.35, (0, ring(520, WOOD, 0.2), 1), (0.06, ring(340, WOOD, 0.2), 0.7), (0.05, ring(1900, GLASS, 0.2), 0.12))


def loop_radio_between():
    # What there is between two stations.
    hiss = seamless(band(noise(7), 500, 5200), 1.0)
    t = times(6)
    drift = 0.7 + 0.3 * np.sin(2 * np.pi * t / 6) * np.sin(2 * np.pi * t / 2)
    whistle = np.sin(2 * np.pi * 1150 * t + 260 * np.sin(2 * np.pi * t / 6)) * 0.05 * (1 + np.sin(2 * np.pi * t / 3))
    return hiss * drift * 0.5 + whistle


def loop_radio_applause():
    out = np.zeros(int(6 * RATE))
    for i in range(1500):
        clap = decay(band(noise(0.03), 700 + 900 * dice.uniform(), 3800), 0.02) * dice.uniform(0.2, 1)
        at = dice.integers(0, len(out))
        where = (np.arange(len(clap)) + at) % len(out)
        out[where] += clap
    return echo_loop(out, 1.0, 0.3)


def radio_umbrella():
    return mix(0.6, (0, band(noise(0.35), 150, 2500) * np.linspace(0.2, 1, int(0.35 * RATE)) ** 2, 0.6), (0.33, ring(170, WOOD, 0.2), 1), (0.34, band(noise(0.12), 300, 4000) * np.linspace(1, 0, int(0.12 * RATE)), 0.7))


QUIET = {}


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if name.startswith(("radio_", "loop_radio_")) and callable(made)]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7))
            print("made", name)


if __name__ == "__main__":
    main()
