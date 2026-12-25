#!/usr/bin/env python3
"""The cathedral's choir: 23 singers in four parts, made from their formants.

  python3 tools/audio/cathedral_choir.py [music] [things]

The music is in cathedral_choir_music.abc. Every note of every part is sung on its own, by each singer
apart: they come from the note and the vowel before it, each a little early or late, with their own
vibrato, throat and idea of the pitch. The game puts the notes together at the pace the player beats
(game/props/cathedral/choir_singers.gd), so a part's file is not a tune but a shelf of notes. Each is
NOTE seconds long and can be held by going from HOLD_AT back to a place of its own, where the voices
happen to stand together the same way. After the notes come the ends
of the lines, which finish the word, the last of them with the sound of the building.

It writes art/sounds/cathedral_choir_<piece>_<part>.ogg, where each note is to
data/cathedral/choir_pieces.json, and with `things` the sounds of the choir's furniture.
"""
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import soundfile
from scipy.ndimage import gaussian_filter1d
from scipy.signal import fftconvolve

import synth

ROOT = Path(__file__).resolve().parents[2]
RATE = 32000
STEP = 160 # Samples from one setting of the throat to the next: 5 ms.
NOTE, HOLD_AT, FADE = 1.3, 1.08, 0.18 # Seconds. The fade is how long the game takes over a jump back.
RELEASE, TAIL = 0.6, 4.6 # The end of a line, and of the piece.
PARTS = ["treble", "alto", "tenor", "bass"]

