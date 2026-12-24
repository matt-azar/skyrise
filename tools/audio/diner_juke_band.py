"""The studio band behind tools/audio/diner_juke.py: instruments, an amplifier, a plate and a tape.

Bass, drums, saxophone, guitar and vibraphone are played from samples, every one CC0:
  Meatbass (Karoryfer), Virtuosity Drums and VCSL (Versilian Studios), FSBS guitar (FreePats).
The singers and the theremin are worked out in numbers. Samples are kept in $SKYRISE_BAND,
or ~/.cache/skyrise-tools/juke, and are fetched when they are missing.
"""
import os
import subprocess
import time
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from functools import lru_cache
from pathlib import Path

import numpy as np
import soundfile
from scipy.signal import butter, fftconvolve, sosfilt

RATE = 44100
ROOT = Path(__file__).resolve().parents[2]
CACHE = Path(os.environ.get("SKYRISE_BAND", Path.home() / ".cache/skyrise-tools/juke"))
RAW = "https://raw.githubusercontent.com/"
BASS, DRUMS, VCSL = "sfzinstruments/karoryfer.meatbass/master/Samples/pizz/", "sfzinstruments/virtuosity_drums/master/Samples/", "sgossner/VCSL/master/"
GUITAR = "https://github.com/freepats/electric-guitar-FSBS-direct/releases/download/2022-09-11/EGuitarFSBS-direct-SFZ+FLAC-20220911.7z"
SAX = VCSL + "Aerophones/Reed Aerophones/Tenor Saxophone/"
VIBES = VCSL + "Idiophones/Struck Idiophones/Vibraphone/Hard Mallets/"
STRUCK = VCSL + "Idiophones/Struck Idiophones/"
dice = np.random.default_rng(57)

SAX_LONG = ["Vibrato/BrettTenor_Vib_Main_" + n for n in ("A#1_var2 A#2_var4 A#3_var3 A#4_var2 C2_var4 C3_var1 C4_var2 C5_var2 D2_var2 D3_var1 D4_var1 D5_var3 "
                                                        "E2_var2 E3_var3 E4_var4 F#2_var3 F#3_var2 G#4_var3 G4_var3").split()]
