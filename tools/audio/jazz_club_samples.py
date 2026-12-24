"""Real recorded notes for tools/audio/jazz_club_band.py: fetching, cutting, tuning and playing them.

Most are from the University of Iowa Musical Instrument Samples (theremin.music.uiowa.edu), which "may be
downloaded and used for any projects, without restrictions". The drums are CC0 recordings from
freesound.org; docs/assets.csv has the pages. The piano is the one in art/sounds/piano.
Downloads and cut notes are kept in ~/.cache/skyrise-tools.
"""
import os
import pickle
import re
import subprocess
import time
import urllib.parse
import urllib.request
from pathlib import Path

import numpy as np
import soundfile
from scipy.ndimage import map_coordinates, spline_filter1d
from scipy.signal import butter, resample_poly, sosfilt, sosfiltfilt

RATE = 44100
ROOT = Path(__file__).resolve().parents[2]
CACHE = Path(os.environ.get("SKYRISE_RECORDS", Path.home() / ".cache/skyrise-tools")) / "iowa"
IOWA = "https://theremin.music.uiowa.edu/"
NEW, OLD = "sound files/MIS Pitches - 2014/", "sound files/MIS/"
FREESOUND = "https://cdn.freesound.org/previews/"
STEP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
FLATS = ["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"]


def midi(name):
    letter, sign, octave = re.fullmatch(r"([A-G])([#b]?)(\d)", name).groups()
    return 12 * (int(octave) + 1) + STEP[letter] + {"#": 1, "b": -1, "": 0}[sign]