# Hertz, decibels and bandwidth of each formant, for each voice. After the tables in the Csound manual.
VOWELS = {
    "treble": {"a": ((800, 1150, 2900, 3900, 4950), (0, -6, -32, -20, -50), (80, 90, 120, 130, 140)), "e": ((420, 2000, 2800, 3600, 4950), (0, -18, -18, -40, -56), (60, 100, 120, 150, 200)),
        "i": ((300, 2140, 2950, 3900, 4950), (0, -14, -26, -26, -44), (60, 90, 100, 120, 120)), "o": ((450, 800, 2830, 3800, 4950), (0, -11, -22, -22, -50), (70, 80, 100, 130, 135)), "u": ((325, 700, 2700, 3800, 4950), (0, -16, -35, -40, -60), (50, 60, 170, 180, 200))},
    "alto": {"a": ((800, 1150, 2800, 3500, 4950), (0, -4, -20, -36, -60), (80, 90, 120, 130, 140)), "e": ((420, 1600, 2700, 3300, 4950), (0, -20, -28, -35, -60), (60, 80, 120, 150, 200)),
        "i": ((350, 1700, 2700, 3700, 4950), (0, -20, -30, -36, -60), (50, 100, 120, 150, 200)), "o": ((450, 800, 2830, 3500, 4950), (0, -9, -16, -28, -55), (70, 80, 100, 130, 135)), "u": ((325, 700, 2530, 3500, 4950), (0, -12, -30, -40, -64), (50, 60, 170, 180, 200))},
    "tenor": {"a": ((650, 1080, 2650, 2900, 3250), (0, -6, -9, -10, -22), (80, 90, 120, 130, 140)), "e": ((400, 1700, 2600, 3200, 3580), (0, -14, -14, -16, -20), (70, 80, 100, 120, 120)),
        "i": ((290, 1870, 2800, 3250, 3540), (0, -15, -18, -20, -30), (40, 90, 100, 120, 120)), "o": ((400, 800, 2600, 2800, 3000), (0, -10, -14, -14, -26), (40, 80, 100, 120, 120)), "u": ((350, 600, 2700, 2900, 3300), (0, -20, -19, -17, -26), (40, 60, 100, 120, 120))},
    "bass": {"a": ((600, 1040, 2250, 2450, 2750), (0, -7, -11, -11, -20), (60, 70, 110, 120, 130)), "e": ((400, 1620, 2400, 2800, 3100), (0, -12, -11, -13, -18), (40, 80, 100, 120, 120)),
        "i": ((250, 1750, 2600, 3050, 3340), (0, -26, -18, -22, -28), (60, 90, 100, 120, 120)), "o": ((400, 750, 2400, 2600, 2900), (0, -11, -21, -20, -40), (40, 80, 100, 120, 120)), "u": ((350, 600, 2400, 2675, 2950), (0, -20, -32, -28, -36), (40, 80, 100, 120, 120))},
}
BLENDS = {"A": (("a", 0.6), ("o", 0.4)), "I": (("i", 0.6), ("e", 0.4)), "E": (("e", 0.65), ("a", 0.35)), "@": (("e", 0.35), ("a", 0.3), ("o", 0.35)), "U": (("u", 0.5), ("o", 0.5))}
NASAL = ((260, 1050, 2200, 2900, 3600), (0, -22, -26, -32, -40), (90, 160, 200, 250, 300))
LIQUID = ((360, 1150, 2500, 3100, 3700), (0, -14, -24, -28, -36), (80, 120, 160, 200, 250))
# Consonants: seconds, whose throat, how loud the voice is, how loud the breath is, and the breath's low and high ends.
CONSONANTS = {
    "m": (0.075, "nasal", 0.42, 0, 0, 0), "n": (0.065, "nasal", 0.45, 0, 0, 0), "N": (0.07, "nasal", 0.4, 0, 0, 0), "l": (0.06, "liquid", 0.5, 0, 0, 0), "r": (0.055, "liquid", 0.5, 0, 0, 0),
    "w": (0.06, "u", 0.5, 0, 0, 0), "y": (0.055, "i", 0.55, 0, 0, 0), "v": (0.055, "liquid", 0.3, 0.02, 2500, 7000), "D": (0.05, "liquid", 0.3, 0.015, 2500, 7000), "z": (0.065, "liquid", 0.22, 0.05, 4500, 11000),
    "b": (0.05, "nasal", 0.1, 0, 0, 0), "d": (0.05, "nasal", 0.1, 0.03, 3000, 7000), "g": (0.05, "nasal", 0.1, 0.02, 1200, 3000), "j": (0.07, "liquid", 0.12, 0.05, 2200, 6000),
    "p": (0.055, "", 0, 0.03, 600, 2500), "t": (0.05, "", 0, 0.07, 3500, 9000), "k": (0.055, "", 0, 0.05, 1400, 4000), "s": (0.085, "", 0, 0.10, 4800, 12000), "S": (0.09, "", 0, 0.10, 2200, 7000),
    "f": (0.075, "", 0, 0.05, 1800, 9000), "T": (0.07, "", 0, 0.035, 2500, 9000), "h": (0.06, "", 0.12, 0.05, 600, 3500),
}
# For each part: singers, cents of vibrato, cents apart, breath in the voice, how fast the higher harmonics fade
CHOIR = {"treble": (7, 9, 5, 0.030, 1.10), "alto": (5, 15, 6, 0.018, 1.05), "tenor": (5, 19, 6, 0.012, 0.95), "bass": (6, 17, 6, 0.012, 0.95)}