SAX_PLAIN = [f"Non-Vibrato/BrettTenor_NV_Main_{n}_vl3_rr1" for n in "A#1 A#2 A#3 A#4 C2 C3 C4 C5 D2 D3 D4 D5 E2 E3 E4 E5 F#2 F#3 F#4 G#1 G#2".split()]
VIBE_NOTES = [f"Vibes_hard_{n}_v3_rr1_Main" for n in "A2 A4 B3 C3 C5 D4 E3 E5 F2 F4 G3".split()]
BASS_NOTES = "a0 a1 a2 c1 c2 c3 eb1 eb2 eb3 gb1 gb2 gb3".split()
KIT = {
    "kick": ["kick/{m}_kick_snon_vl3_rr1", "kick/{m}_kick_snon_vl3_rr2", "kick/{m}_kick_snon_vl4_rr1"],
    "snare": ["snare/{m}_snare_center_vl26", "snare/{m}_snare_center_vl28", "snare/{m}_snare_offcenter_vl28"],
    "crack": ["snare/{m}_snare_rimshot_vl9", "snare/{m}_snare_rimshot_vl10", "snare/{m}_snare_rimshot_vl11"],
    "ghost": ["snare/{m}_snare_offcenter_vl8", "snare/{m}_snare_offcenter_vl10", "snare/{m}_snare_offcenter_vl12"],
    "stick": ["snare/{m}_snare_crossstick_vl12", "snare/{m}_snare_crossstick_vl13", "snare/{m}_snare_crossstick_vl14"],
    "hat": ["hh/{m}_hh_closed_vl2_rr1", "hh/{m}_hh_closed_vl2_rr2", "hh/{m}_hh_closed_vl3_rr3", "hh/{m}_hh_closed_vl3_rr4"],
    "half": ["hh/{m}_hh_half_vl3_rr1", "hh/{m}_hh_half_vl3_rr2", "hh/{m}_hh_half_vl2_rr3"],
    "open": ["hh/{m}_hh_open_vl3_rr1", "hh/{m}_hh_open_vl3_rr2"],
    "ride": ["ride/{m}_ride_ride_vl2_rr1", "ride/{m}_ride_ride_vl2_rr2", "ride/{m}_ride_ride_vl2_rr3", "ride/{m}_ride_ride_vl2_rr4"],
    "bell": ["ride/{m}_ride_bell_vl2_rr1", "ride/{m}_ride_bell_vl2_rr2"],
    "crash": ["crash/{m}_crash_crash_vl2_rr1", "crash/{m}_crash_crash_vl2_rr2"],
    "tom": ["htom/{m}_htom_center_vl13", "htom/{m}_htom_center_vl14"],
    "floor": ["ltom/{m}_ltom_center_vl13", "ltom/{m}_ltom_center_vl14", "ltom/{m}_ltom_center_vl12"],
}
PERCUSSION = {
    "clap": [STRUCK + f"Claps/Clap_rr{i}.wav" for i in range(1, 7)],
    "clave": [DRUMS + f"perc/mid/claves/Claves1_Hit_v2_rr{i}_Mid.wav" for i in (1, 2, 3)],
    "conga": [DRUMS + f"perc/mid/conga/Conga_22_HitN_51_100_rr{i}_Mid.wav" for i in (1, 2, 3)],
    "conga_shut": [DRUMS + f"perc/mid/conga/Conga_17_HitHM1_71_127_rr{i}_Mid.wav" for i in (1, 2, 3)],
    "tumba": [DRUMS + f"perc/mid/tumba/Tumba_24_HitN_71_100_rr{i}_Mid.wav" for i in (1, 2, 3)],
    "cowbell": [DRUMS + f"perc/mid/cowbell/Cowbell1_Normal_v2_rr{i}_Mid.wav" for i in (1, 2, 3)],
    "guiro_long": [DRUMS + f"perc/mid/guiro/Guiro_Med_rr{i}_Mid.wav" for i in (1, 2)],
    "guiro": [DRUMS + f"perc/mid/guiro/Guiro_Fast_rr{i}_Mid.wav" for i in (1, 2, 3)],
    "timbale": [DRUMS + f"perc/oh/timbales/timb13_vl4_rr{i}.wav" for i in (1, 2, 3)],
    "timbale_low": [DRUMS + f"perc/oh/timbales/timb14_vl4_rr{i}.wav" for i in (1, 2)],
    "tambourine": [DRUMS + f"perc/mid/tambourine/Tamb1_Shake_rr{i}_Mid.wav" for i in (1, 2, 3)],
    "triangle": [DRUMS + f"perc/mid/triangle/Triangle1_Hit_v2_rr{i}_Mid.wav" for i in (1, 2)],
}


def fetch(address):
    path = CACHE / "samples" / address.replace("/", "_").replace("#", "s").replace(" ", "_")
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        for wait in (0, 5, 20, 60, 120):  # A free service. Go gently.
            time.sleep(wait)
            try:
                path.write_bytes(urllib.request.urlopen(RAW + urllib.parse.quote(address), timeout=120).read())
                break
            except urllib.error.HTTPError as error:
                if error.code != 429:
                    raise
    return path


