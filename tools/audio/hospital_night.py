#!/usr/bin/env python3
"""Makes the sounds of the hospital's night room: tools/audio/hospital_night.py

It also writes the lullaby the loudspeakers play, art/voices/hospital_night/page_lullaby.ogg.
The tunes are Christian Petzold's Minuet in G and Johannes Brahms' Lullaby, both long out of copyright.
"""
import subprocess
import tempfile

import soundfile

from synth import *

PHONE = "highpass=f=350,lowpass=f=3000,acompressor=threshold=-20dB:ratio=6"


def music_box(note, seconds, loud):
    f, t = hertz(note), times(max(seconds, .4) + 1.4)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 2.4) + .35 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 7) + .15 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 14)
    return shape(x * loud, .001, .5)


# Quarter notes from C5, in 3/4 time: [half steps above C, beats].
LULLABY = [(4, .5), (4, .5), (7, 1.5), (4, .5), (4, 1), (7, 2), (4, .5), (7, .5), (12, 1), (11, 1.5), (9, .5), (9, 1), (7, 1), (2, .5), (4, .5), (5, 1), (2, 1), (2, .5), (4, .5),
           (5, 2), (2, .5), (5, .5), (11, .5), (9, .5), (7, 1), (11, 1), (12, 2), (0, .5), (0, .5), (12, 2), (9, .5), (5, .5), (7, 2), (4, .5), (0, .5), (5, 1), (7, 1), (9, 1), (7, 2), (0, .5), (0, .5),
           (12, 2), (9, .5), (5, .5), (7, 2), (4, .5), (0, .5), (5, 1), (4, 1), (2, 1), (0, 2)]
CHORDS = [(0, 4, 7), (0, 4, 7), (5, 9, 12), (0, 4, 7), (7, 11, 14), (7, 11, 14), (7, 11, 14), (0, 4, 7), (5, 9, 12), (0, 4, 7), (5, 9, 12), (0, 4, 7), (5, 9, 12), (0, 4, 7), (7, 11, 14), (0, 4, 7)]


def lullaby(tempo, bars=16):
    notes, at = [], 2.0
    for half, long in LULLABY:
        notes.append((at, 72 + half, long, .5))
        at += long
    for bar in range(16):
        chord = CHORDS[bar]
        for beat, tone in enumerate(chord):
            notes.append((3 + bar * 3 + beat, 60 + tone, 1, .2))
    return play(music_box, [n for n in notes if n[0] < 3 + bars * 3], tempo, 3 + bars * 3 + 1)


def loop_hospital_night_lullaby():
    return room(lullaby(76), 1.2, .2, 5000, tail=False)


def hospital_night_piano():
    tune = [(74, 1), (67, .5), (69, .5), (71, .5), (72, .5), (74, 1), (67, 1), (67, 1), (76, 1), (72, .5), (74, .5), (76, .5), (78, .5), (79, 1), (67, 1), (67, 1),
            (72, 1), (74, .5), (72, .5), (71, .5), (69, .5), (71, 1), (72, .5), (71, .5), (69, .5), (67, .5), (None, 2.2), (69, 1), (66, 1), (67, 2.5)]
    notes, at = [], 0
    for note, long in tune:
        if note:
            notes.append((at, note, long * .9, .6))
        at += long
    for i, low in enumerate((55, 59, 60, 59, 57, 55)):
        notes.append((i * 3, low, 2.6, .4))
    notes += [(20.2, 50, 1, .4), (22.2, 43, 2.5, .4)]
    return play(piano, notes, 132, at + 1)


def hospital_night_whistle():
    t = times(1.9)
    x = sum(np.sin(2 * np.pi * f * t + .3 * np.sin(2 * np.pi * 6 * t)) for f in (392, 466, 587)) + band(noise(1.9), 900, 5000) * 1.2
    return shape(x, .12, .5)


def loop_hospital_night_percolator():
    placed, at = [(0, band(noise(6), 150, 600) * .12, 1)], .1
    while at < 5.6:
        pitch = dice.uniform(260, 420)
        blup = decay(sine(slide(pitch, pitch * dice.uniform(1.6, 2.3), .09, .7), .09), .07, .006)
        placed.append((at, blup, dice.uniform(.3, .7)))
        if dice.random() < .5:
            placed.append((at + .04, decay(band(noise(.05), 1500, 5000), .03), .12))
        at += dice.choice([.13, .19, .32, .55])
    return seamless(mix(6, *placed), .4)


def hospital_night_buzz():
    t = times(.55)
    return shape(np.sign(np.sin(2 * np.pi * 118 * t)) * .5 + np.sin(2 * np.pi * 236 * t), .01, .08)


def hospital_night_tick():
    return mix(.5, (0, ring(880, WOOD, .3), .6), (0, decay(band(noise(.04), 1200, 5000), .02), .5), (.02, ring(2300, METAL, .3), .06))


def hospital_night_key():
    return mix(.16, (0, decay(band(noise(.05), 900, 4500), .02), .8), (.045, ring(620, WOOD, .1), .5), (.05, decay(band(noise(.04), 2000, 7000), .012), .5))


def hospital_night_bell():
    return ring(1568, BELL, 1.4)


def hospital_night_alarm():
    x = [(i * .055, ring(2093 if i % 2 else 2217, METAL, .12), .6) for i in range(34)]
    return shape(mix(2.1, *x), .005, .2)


def hospital_night_wind():
    return mix(1.0, *[(i * .11, mix(.09, (0, decay(band(noise(.05), 1500, 6000), .02), .8), (.01, ring(1500, METAL, .07), .3)), dice.uniform(.7, 1)) for i in range(8)])


def hospital_night_squeak():
    parts = [(i * .17, decay(sine(slide(1700, 2500, .08, .6), .08), .07, .008), .5) for i in range(7)]
    return mix(1.4, *parts, (0, decay(band(noise(1.3), 2500, 7000), 1.2) * (np.sin(2 * np.pi * 22 * times(1.3)) > 0), .12))


def hospital_night_pop():
    return mix(.5, (0, decay(band(noise(.1), 400, 2500), .03), .9), (.005, ring(410, METAL, .4), .6), (.09, decay(band(noise(.06), 300, 1500), .03), .4))


for make in (loop_hospital_night_lullaby, hospital_night_whistle, loop_hospital_night_percolator, hospital_night_buzz, hospital_night_tick, hospital_night_key, hospital_night_bell, hospital_night_alarm,
             hospital_night_wind, hospital_night_squeak, hospital_night_pop, hospital_night_piano):
    save(make.__name__, make(), .5, filters=PHONE if make in (hospital_night_piano, hospital_night_whistle) else "anull")

over = OUT.parent / "voices" / "hospital_night" / "page_lullaby.ogg"
over.parent.mkdir(parents=True, exist_ok=True)
with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
    x = shape(lullaby(84, bars=8), .01, 1.0)
    soundfile.write(raw.name, x / np.max(np.abs(x)) * .6, RATE)
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", raw.name, "-af", "highpass=f=300,lowpass=f=4500,aecho=0.8:0.6:45|110:0.25|0.15,loudnorm=I=-20:TP=-2", "-ar", "24000", "-c:a", "libvorbis", "-q:a", "1", str(over)], check=True)