# How each syllable is sung: what comes before the vowel, the vowel, and what comes after. "_" stays on the last one.
SUNG = {
    "canon": """All=|A|l praise=pr|E|yz to=t|u| Thee=D|i| my=m|a|y God=g|A|d this=D|I|s night=n|a|yt For=f|A| all=|A|l the=D|@| bless-=bl|E|s ings=|I|Nz of=|A|v the=D|@| light=l|a|yt
        Keep=k|i|p me=m|i| O=|o|w keep=k|i|p me=m|i| King=k|I|N of=|A|v kings=k|I|Nz Be-=b|I| neath=n|i|T Thine=D|a|yn own=|o|wn al-=|A|l migh-=m|a|y ty=t|i| wings=w|I|Nz""",
    "song13": """Ho-=h|o|w ly=l|i| Ghost=g|o|wst with=w|I|D light=l|a|yt di-=d|I| vine=v|a|yn Shine=S|a|yn up-=|@|p on=|A|n this=D|I|s heart=h|a|t of=|A|v mine=m|a|yn
        Chase=tS|E|ys the=D|@| shades=S|E|ydz of=|A|v night=n|a|yt a-=|@| way=w|E|y Turn=t|@|n the=D|@| _ dark-=d|a|k ness=n|E|s in-=|I|n to=t|u| day=d|E|y""",
    "melita": """E-=|i| ter-=t|@| nal=n|@|l Fa-=f|a| ther=D|@| strong=str|A|N to=t|u| save=s|E|yv Whose=h|u|z arm=|a|m hath=h|a|T bound=b|a|wnd the=D|@| rest-=r|E|st less=l|E|s wave=w|E|yv
        Who=h|u| bidd’st=b|I|dst the=D|@| migh-=m|a|y ty=t|i| o-=|o|w cean=S|@|n deep=d|i|p Its=|I|ts own=|o|wn ap-=|@| point-=p|A|ynt ed=|I|d lim-=l|I|m its=|I|ts keep=k|i|p
        O=|o|w hear=h|I| us=|@|s when=w|E|n we=w|i| cry=kr|a|y to=t|u| Thee=D|i| For=f|A| those=D|o|wz in=|I|n per-=p|E| il=r|I|l on=|A|n the=D|@| sea=s|i|""",
    "conditor": """Cre-=kr|i| a-=|E|y tor=t|A| of=|A|v the=D|@| stars=st|a|z of=|A|v night=n|a|yt Thy=D|a|y peo-=p|i| ple’s=p|U|lz ev-=|E|v er-=|@| last-=l|a|st ing=|I|N light=l|a|yt
        Je-=dj|i| su=z|u| Re-=r|I| deem-=d|i|m er=|@| save=s|E|yv us=|@|s all=|A|l And=|a|nd hear=h|I| Thy=D|a|y ser-=s|@| vants=v|@|nts when=w|E|n they=D|E|y call=k|A|l""",
}
PIECES = {
    "canon": {"title": "Tallis’s Canon", "by": "Thomas Tallis, about 1567. Words by Thomas Ken", "pace": 66, "upbeat": 1, "ends": [8, 16, 24, 32],
        "lines": ["All praise to Thee, my God, this night,", "For all the blessings of the light!", "Keep me, O keep me, King of kings,", "Beneath Thine own almighty wings."]},
    "song13": {"title": "Song 13", "by": "Orlando Gibbons, 1623. Words by Andrew Reed", "pace": 60, "upbeat": 0, "ends": [8, 16, 24, 32],
        "lines": ["Holy Ghost, with light divine", "Shine upon this heart of mine;", "Chase the shades of night away,", "Turn the darkness into day."]},
    "melita": {"title": "Melita, for those at sea", "by": "John Bacchus Dykes, 1861. Words by William Whiting", "pace": 72, "upbeat": 1, "ends": [8, 16, 24, 32, 40, 48],
        "lines": ["Eternal Father, strong to save,", "Whose arm hath bound the restless wave,", "Who bidd’st the mighty ocean deep", "Its own appointed limits keep;", "Oh, hear us when we cry to Thee,", "For those in peril on the sea!"]},
    "conditor": {"title": "Conditor alme siderum", "by": "Sarum melody. Words of the 7th century, translated by J. M. Neale", "pace": 84, "upbeat": 0, "ends": [8, 16, 24, 32],
        "lines": ["Creator of the stars of night,", "Thy people’s everlasting light,", "Jesu, Redeemer, save us all,", "And hear Thy servants when they call."]},
}


# The music

LETTERS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
FLATS = {"C": "", "G": "", "Eb": "BEA"}
SHARPS = {"C": "", "G": "F", "Eb": ""}