def gather():
    """Downloads every sample the band needs."""
    wanted = [SAX + n + ".wav" for n in SAX_LONG + SAX_PLAIN] + [VIBES + n + ".wav" for n in VIBE_NOTES]
    wanted += [BASS + f"{n}_vl{v}_rr{r}.wav" for n in BASS_NOTES for v in (2, 3) for r in (1, 2)]
    wanted += [DRUMS + mic + "/" + n.format(m=mic) + ".flac" for names in KIT.values() for n in names for mic in ("lofi", "mid")]
    wanted += [n for names in PERCUSSION.values() for n in names]
    with ThreadPoolExecutor(3) as crew:
        list(crew.map(fetch, wanted))
    if not list((CACHE / "eg").rglob("*.flac")):
        import py7zr
        archive = CACHE / "eg.7z"
        if not archive.exists():
            archive.write_bytes(urllib.request.urlopen(GUITAR, timeout=600).read())
        py7zr.SevenZipFile(archive).extractall(CACHE / "eg")


def band(x, low=None, high=None, order=2):
    for edge, kind in ((low, "high"), (high, "low")):
        if edge:
            x = sosfilt(butter(order, edge, kind, fs=RATE, output="sos"), x)
    return x


def read(path, seconds=6.0):
    x, rate = soundfile.read(path, always_2d=True, frames=int(seconds * 48000) if str(path).endswith(("wav", "flac")) else -1)
    x = x.mean(axis=1)
    if rate != RATE:
        x = np.interp(np.arange(0, len(x) - 1, rate / RATE), np.arange(len(x)), x)
    # Start where the sound does.
    loud = np.abs(x) > 0.03 * np.max(np.abs(x))
    first = max(int(np.argmax(loud)) - int(0.002 * RATE), 0)
    x = x[first: first + int(seconds * RATE)]
    x[:60] *= np.linspace(0, 1, 60)
    return x


def pitch_of(x, near):
    """The MIDI number of a note, as a fraction, within half a semitone of `near`."""
    y = x[int(0.12 * RATE): int(0.12 * RATE) + 16384]
    y = band(y - y.mean(), 25, 3000)
    match = np.fft.irfft(np.abs(np.fft.rfft(y, 65536)) ** 2)
    lag = RATE / hertz(near)
    a, b = int(lag / 1.03), int(lag * 1.03) + 2
    k = a + int(np.argmax(match[a:b]))
    l, m, r = match[k - 1], match[k], match[k + 1]
    true = k + 0.5 * (l - r) / (l - 2 * m + r + 1e-12)
    return 69 + 12 * np.log2(RATE / true / 440) if a < k < b - 1 else near