def named(note):
    return FLATS[note % 12] + str(note // 12 - 1)


def hertz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def fetch(address, name=None):
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / (name or address.split("/")[-1])
    if not path.exists():
        time.sleep(0.4)
        ask = urllib.request.Request(urllib.parse.quote(address, safe=":/"), headers={"User-Agent": "skyrise-assets/1.0"})
        path.write_bytes(urllib.request.urlopen(ask, timeout=300).read())
    return path


def read(path):
    if str(path).endswith((".mp3", ".ogg")):
        raw = subprocess.run(["ffmpeg", "-nostdin", "-v", "quiet", "-i", str(path), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
        return np.frombuffer(raw, np.float32).astype(float)
    x, rate = soundfile.read(path)
    x = x.mean(1) if x.ndim > 1 else x
    return x if rate == RATE else resample_poly(x, RATE // 300, rate // 300)


def filt(x, low=None, high=None, order=2):
    if low and high:
        return sosfilt(butter(order, [low, high], "band", fs=RATE, output="sos"), x)
    return sosfilt(butter(order, low or high, "high" if low else "low", fs=RATE, output="sos"), x)


def levels(x, step=441):
    n = len(x) // step
    return np.sqrt(np.mean(x[:n * step].reshape(n, step) ** 2, 1)) + 1e-9


def pitch_of(x, around=None, low=26.0, high=1700.0):
    """Hertz, by autocorrelation. `around` is a guess that it stays within two semitones of."""
    x = x - x.mean()
    n = 1 << (2 * len(x) - 1).bit_length()
    s = np.abs(np.fft.rfft(x * np.hanning(len(x)), n)) ** 2
    a = np.fft.irfft(s)[: len(x)]
    w = np.fft.irfft(np.abs(np.fft.rfft(np.hanning(len(x)), n)) ** 2)[: len(x)]
    a = a / np.maximum(w, w[0] * 0.02)
    if around:
        low, high = around / 2 ** (2 / 12), around * 2 ** (2 / 12)
    i, j = max(int(RATE / high), 2), min(int(RATE / low) + 2, len(a) - 2)
    part = a[i:j]
    if around:
        k = i + int(np.argmax(part))
    else:  # The first peak nearly as tall as the tallest, so not an octave too low.
        tall = part.max()
        peaks = [q for q in range(1, len(part) - 1) if part[q] >= part[q - 1] and part[q] > part[q + 1] and part[q] > 0.9 * tall]
        k = i + (peaks[0] if peaks else int(np.argmax(part)))
    a0, a1, a2 = a[k - 1], a[k], a[k + 1]
    bend = a0 - 2 * a1 + a2
    return RATE / (k + (0.5 * (a0 - a2) / bend if bend else 0.0))


class Note:
    """One recorded note: its true pitch, and the sound from its very start."""

    def __init__(self, sound, pitch, sustained):
        self.sound, self.pitch, self.sustained = sound, pitch, sustained
        self.curve = spline_filter1d(sound, order=3).astype(np.float32)
        self.end = len(sound)
        if sustained:  # Where the held part stops: longer notes turn round inside it.
            e = levels(sound)
            loud = np.nonzero(e > 0.6 * np.median(e[8:max(len(e) // 2, 9)]))[0]
            self.end = int(loud[-1] * 441) - 2000


def cut(x, sustained, guess=None):
    e = levels(x, 220)
    peak = e[: int(len(e) * 0.8)].max()
    first = int(np.argmax(e > peak * (0.10 if sustained else 0.06)))
    start = max(first * 220 - (900 if sustained else 260), 0)
    x = x[start:].copy()
    ramp = min(200, len(x))
    x[:ramp] *= np.linspace(0, 1, ramp)
    a, b = (int(0.35 * RATE), int(1.1 * RATE)) if sustained else (int(0.08 * RATE), int(0.6 * RATE))
    held = x[a:min(b, len(x))]
    f = pitch_of(held, guess)
    loud = np.sqrt(np.mean(held ** 2)) if sustained else np.sqrt(np.mean(x[: int(0.25 * RATE)] ** 2)) * 1.4
    return Note(x / loud * 0.1, f, sustained)


def kept(name, make):
    """Cut notes are slow to make, so they are kept."""
    path = CACHE / f"cut_{name}.pickle"
    if not path.exists():
        path.write_bytes(pickle.dumps(make()))
    return pickle.loads(path.read_bytes())


def singles(folder, pattern, low, high, shift=0):
    notes = {}
    for note in range(low, high + 1):
        path = None
        for p in pattern:
            try:
                path = fetch(IOWA + NEW + folder + p.format(named(note)))
                break
            except urllib.error.HTTPError:
                pass
        if path:
            notes[note + shift] = cut(read(path), "pizz" not in pattern[0], hertz(note))
    return notes


def saxophone():
    """The alto's notes. A tenor is the same horn a fourth lower, and slowing these by a fourth moves the body of the sound with them."""
    out = {}
    for note, made in singles("Woodwinds/Eb Alto Saxophone/", ["AltoSax.NoVib.ff.{}.stereo.aif", "AltoSax.vib.ff.{}.stereo.aif"], 49, 80).items():
        slow = resample_poly(made.sound, 4, 3)
        out[note - 5] = Note(slow, made.pitch * 3 / 4, True)
    return out


def guitar():
    """Strings played chromatically in one long file each: cut at each pluck, and named by what they sound."""
    out = {}
    for name in ("sulE.E2B2", "sulE.C3B3", "sulA.A2B2", "sulA.C3B3", "sulD.D3B3", "sulD.C4Ab4", "sulG.G3B3", "sulG.C4B4", "sulB.C4B4", "sulB.C5Gb5", "sul_E.E4B4", "sul_E.C5B5"):
        x = read(fetch(IOWA + OLD + f"Piano_Other/guitar/Guitar.mf.{name}.mono.aif"))
        e = levels(x)
        marks = [i for i in range(4, len(e) - 40) if e[i:i + 6].max() > 6 * e[i - 4:i].mean() and e[i:i + 6].max() > 0.12 * e.max()]
        marks = [m for k, m in enumerate(marks) if k == 0 or m - marks[k - 1] > 60]
        for k, m in enumerate(marks):
            stop = min(marks[k + 1] - 6 if k + 1 < len(marks) else len(e), m + 400)
            note = cut(x[(m - 3) * 441:stop * 441], False)
            if not note.pitch > 70:
                continue
            own = 69.17 + 12 * np.log2(note.pitch / 440)  # This guitar was a little flat.
            near = round(own)
            if abs(own - near) < 0.3 and 40 <= near <= 84 and near not in out:
                out[near] = note
    return out


def grand():
    out = {}
    for path in sorted((ROOT / "art/sounds/piano").glob("grand_*.ogg")):
        note = int(path.stem.split("_")[1])
        x, rate = soundfile.read(path)
        x = x if rate == RATE else resample_poly(x, RATE // 100, rate // 100)
        out[note] = Note(x / np.sqrt(np.mean(x[: RATE // 4] ** 2)) * 0.1, hertz(note), False)
    return out


HORNS = {
    "trumpet": lambda: singles("Brass/BbTrumpet/", ["Trumpet.novib.ff.{}.stereo.aif", "Trumpet.vib.ff.{}.stereo.aif"], 52, 84),
    "tenor": saxophone,
    "clarinet": lambda: singles("Woodwinds/Bb Clarinet/", ["BbClarinet.ff.{}.stereo.aif"], 50, 91),
    "trombone": lambda: singles("Brass/Tenor Trombone/", ["TenorTrombone.ff.{}.stereo.aif"], 40, 72),
}


def bass():
    out = {}
    for string, low, high in (("sulE", 28, 32), ("sulA", 33, 37), ("sulD", 38, 42), ("sulG", 43, 57)):
        out.update(singles("Strings/Double Bass/", [f"Bass.pizz.ff.{string}.{{}}.stereo.aif"], low, high))
    return out


def instrument(name):
    return kept(name, HORNS.get(name) or {"bass": bass, "guitar": guitar, "piano": grand}[name])


# Drums. The brush kit is one long file of a kit played by hand; these are places in it, in seconds.
BRUSH_KIT = "843/843460_16471070-hq.mp3"
HITS = {
    "brush_1": (29.21, 0.5), "brush_2": (30.30, 0.5), "brush_3": (38.44, 0.45), "brush_4": (38.97, 0.5), "brush_loud": (32.88, 0.5),
    "tom_high": (44.71, 0.65), "tom_mid": (48.46, 0.95), "tom_low": (52.45, 1.0), "tom_low_2": (54.74, 0.85), "kick_soft": (126.74, 0.42), "kick_2": (134.04, 0.3),
}
OTHERS = {"snare": "614/614402_1015240-hq.mp3", "snare_soft": "581/581468_8380888-hq.mp3", "side_stick": "82/82280_1312159-hq.mp3", "rim": "82/82281_1312159-hq.mp3", "kick": "77/77303_878301-hq.mp3"}
CYMBALS = {
    "ride": ("suspended cymbals/stick/21ride.stick.normal.mf", 3.0), "ride_soft": ("suspended cymbals/stick/21ride.stick.normal.pp", 3.0), "ride_bell": ("suspended cymbals/stick/21ride.stick.bell.mf", 2.5),
    "ride_shoulder": ("suspended cymbals/stick/21ride.stick.shoulder.mf", 3.0), "crash": ("suspended cymbals/stick/17crash.stick.shoulder.ff", 3.5), "crash_soft": ("suspended cymbals/stick/18crash.stick.shoulder.mf", 3.0),
    "hat": ("hihat/hihat.normal.mf", 0.28), "hat_soft": ("hihat/hihat.normal.pp", 0.2), "hat_foot": ("hihat/hihat.footclose.mf", 0.3), "hat_foot_loud": ("hihat/hihat.footclose.ff", 0.35), "hat_splash": ("hihat/hihat.footsplash.mf", 1.6),
}


def page_preview(number):
    page = urllib.request.urlopen(urllib.request.Request(f"https://freesound.org/s/{number}/", headers={"User-Agent": "Mozilla/5.0"}), timeout=60).read().decode()
    return re.search(r"https://cdn\.freesound\.org/previews/[^\"']+-hq\.mp3", page)[0]


def freesound(number):
    path = CACHE / f"freesound_{number}.mp3"
    return path if path.exists() else fetch(page_preview(number), path.name)


def _drums():
    kit = {}

    def add(name, x, seconds, fade=0.06):
        e = levels(x, 110)
        first = max(int(np.argmax(e > e.max() * 0.08)) * 110 - 60, 0)
        x = x[first:first + int(seconds * RATE)].copy()
        n = min(int(fade * RATE), len(x))
        x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
        kit[name] = x / (np.abs(x).max() + 1e-9)

    brushes = read(freesound(843460))
    for name, (at, seconds) in HITS.items():
        add(name, filt(brushes[int(at * RATE):int((at + seconds + 0.1) * RATE)], 30 if "kick" in name else 90), seconds)
    for name, number, seconds in (("snare", 614402, 0.55), ("snare_soft", 581468, 0.5), ("side_stick", 82280, 0.4), ("rim", 82281, 0.6), ("kick", 77303, 0.7)):
        add(name, read(freesound(number)), seconds, 0.2)
    kit["kick"] = filt(kit["kick"], None, 2500)
    for name, (path, seconds) in CYMBALS.items():
        add(name, filt(read(fetch(IOWA + OLD + f"Percussion/cymbals/{path}.aif")), 220), seconds, seconds * 0.6)
    dice = np.random.default_rng(44)
    for name, seconds, middle in (("sweep", 0.62, 0.45), ("sweep_short", 0.3, 0.4)):  # Wires drawn round the snare's head: nothing recorded had it.
        n = int(seconds * RATE)
        t = np.linspace(0, 1, n)
        hiss = filt(dice.normal(size=n), 900, 7500, 1) + 0.35 * filt(dice.normal(size=n), 250, 700, 1)
        grain = 1 + 0.35 * filt(dice.normal(size=n), None, 60) * 20
        swell = np.sin(np.pi * t ** (np.log(0.5) / np.log(middle))) ** 1.3
        x = hiss * swell * np.clip(grain, 0.3, 2)
        kit[name] = x / np.abs(x).max()
    return kit


def drums():
    return kept("drums", _drums)


# Playing a recorded note

def nearest(notes, note):
    return notes[min(notes, key=lambda own: abs(own - note) + (0.1 if own < note else 0))]


def play(notes, note, seconds, loud, bend=None, skip=0.0, attack=0.004, release=0.06, bright=1.0):
    """A note at any pitch for any time. `bend` is semitones over time, or a function of an array of seconds.
    `skip` leaves out the start of the breath, for notes that are slurred to. `bright` below 1 is softer in tone."""
    own = nearest(notes, note)
    n = int((seconds + release) * RATE)
    t = np.arange(n) / RATE
    semis = (note + (bend(t) if bend is not None else 0.0)) * np.ones(n)
    speed = hertz(semis) / own.pitch
    at = skip * RATE + np.concatenate([[0], np.cumsum(speed)[:-1]])
    if own.sustained and at[-1] > own.end:  # Too long for the recording: go back and forth through its middle, fading over each turn.
        low = max(own.end - int(0.9 * RATE), int(0.45 * RATE))
        span = own.end - low
        far = at > low
        way = at[far] - low
        turn = (way // (span * 0.8)).astype(int)
        at_a = low + way - turn * span * 0.8
        x = np.zeros(n)
        x[~far] = map_coordinates(own.curve, [at[~far]], order=3, prefilter=False, mode="constant")
        here = map_coordinates(own.curve, [at_a], order=3, prefilter=False, mode="constant")
        past = np.clip((at_a - low) / (span * 0.2), 0, 1)
        before = map_coordinates(own.curve, [at_a + span * 0.8], order=3, prefilter=False, mode="constant")
        mixed = np.where(turn == 0, here, here * np.sin(past * np.pi / 2) + before * np.cos(past * np.pi / 2))
        x[far] = mixed
    else:
        x = map_coordinates(own.curve, [at], order=3, prefilter=False, mode="constant")
    if bright < 1.0:
        dark = filt(x, None, 500 + 5000 * max(bright, 0.0) ** 1.5, 1)
        x = dark
    a, r = max(int(attack * RATE), 1), max(int(release * RATE), 1)
    x[:a] *= np.linspace(0, 1, a)[: len(x)]
    r = min(r, n)
    x[-r:] *= np.cos(np.linspace(0, np.pi / 2, r)) ** 2
    return x * loud