def read_music():
    """{piece: {part: [[beat, beats long, midi], ...]}} from the ABC file."""
    found, piece, key = {}, "", ""
    for line in (Path(__file__).parent / "cathedral_choir_music.abc").read_text().splitlines():
        if line.startswith("X:"):
            piece = line[2:].strip()
            found[piece] = {part: [] for part in PARTS}
        elif line.startswith("K:"):
            key = line[2:].split("%")[0].strip()
        elif line.startswith("[V:"):
            voice, music = re.match(r"\[V: (S\dV\d)\](.*)", line).groups()
            notes = found[piece][PARTS[["S1V1", "S1V2", "S2V1", "S2V2"].index(voice)]]
            music = re.sub(r"![a-z]+!|\[Q[^\]]*\]|[()\]]", "", music)
            for bar in music.split("|"):
                marks = {} # Accidentals last until the bar line.
                for sign, letter, commas, top, slash, below in re.findall(r"([\^_=]?)([A-Ga-g])([,']*)(\d*)(/?)(\d*)", bar):
                    high = letter.islower()
                    pitch = 60 + LETTERS[letter.upper()] + 12 * high - 12 * commas.count(",") + 12 * commas.count("'")
                    place = (letter, commas)
                    if sign:
                        marks[place] = {"^": 1, "_": -1, "=": 0}[sign]
                    pitch += marks.get(place, (letter.upper() in SHARPS[key]) - (letter.upper() in FLATS[key]))
                    long = int(top or 1) / (int(below or 2) if slash else 1)
                    at = notes[-1][0] + notes[-1][1] if notes else 0.0
                    notes.append([at, long, pitch])
    return found


def words_of(piece, tune):
    """[beat, syllable, (before, vowel, after)] for each note of the tune."""
    sung = SUNG[piece].split()
    assert len(sung) == len(tune), f"{piece}: {len(sung)} syllables for {len(tune)} notes"
    made = []
    for (beat, _, _), one in zip(tune, sung):
        if one == "_":
            made.append([beat, "", ("", made[-1][2][1], made[-1][2][2])])
            made[-2][2] = (*made[-2][2][:2], "")
        else:
            name, how = one.split("=")
            made.append([beat, name, tuple(how.split("|"))])
    return made


# One singer

dice = np.random.default_rng(1390)


def throat(part, vowel):
    if vowel == "nasal":
        return np.array(NASAL, float)
    if vowel == "liquid":
        return np.array(LIQUID, float)
    if vowel in BLENDS:
        return sum(np.array(VOWELS[part][v], float) * share for v, share in BLENDS[vowel])
    return np.array(VOWELS[part][vowel], float)