NAMES = {"c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11}


def midi(name):
    """"Bb3" or "f#2" as a MIDI number. C4 is 60."""
    note = NAMES[name[0].lower()]
    rest = name[1:]
    while rest[0] in "#b":
        note += 1 if rest[0] == "#" else -1
        rest = rest[1:]
    return note + 12 * (int(rest) + 1)


def hertz(note):
    return 440.0 * 2 ** ((np.asarray(note, float) - 69) / 12)


class Samples:
    """Notes of one instrument, played at any pitch from the nearest recording."""

    def __init__(self, files, seconds=5.0, octaves=0):  # Some makers count octaves from another C.
        self.notes = []
        for path, name in files:
            x = read(path, seconds)
            self.notes.append((pitch_of(x, midi(name) + 12 * octaves), x / (np.max(np.abs(x)) + 1e-9)))
        self.turn = 0

    def pick(self, note):
        nearest = min(abs(p - note) for p, _ in self.notes)
        close = [i for i, (p, _) in enumerate(self.notes) if abs(p - note) < nearest + 0.6]
        self.turn += 1
        return self.notes[close[self.turn % len(close)]]

    def play(self, note, seconds, bend=None):
        """`bend` is an array of semitones over time to add."""
        pitch, x = self.pick(note)
        count = int(round(seconds * RATE))
        shift = np.full(count, note - pitch)
        if bend is not None:
            shift[: len(bend)] += bend[:count]
            shift[len(bend):] += bend[-1] if len(bend) else 0
        places = np.concatenate([[0], np.cumsum(2 ** (shift / 12))[:-1]])
        return np.interp(places, np.arange(len(x)), x, right=0.0)


def ends(x, attack=0.002, release=0.05):
    a, r = min(int(attack * RATE), len(x) // 2), min(int(release * RATE), len(x) // 2)
    x = x.copy()
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if r:
        x[-r:] *= np.linspace(1, 0, r) ** 1.5
    return x


@lru_cache(None)
def _bass():
    return Samples([(fetch(BASS + f"{n}_vl{v}_rr{r}.wav"), n) for n in BASS_NOTES for v in (2, 3) for r in (1, 2)], 3.0)


@lru_cache(None)
def _guitar():
    folder = next((CACHE / "eg").rglob("bridge"))
    return Samples([(p, p.name.split("_")[0]) for p in sorted(folder.glob("*.flac")) if "soft" not in p.name and p.stem[-1] in "123"], 5.0)


@lru_cache(None)
def _sax(vibrato):
    return Samples([(fetch(SAX + n + ".wav"), n.split("Main_")[1].split("_")[0]) for n in (SAX_LONG if vibrato else SAX_PLAIN)], 5.0, 1)


@lru_cache(None)
def _vibes():
    return Samples([(fetch(VIBES + n + ".wav"), n.split("_")[2]) for n in VIBE_NOTES], 5.0, 1)


@lru_cache(None)
def _keys():
    found = {}
    for path in (ROOT / "art/sounds/piano").glob("upright_*.ogg"):
        found[int(path.stem.split("_")[1])] = read(path)
    return found


@lru_cache(None)
def _hit(name):
    if name in PERCUSSION:
        return [read(fetch(n), 1.6) for n in PERCUSSION[name]]
    made = []
    for n in KIT[name]:
        long = 3.5 if name in ("crash", "ride", "open", "bell") else 1.2
        room, near = (read(fetch(DRUMS + mic + "/" + n.format(m=mic) + ".flac"), long) for mic in ("lofi", "mid"))
        size = max(len(room), len(near))
        x = np.zeros(size)
        x[:len(room)] += room / np.max(np.abs(room)) * 0.6
        x[:len(near)] += near / np.max(np.abs(near)) * 0.5
        made.append(x / np.max(np.abs(x)))
    return made


# Instruments. Each takes a note, its seconds and its loudness from 0 to 1.

def slap_bass(note, seconds, loud, click=0.25):
    x = _bass().play(note, seconds + 0.06)
    x = ends(x, 0.001, 0.06)
    snap = band(dice.normal(0, 1, int(0.03 * RATE)), 1200, 5000) * np.exp(-np.arange(int(0.03 * RATE)) / 180)
    x[: len(snap)] += snap[: len(x)] * click * 0.3
    return x * loud


def guitar(note, seconds, loud, bend=0.0, shake=0.0, mute=0.0):
    """`bend` starts that many semitones away and gets there. `shake` is vibrato in semitones."""
    t = np.arange(int((seconds + 0.05) * RATE)) / RATE
    curve = bend * np.exp(-t / 0.05) + shake * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - 0.12) / 0.25, 0, 1)
    x = _guitar().play(note, len(t) / RATE, curve)
    if mute:
        x *= np.exp(-t / mute)
        x = band(x, None, 2600)
    return ends(x, 0.0005, 0.05) * loud


def tenor(note, seconds, loud, scoop=0.0, growl=0.0, fall=0.0):
    t = np.arange(int((seconds + 0.05) * RATE)) / RATE
    curve = -scoop * np.exp(-t / 0.045)
    if fall:
        curve -= fall * np.clip((t - seconds + 0.16) / 0.16, 0, 1) ** 2
    x = _sax(seconds > 0.55).play(note, len(t) / RATE, curve)
    if growl:
        x = x * (1 + growl * 0.55 * np.sin(2 * np.pi * 88 * t + 2 * np.sin(2 * np.pi * 31 * t)))
        x = np.tanh(x * (1.5 + 2.5 * growl)) / (1.2 + growl)
    # Harder is brighter.
    x = band(x, 90) * 0.5 + band(x, 900) * 0.9 * loud
    return ends(x, 0.008, 0.055) * loud


def vibes(note, seconds, loud):
    t = np.arange(int((seconds + 0.7) * RATE)) / RATE
    x = _vibes().play(note, len(t) / RATE) * (1 + 0.22 * np.sin(2 * np.pi * 5.0 * t))
    return ends(x, 0.001, 0.6) * loud


def piano(note, seconds, loud, tack=0.0):
    keys = _keys()
    near = min(keys, key=lambda k: abs(k - note))
    count = int((seconds + 0.12) * RATE)
    x = np.interp(np.arange(count) * 2 ** ((note - near) / 12), np.arange(len(keys[near])), keys[near], right=0.0)
    if tack:  # A second string out of tune, and a harder hammer.
        y = np.interp(np.arange(count) * 2 ** ((note - near + tack) / 12), np.arange(len(keys[near])), keys[near], right=0.0)
        x = 0.62 * (x + y)
        x = x + band(x, 2200) * 0.9
    x = x + band(x, 1200) * 0.6 * loud
    return ends(x, 0.001, 0.1) * loud


def hit(name, loud, turn=0, pitch=1.0):
    hits = _hit(name)
    x = hits[turn % len(hits)]
    if pitch != 1.0:
        x = np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x)
    return x * loud


def theremin(points, seconds):
    """`points` are (second, MIDI note, loudness), slid between."""
    t = np.arange(int(seconds * RATE)) / RATE
    when, notes, louds = (np.array(v, float) for v in zip(*points))
    slow = lambda y, s: np.convolve(np.pad(y, (int(s * RATE), 0), "edge"), np.ones(int(s * RATE)) / int(s * RATE), "valid")[: len(t)]
    held = notes[np.clip(np.searchsorted(when, t, "right") - 1, 0, len(notes) - 1)]
    strength = louds[np.clip(np.searchsorted(when, t, "right") - 1, 0, len(louds) - 1)]
    f = hertz(slow(held, 0.07) + 0.28 * np.sin(2 * np.pi * 5.8 * t))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    return (np.sin(phase) + 0.28 * np.sin(2 * phase) + 0.1 * np.sin(3 * phase)) * slow(strength, 0.06)


# Singers. A sound is a list of (share of the note, [three formants], openness).
OO, OH, AH, UH, EE, SHUT = [330, 760, 2350], [470, 860, 2450], [730, 1150, 2550], [560, 1150, 2450], [300, 2150, 2950], [240, 900, 2300]
SOUNDS = {
    "ooh": (None, [(0, OO, 0.4), (0.08, OO, 1), (1, OO, 1)]),
    "aah": (None, [(0, UH, 0.4), (0.12, AH, 1), (1, AH, 1)]),
    "ohh": (None, [(0, OO, 0.4), (0.15, OH, 1), (1, OH, 1)]),
    "doo": ("d", [(0, SHUT, 0.3), (0.06, OO, 1), (1, OO, 0.9)]),
    "wah": (None, [(0, OO, 0.35), (0.25, AH, 1), (1, AH, 0.9)]),
    "bah": ("b", [(0, SHUT, 0.3), (0.06, AH, 1), (1, AH, 0.85)]),
    "dum": ("d", [(0, SHUT, 0.4), (0.08, UH, 1), (0.45, UH, 0.9), (0.62, SHUT, 0.5), (1, SHUT, 0.3)]),
    "wop": (None, [(0, OO, 0.4), (0.3, AH, 1), (0.6, AH, 0.9), (0.68, SHUT, 0.0), (1, SHUT, 0.0)]),
    "shoo": ("sh", [(0, OO, 0.2), (0.1, OO, 1), (1, OO, 0.9)]),
    "hey": ("h", [(0, UH, 0.4), (0.1, [530, 1750, 2500], 1), (0.6, EE, 0.9), (1, EE, 0.6)]),
}