class Singer:
    def __init__(self, part, number):
        n, vibrato, apart, air, dull = CHOIR[part]
        self.part, self.air, self.dull = part, air * dice.uniform(0.7, 1.4), dull * dice.uniform(0.92, 1.1)
        self.off = np.clip(dice.normal(0, apart), -2 * apart, 2 * apart)
        self.rate, self.depth = dice.uniform(4.9, 6.2), vibrato * dice.uniform(0.5, 1.4)
        self.size = dice.uniform(0.95, 1.06) # Of the throat
        self.late = dice.uniform(0.0, 0.03)
        self.loud = dice.uniform(0.75, 1.1)
        taps = int(0.045 * RATE) # Where they stand: a few reflections from the stalls and the floor.
        self.near = np.zeros(taps)
        self.near[0] = 1.0
        for at in dice.integers(int(0.004 * RATE), taps, 7):
            self.near[at] += dice.uniform(-0.22, 0.22)

    def sing(self, before, here, seconds):
        """`before` and `here` are (midi, vowel) or None for silence, and `here` also has the consonants between them.
        With None as `here`, the singer finishes the word and stops."""
        frames = int(seconds * RATE / STEP) + 1
        now = np.arange(frames) * STEP / RATE
        start = max(0.008, self.late + dice.normal(0.022, 0.012))
        between = here[2] if here else before[2]
        pitches = [before[0] if before else here[0], here[0] if here else before[0]]
        shape = np.repeat(throat(self.part, before[1] if before else here[1])[:, :, None], frames, 2)
        voice = np.full(frames, 1.0 if before else 0.0)
        breath = np.zeros((frames, 3))
        at = start
        for c in between:
            long, whose, voiced, blown, low, high = CONSONANTS[c]
            long *= dice.uniform(0.85, 1.2)
            span = (now >= at) & (now < at + long)
            if whose:
                shape[:, :, span] = throat(self.part, whose)[:, :, None]
            voice[span] = voiced * (0.8 if before else 0.6)
            late = (now >= at + long * (0.55 if c in "ptkbdg" else 0)) & (now < at + long)
            breath[late] = (blown, low, high)
            at += long
        if here:
            shape[:, :, now >= at] = throat(self.part, here[1])[:, :, None]
            voice[now >= at] = 1.0
        else:
            voice[now >= at] = 0.0
        # Everything in a throat takes time to move.
        shape = gaussian_filter1d(shape, 3.2, axis=2, mode="nearest")
        voice = gaussian_filter1d(voice, 2.4 if before and here else 6.0, mode="nearest")
        loud = gaussian_filter1d(breath[:, 0], 1.6)
        glide = 1 / (1 + np.exp(-(now - (start + 0.035)) / 0.014))
        settle = -22 * np.exp(-np.maximum(now - start - 0.05, 0) / 0.10) * glide if here and (before is None or here[0] > before[0]) else 0
        wander = gaussian_filter1d(dice.normal(0, 1, frames + 200), 40)[100:-100] * 40
        swing = np.clip((now - 0.22) / 0.4, 0, 1) if here else 1.0
        if before and here and here[0] == before[0]:
            swing = 1.0
        cents = self.off + settle + np.clip(wander, -8, 8) + self.depth * swing * np.sin(2 * np.pi * self.rate * now + dice.uniform(0, 6.28))
        f0 = 440 * 2 ** ((pitches[0] + (pitches[1] - pitches[0]) * glide - 69) / 12 + cents / 1200)
        samples = int(seconds * RATE)
        t = np.arange(samples) / STEP
        phase = 2 * np.pi * np.cumsum(np.interp(t, np.arange(frames), f0)) / RATE
        centers = shape[0] * self.size
        centers[0] = np.maximum(centers[0], f0 * 1.02) # High notes open the mouth until its first formant is there.
        powers, widths = 10 ** (shape[1] / 10), shape[2] * 1.9
        tremble = 1 + gaussian_filter1d(dice.normal(0, 1, frames), 3) * 0.10 + 0.05 * np.sin(2 * np.pi * self.rate * now + 1)
        out = np.zeros(samples)
        for k in range(1, int(5600 / f0.min()) + 1):
            f = f0 * k
            size = np.sqrt((powers / (1 + ((f - centers) / (widths / 2)) ** 2)).sum(0)) / k ** (self.dull - 0.6)
            size = np.where(f < 5600, size, 0) * voice * tremble
            if size.max() > 1e-4:
                out += np.interp(t, np.arange(frames), size) * np.sin(k * phase + dice.uniform(0, 6.28))
        # Breath through the same throat, and the noise of the consonants.
        spectrum = np.fft.rfft(dice.normal(0, 1, samples))
        hertz = np.fft.rfftfreq(samples, 1 / RATE)
        middle = shape[:, :, int(frames * 0.6)]
        curve = np.sqrt((10 ** (middle[1] / 10) / (1 + ((hertz[:, None] - middle[0]) / (middle[2] * 2.5)) ** 2)).sum(1)) + 0.05 * (hertz > 1500) * (hertz < 9000)
        out += np.fft.irfft(spectrum * curve, samples) * self.air * 2.0 * np.interp(t, np.arange(frames), voice)
        for low, high in {(q[1], q[2]) for q in breath if q[0] > 0}:
            mine = gaussian_filter1d(np.where((breath[:, 1] == low) & (breath[:, 2] == high), breath[:, 0], 0), 1.6)
            band = np.exp(-np.maximum(np.log2(low / np.maximum(hertz, 1)), 0) * 3) * np.exp(-np.maximum(np.log2(np.maximum(hertz, 1) / high), 0) * 3)
            hiss = np.fft.irfft(np.fft.rfft(dice.normal(0, 1, samples)) * band, samples)
            out += hiss / (hiss.std() + 1e-9) * np.interp(t, np.arange(frames), mine) * 0.55
        return fftconvolve(out, self.near)[:samples] * self.loud


def everyone(singers, before, here, seconds):
    return sum(one.sing(before, here, seconds) for one in singers) / len(singers) ** 0.6


def way_back(x):
    """Where in a note to go back to from HOLD_AT, so that the two sounds fit and nothing dips."""
    n, ramp = int(FADE * RATE), np.sin(np.linspace(0, np.pi / 2, int(FADE * RATE)))
    leaving = x[int(HOLD_AT * RATE):][:n]
    starts = np.arange(int(0.36 * RATE), int(0.66 * RATE), 8)
    both = np.array([np.mean((leaving * ramp[::-1] + x[i:i + n] * ramp) ** 2) for i in starts])
    level = np.mean(x[int(0.4 * RATE):int(1.2 * RATE)] ** 2)
    return round(float(starts[np.argmin(np.abs(np.log(both / level)))]) / RATE, 4)


def crowd(part):
    """The singers of a part, who have agreed on their pitch."""
    singers = [Singer(part, i) for i in range(CHOIR[part][0])]
    middle = np.mean([one.off for one in singers])
    for one in singers:
        one.off -= middle
    return singers


def building(x, seconds=3.6):
    """The sound of the last chord going round a stone room."""
    t = np.arange(int(seconds * RATE)) / RATE
    impulse = np.random.default_rng(5).normal(0, 1, len(t)) * np.exp(-t * 6.9 / seconds) * np.minimum(t / 0.03, 1)
    impulse = synth.sosfilt(synth.butter(2, [130, 3200], "band", fs=RATE, output="sos"), impulse)
    return fftconvolve(x, impulse / np.sqrt((impulse ** 2).sum()))[: len(x)]


def save(name, x, quality=1):
    path = ROOT / f"art/sounds/{name}.ogg"
    with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
        soundfile.write(raw.name, x, RATE)
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", raw.name, "-c:a", "libvorbis", "-q:a", str(quality), str(path)], check=True)


def plan(piece, notes, words, ends):
    """What a part sings: [note, before, here] for each note, then the ends of the lines."""
    sung, line_ends, last = [], [], None
    rests = {0, *ends[:-1]}
    for beat, long, midi in notes:
        i = max(i for i, w in enumerate(words) if w[0] <= beat + 1e-6)
        before, vowel, after = words[i][2]
        new = abs(words[i][0] - beat) < 1e-6 or last is None or last[3] != i # A syllable starts here, or started while this part was still on its last note.
        if beat in rests:
            last = None
        between = (last[2] if last else "") + before if new else ""
        sung.append(((beat, long, midi), last[:2] if last else None, (midi, vowel, between)))
        last = (midi, vowel, after, i)
        if beat + long in ends:
            line_ends.append((beat + long, last[:3]))
    return sung, line_ends