def sing(sound, note, seconds, loud, size=1.0, breath=0.025, scoop=0.6, wobble=0.22):
    """One singer. `size` stretches the throat: 1.12 for women, 0.92 for a bass."""
    start, shapes = SOUNDS[sound]
    count = int((seconds + 0.08) * RATE)
    t = np.arange(count) / RATE
    rate, depth = dice.uniform(4.9, 5.9), wobble * dice.uniform(0.7, 1.2)
    drift = np.interp(t, np.arange(0, seconds + 0.6, 0.18), dice.normal(0, 0.055, len(np.arange(0, seconds + 0.6, 0.18))))
    pitch = note + dice.normal(0, 0.05) + drift - scoop * np.exp(-t / 0.05) + depth * np.sin(2 * np.pi * rate * t + dice.uniform(0, 6)) * np.clip((t - 0.25) / 0.4, 0, 1)
    f = hertz(pitch)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    share = np.clip(t / seconds, 0, 1)
    where = [s[0] for s in shapes]
    # The mouth moves slowly, so work out its shape 200 times a second.
    step = RATE // 200
    coarse = share[::step]
    formants = [np.interp(coarse, where, [s[1][k] * size for s in shapes]) for k in range(3)]
    open_ = np.interp(t, np.arange(len(coarse)) * step / RATE, np.interp(coarse, where, [s[2] for s in shapes]))
    pitches = f[::step]
    x = np.zeros(count)
    grid = np.arange(len(coarse)) * step / RATE
    for k in range(1, min(int(4200 / hertz(note)), 45) + 1):
        h = pitches * k
        gain = sum(w / (1 + ((h - formant) / wide) ** 2) for formant, wide, w in zip(formants, (75, 95, 170), (1.0, 0.55, 0.16))) + 0.012
        x += np.sin(k * phase + dice.uniform(0, 0.5)) * np.interp(t, grid, gain * k ** -0.35)
    air = band(dice.normal(0, 1, count), 700, 5200)
    x = x * open_ + air * breath * open_ * 3
    if start == "sh":
        n = int(0.11 * RATE)
        x[:n] = x[:n] * np.linspace(0, 1, n) ** 2 + band(dice.normal(0, 1, n), 1900, 6500) * np.hanning(n) * 0.75
    elif start == "h":
        n = int(0.06 * RATE)
        x[:n] += band(dice.normal(0, 1, n), 600, 4000) * np.hanning(n) * 0.5
    elif start:
        n = int(0.016 * RATE)
        x[:n] += band(dice.normal(0, 1, n), 200 if start == "b" else 1500, 1500 if start == "b" else 5000) * np.linspace(1, 0, n) * 0.5
    return ends(x, 0.02 if start is None else 0.006, 0.07) * loud


# The room and the machines

def decaying(seconds, low, high, seed):
    rng = np.random.default_rng(seed)
    t = np.arange(int(seconds * RATE)) / RATE
    x = band(rng.normal(0, 1, len(t)) * np.exp(-t * 6.2 / seconds), low, high)
    return x / np.sqrt(np.sum(x ** 2))


PLATE = decaying(1.9, 260, 5200, 3)
ROOM = decaying(0.45, 120, 3800, 4)


def spring():
    """A guitar amplifier's tank: every echo a falling chirp."""
    t = np.arange(int(0.07 * RATE)) / RATE
    chirp = np.sin(2 * np.pi * (3400 * t - 20000 * t ** 2)) * np.hanning(len(t))
    out = np.zeros(int(2.0 * RATE))
    rng = np.random.default_rng(5)
    for i in range(34):
        at = int((0.033 * (i + 1) + rng.uniform(0, 0.006)) * RATE)
        out[at: at + len(chirp)] += chirp[: len(out) - at] * 0.86 ** i * rng.choice([-1, 1])
        at += int(0.0137 * RATE)
        out[at: at + len(chirp)] += chirp[: len(out) - at] * 0.8 ** i * 0.7
    out = band(out, 200, 4200)
    return out / np.sqrt(np.sum(out ** 2))