def sing_all():
    pieces = {}
    music = read_music()
    for piece, about in PIECES.items():
        words = words_of(piece, music[piece]["treble"])
        ends = about["ends"]
        total = sum(n[1] for n in music[piece]["treble"])
        assert total == ends[-1], (piece, total)
        made = {"title": about["title"], "by": about["by"], "pace": about["pace"], "beats": total, "ends": ends, "lines": about["lines"], "parts": {}}
        for part in PARTS:
            assert sum(n[1] for n in music[piece][part]) == total, (piece, part)
            singers = crowd(part)
            sung, line_ends = plan(piece, music[piece][part], words, ends)
            strips = [everyone(singers, before, here, NOTE) for _, before, here in sung]
            loudest = np.sqrt(np.mean(np.concatenate([q[int(0.5 * RATE):] for q in strips]) ** 2))
            for i, q in enumerate(strips): # Nobody can sing every vowel equally loud, but choirs try.
                here = np.sqrt(np.mean(q[int(0.5 * RATE):] ** 2))
                strips[i] = q * (loudest / here) ** 0.75
            for _, last in line_ends[:-1]:
                strips.append(everyone(singers, last, None, RELEASE))
            final = everyone(singers, line_ends[-1][1], None, TAIL)
            held = np.concatenate([strips[len(sung) - 1][int(0.3 * RATE):], final]) # The building has been hearing the chord.
            wet = building(held)[-len(final):]
            strips.append(final + wet * 0.55 * np.linspace(1, 0, len(final)) ** 0.5)
            shelf = np.concatenate(strips)
            shelf *= 0.11 / np.sqrt(np.mean(np.concatenate(strips[:len(sung)]) ** 2))
            if np.abs(shelf).max() > 0.95:
                shelf = np.tanh(shelf / 0.9) * 0.9
            save(f"cathedral_choir_{piece}_{part}", shelf)
            n = len(sung)
            made["parts"][part] = {"notes": [[round(b, 3), round(d, 3), m, way_back(q)] for ((b, d, m), _, _), q in zip(sung, strips)], "ends": [[e, round(n * NOTE + i * RELEASE, 3), RELEASE if i < len(line_ends) - 1 else TAIL] for i, (e, _) in enumerate(line_ends)]}
            print(piece, part, n, "notes", round(len(shelf) / RATE, 1), "s, peak", round(float(np.abs(shelf).max()), 2), flush=True)
        made["syllables"] = [[w[0], w[1]] for w in words]
        pieces[piece] = made
    hum()
    rows = ",\n".join(f'  "{k}": ' + json.dumps(v, ensure_ascii=False) for k, v in pieces.items())
    (ROOT / "data/cathedral/choir_pieces.json").write_text('{\n  "note": %s, "hold_at": %s, "fade": %s, "pieces": {\n%s\n  }\n}\n' % (NOTE, HOLD_AT, FADE, rows))


def hum():
    """The last line of the Canon, very quietly, with closed lips. Nobody conducts it."""
    music, beat = read_music()["canon"], 1.15
    out = np.zeros(int(16 * RATE))
    for part, level in zip(PARTS, (0.8, 0.8, 0.9, 1.0)):
        singers = crowd(part)
        last = None
        for b, long, midi in [n for n in music[part] if n[0] >= 24]:
            seconds = long * beat + (0.12 if b < 31 else 1.6)
            x = everyone(singers, last, (midi, "nasal", ""), seconds)
            fade = int(0.12 * RATE)
            x[:fade] *= np.sin(np.linspace(0, np.pi / 2, fade))
            tail = fade if b < 31 else int(1.5 * RATE)
            x[-tail:] *= np.cos(np.linspace(0, np.pi / 2, tail))
            i = int((b - 24) * beat * RATE) + 2000
            out[i:i + len(x)] += x * level
            last = (midi, "nasal")
    out = out * 0.6 + building(out, 4.5) * 0.7
    out[-RATE:] *= np.linspace(1, 0, RATE)
    save("cathedral_choir_hum", out / np.abs(out).max() * 0.5)


# The furniture

def things():
    from synth import RATE as R, band, decay, mix, noise, ring, room, save as keep, shape, sine, slide, GLASS, METAL, WOOD
    keep("cathedral_choir_seat_up", room(mix(0.5, (0, band(noise(0.22), 200, 1400) * np.linspace(0.1, 0.5, int(0.22 * R)), 0.3), (0.2, ring(210, WOOD, 0.25), 0.8), (0.215, ring(340, WOOD, 0.2), 0.4)), 0.5, 0.15), 0.6)
    keep("cathedral_choir_seat_down", room(mix(0.6, (0, ring(150, WOOD, 0.35), 1.0), (0.004, ring(96, [(1, 1, 0.2), (2.2, 0.5, 0.1)], 0.4), 0.9), (0.0, decay(band(noise(0.08), 400, 5000), 0.03), 0.6), (0.085, ring(170, WOOD, 0.3), 0.35)), 1.2, 0.35), 0.8)
    keep("cathedral_choir_breath", shape(sum(np.roll(band(noise(0.55), 700 + 90 * i, 4200 + 300 * i), int(i * 0.012 * R)) for i in range(6)), 0.3, 0.16), 0.25)
    keep("cathedral_choir_page", mix(0.5, (0, shape(band(noise(0.3), 1500, 8000), 0.12, 0.15), 0.4), (0.22, decay(band(noise(0.1), 900, 6000), 0.05), 0.6)), 0.35)
    keep("cathedral_choir_tap", room(mix(0.4, (0, ring(1150, WOOD, 0.15), 0.8), (0.17, ring(1190, WOOD, 0.15), 1.0)), 0.6, 0.2), 0.55)
    keep("cathedral_choir_lid", room(mix(1.6, *[(0.05 + i * 0.045 + 0.01 * np.sin(i), decay(band(noise(0.05), 250 + 14 * i, 1500), 0.03), 0.25 + 0.1 * np.sin(i * 1.7)) for i in range(20)], (1.0, ring(120, WOOD, 0.4), 0.9), (1.01, ring(620, METAL, 0.3), 0.12)), 0.8, 0.25), 0.6)
    keep("cathedral_choir_cloth", mix(1.0, (0, shape(band(noise(0.45), 400, 5000), 0.2, 0.2), 0.5), (0.35, shape(band(noise(0.5), 300, 3000), 0.08, 0.4), 0.7)), 0.4)
    keep("cathedral_choir_brass", room(mix(0.9, (0, ring(780, METAL, 0.7), 0.5), (0.0, ring(190, WOOD, 0.2), 0.8), (0.11, ring(805, METAL, 0.5), 0.2)), 0.9, 0.3), 0.5)
    keep("cathedral_choir_flowers", mix(0.9, (0, shape(band(noise(0.5), 2000, 9000) * (0.5 + 0.5 * np.sin(np.linspace(0, 40, int(0.5 * R)))), 0.1, 0.3), 0.4), (0.3, ring(1250, GLASS, 0.5), 0.12)), 0.35)
    keep("cathedral_choir_light", mix(0.9, (0, decay(band(noise(0.3), 1500, 7000), 0.12), 0.7), (0.05, shape(band(noise(0.7), 150, 900), 0.1, 0.5), 0.5)), 0.4)
    keep("cathedral_choir_chain", mix(2.6, *[(i * 0.105 + 0.015 * np.sin(i * 2.1), ring(1500 + 260 * np.sin(i * 1.3), METAL, 0.12), 0.5 + 0.2 * np.sin(i)) for i in range(23)], *[(i * 0.21, ring(130, WOOD, 0.12), 0.35) for i in range(12)]), 0.4)
    keep("cathedral_choir_tin", room(mix(0.5, (0, ring(2100, METAL, 0.25), 0.7), (0.03, decay(band(noise(0.06), 2000, 9000), 0.03), 0.5), (0.2, ring(3300, WOOD, 0.1), 0.5), (0.27, ring(3700, WOOD, 0.1), 0.4)), 0.3, 0.1), 0.4)
    keep("cathedral_choir_water", mix(1.8, (0, shape(band(noise(1.6), 500, 5000) * (0.6 + 0.4 * band(noise(1.6), None, 9) * 8), 0.15, 0.5), 0.3), *[(0.1 + i * 0.09, decay(sine(slide(500 + 90 * (i % 5), 900 + 130 * (i % 4), 0.06), 0.06), 0.05), 0.4) for i in range(15)]), 0.4)
    keep("cathedral_choir_chime", room(mix(3.0, (0, ring(1568, [(1, 1, 2.4), (2.76, 0.35, 1.0), (5.4, 0.12, 0.4)], 3.0), 1.0)), 1.5, 0.3), 0.35)


if __name__ == "__main__":
    chosen = sys.argv[1:] or ["music", "things"]
    if "music" in chosen:
        sing_all()
    if "things" in chosen:
        things()