SPRING = spring()


def wet(x, impulse, amount):
    return x + fftconvolve(x, impulse)[: len(x)] * amount


def slapback(x, seconds=0.118, amount=0.38, again=0.22):
    out = x.copy()
    gain = amount
    n = int(seconds * RATE)
    for i in range(1, 4):
        out[n * i:] += band(x[: len(x) - n * i], 150, 3200) * gain
        gain *= again
    return out


def amplifier(x, drive=2.0, shiver=0.0, rate=6.0):
    """A small tube amplifier with a twelve-inch speaker. `shiver` is its tremolo."""
    x = x / (np.percentile(np.abs(x[x != 0]), 99) + 1e-9) if np.any(x) else x
    x = band(x, 90) + band(x, 1500) * 0.7
    x = np.tanh(x * drive + 0.12) - np.tanh(0.12)
    x = band(x, 85, 4600, 2)
    x = x + band(x, 1700, 3400) * 0.5
    if shiver:
        t = np.arange(len(x)) / RATE
        x = x * (1 - shiver * 0.5 * (1 + np.sin(2 * np.pi * rate * t)))
    return x


def to_level(x, target):
    """Sets how loud a part is where it plays, in dB."""
    n = RATE // 10
    pieces = np.sqrt(np.mean(x[: len(x) // n * n].reshape(-1, n) ** 2, axis=1) + 1e-12)
    playing = pieces[pieces > pieces.max() * 0.05]
    return x * 10 ** (target / 20) / (np.sqrt(np.mean(playing ** 2)) + 1e-9)


def tape(x, noise=0.0016):
    """Everything goes down on one track of tape, and then into a groove."""
    x = to_level(x, -14)
    # The engineer rides the faders.
    n = RATE // 100
    power = np.repeat(np.sqrt(np.mean(x[: len(x) // n * n].reshape(-1, n) ** 2, axis=1) + 1e-9), n)
    power = np.concatenate([power, np.full(len(x) - len(power), power[-1])])
    slow = sosfilt(butter(1, 3, "low", fs=RATE, output="sos"), power)
    x = x * np.minimum(1.0, (0.16 / (slow + 1e-4)) ** 0.4)
    x = np.tanh(x * 1.9) / 1.5
    t = np.arange(len(x)) / RATE
    # Wow is small enough to feel and not to hear.
    x = np.interp(np.arange(len(x)) + 0.00035 * RATE * np.sin(2 * np.pi * 0.75 * t) * 0.5, np.arange(len(x)), x)
    x = band(x, 55, 8200)
    ticks = band((dice.random(len(x)) > 0.99994) * dice.uniform(-1, 1, len(x)), 700, 7000) * 5
    hiss = band(dice.normal(0, 1, len(x)), 500, 7000)
    return x + (hiss * (1 + 0.25 * np.sin(2 * np.pi * 0.75 * t)) + ticks) * noise


def loudness(x):
    said = subprocess.run(["ffmpeg", "-nostdin", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-af", "ebur128", "-f", "null", "-"],
                          input=x.astype(np.float32).tobytes(), capture_output=True).stderr.decode()
    return float(said.rsplit("I:", 1)[1].split("LUFS")[0])


def press(path, x, level=-18.0, quality=1.0):
    for _ in range(2):
        x = x * 10 ** ((level - loudness(x)) / 20)
        x = np.tanh(x / 0.85) * 0.85
    path.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis",
                    "-q:a", str(quality), str(path)], input=x.astype(np.float32).tobytes(), check=True)
    return x
