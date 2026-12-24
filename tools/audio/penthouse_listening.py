#!/usr/bin/env python3
"""Sounds and records for the penthouse's listening room.

  tools/audio/penthouse_listening.py              Make what is missing
  tools/audio/penthouse_listening.py NAME ...     Make these again

The old records come from the Library of Congress National Jukebox and George
Blood's transfers on archive.org. All were recorded and sold before 1926, so
their protection in the United States has ended. Needs curl and ffmpeg.
"""
import subprocess
import sys
import tempfile
from pathlib import Path

import soundfile
from synth import *

ARCHIVE = "https://archive.org/download/"
# Name: (address, on archive.org unless it says otherwise, first second, last second)
RECORDS = {
    "flaxen_hair": ("78_a-la-fille-aux-cheveux-de-lin-the-maiden-with-flaxen-hair-b-mnestrels-mins_gbia0519434a/"
                    "(a)%20La%20Fille%20aux%20Cheveux%20de%20Lin%20(The%20Maide%20-%20Alfred%20Cortot.flac", 2.2, 96.0),
    "arabesque": ("loc-jukebox-131743-first-arabesque/jukebox-131743_first-arabesque.mp3", 0.6, 181.0),
    "sarabande": ("https://tile.loc.gov/storage-services/service/mbrsrs/mbrsjukebox/ucsb_col_a5782_01_37259_01/"
                  "ucsb_col_a5782_01_37259_01.mp3", 0.8, 219.0),
    "reverie": ("78_traumerei-reverie_mischa-elman-schumann-josef-bonime_gbia0010554a/"
                "Traumerei%20(Reverie)%20-%20Mischa%20Elman%20-%20Schumann.flac", 1.0, 173.0),
    "mazurka": ("loc-jukebox-38676-mazurka-in-c-sharp-minor-op-63-no-3/"
                "jukebox-38676_mazurka-in-c-sharp-minor-op-63-no-3.mp3", 0.0, 118.0),
    "all_alone": ("loc-jukebox-71232-all-alone-waltz/jukebox-71232_all-alone-waltz.mp3", 0.0, 194.0),
    "tin_roof": ("loc-jukebox-68232-tin-roof-blues/jukebox-68232_tin-roof-blues.mp3", 6.0, 179.0),
}
MUSIC = OUT.parent / "music" / "penthouse"


def cut_record(name):
    """Takes off rumble and hiss above the music, but keeps the crackle."""
    address, start, end = RECORDS[name]
    MUSIC.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        raw = Path(folder) / "raw"
        address = address if address.startswith("https:") else ARCHIVE + address
        subprocess.run(["curl", "-sSfL", "-o", str(raw), address], check=True)
        length = end - start
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-ss", str(start), "-t", str(length), "-i", str(raw), "-af",
                        "highpass=f=70,lowpass=f=5200,afftdn=nr=9:nf=-32,loudnorm=I=-19:TP=-2:LRA=14,"
                        f"afade=t=in:d=0.3,afade=t=out:st={length - 1.5}:d=1.5",
                        "-ar", "24000", "-ac", "1", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "2",
                        str(MUSIC / f"{name}.ogg")], check=True)


# "Dinner for Two", a slow waltz in F. The second player's part was never recorded.

TEMPO = 82
CHORDS = [(41, [60, 64, 69]), (38, [60, 65, 69]), (43, [58, 62, 65]), (36, [58, 64, 67]),
          (45, [60, 64, 67]), (38, [60, 65, 69]), (43, [58, 62, 65]), (36, [58, 64, 67]),
          (41, [60, 64, 69]), (41, [60, 63, 69]), (46, [62, 65, 69]), (46, [61, 65, 67]),
          (36, [60, 65, 69]), (38, [60, 66, 69]), (43, [58, 62, 65]), (41, [60, 65, 69])]
TUNE = [(0, 69, 2), (2, 72, 1), (3, 77, 2), (5, 76, 1), (6, 74, 3), (9, 70, 2), (11, 72, 1), (12, 76, 2), (14, 74, 1),
        (15, 72, 2), (17, 69, 1), (18, 67, 2), (20, 70, 1), (21, 72, 3), (24, 69, 2), (26, 72, 1), (27, 77, 2), (29, 79, 1),
        (30, 81, 3), (33, 79, 2), (35, 77, 1), (36, 76, 2), (38, 72, 1), (39, 74, 2), (41, 69, 1), (42, 70, 2), (44, 64, 1), (45, 65, 3)]


def waltz(start, loud=1.0):
    notes = []
    for bar, (root, chord) in enumerate(CHORDS):
        beat = start + bar * 3
        notes.append((beat, root, 2.6, 0.5 * loud))
        for step in (1, 2):
            notes += [(beat + step + 0.02 * i, note, 0.8, 0.2 * loud) for i, note in enumerate(chord)]
    return notes


def tune(start, up=0, loud=0.6, first=0, last=48):
    return [(start + at, note + up, length, loud) for at, note, length in TUNE if first <= at < last]


def hum(note, seconds, loud, slip=0.0):
    """A closed mouth: a soft buzz through a nose."""
    f, t = hertz(note), times(seconds + 0.25)
    wobble = 1 + 0.006 * np.sin(2 * np.pi * 4.7 * t) * np.minimum(t / 0.7, 1) + slip * np.exp(-t * 9)
    phase = 2 * np.pi * np.cumsum(f * wobble) / RATE
    buzz = sum(np.sin(k * phase + k) / k ** 1.25 for k in range(1, 14))
    x = band(buzz, 90, 420) + band(buzz, 900, 1300) * 0.12 + band(noise(len(t) / RATE)[: len(t)], 300, 1500) * 0.012
    return shape(x * loud * 0.7, 0.12, 0.22)


def old_disc(x, seconds_a_turn=0.77, hiss=0.012, clicks=9, high=5200):
    """Wow, surface noise and a few scratches."""
    t = np.arange(len(x)) / RATE
    x = np.interp(t + 0.0011 * np.sin(2 * np.pi * t / seconds_a_turn), t, x)
    x = band(x, 90, high) / (np.max(np.abs(x)) + 1e-9)
    return x + surface(len(x) / RATE, hiss, clicks)[: len(x)]


def surface(seconds, hiss=0.012, clicks=9):
    n = int(seconds * RATE) + 1
    out = band(dice.normal(0, 1, n), 300, 5000) * hiss
    for _ in range(int(seconds * clicks)):
        at, size = int(dice.uniform(0, n - 400)), dice.uniform(0.1, 1) ** 4 * 0.16
        out[at:at + 300] += decay(band(dice.uniform(-1, 1, 300), 700, 6000), 0.003) * size * 3
    return out


def strip(instrument, notes, beats, tempo=TEMPO):
    return play(instrument, notes, tempo, beats)


def dinner_for_two():
    beats = 6 + 48 * 3 + 12
    keys = [(0, 53, 5, .4), (1, 60, 4, .25), (2, 65, 4, .25), (3, 48, 3, .4), (4, 58, 2, .22), (5, 64, 2, .22)]
    keys += waltz(6) + tune(6) + waltz(54) + tune(54, loud=0.5) + tune(54, -12, 0.25)
    # Third time round only the accompaniment plays, and it waits.
    keys += waltz(102, 0.85) + [(150, 41, 8, .4), (151, 60, 8, .2), (152, 65, 8, .2), (153, 69, 8, .2), (156, 77, 6, .14)]
    bows = [(54 + bar * 3, note - 12, 2.9, 0.1) for bar, (_, chord) in enumerate(CHORDS) for note in chord[1:]]
    x = strip(piano, keys, beats) + strip(strings, bows, beats) * 0.6
    quiet = strip(hum, tune(102, -12, 0.16, 39), beats)
    return old_disc(room(x + quiet, 1.4, 0.25, 3000), clicks=5)


def the_room():
    """What the room sounded like once, or sounds like now. Best at 33."""
    def step(i, name="hard"):
        x, rate = soundfile.read(OUT / f"step_{name}_{i % 8}.ogg")
        x = x if x.ndim == 1 else x[:, 0]
        return x if rate == RATE else np.interp(np.arange(0, len(x), rate / RATE), np.arange(len(x)), x)
    def walk(start, count, near, far, pace=0.62):
        out = []
        for i in range(count):
            loud = near + (far - near) * i / max(count - 1, 1)
            out.append((start + i * pace + dice.uniform(-0.03, 0.03), step(int(dice.integers(8))), loud))
        return out
    with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-ss", "40", "-t", "44", "-i", str(MUSIC / "all_alone.ogg"),
                        "-ar", str(RATE), "-ac", "1", raw.name], check=True)
        song, _ = soundfile.read(raw.name)
    song = band(shape(song / np.max(np.abs(song)), 0.05, 0.06), 350, 1900)
    creak = lambda f, s: band(decay(sine(slide(f, f * 0.7, s) + 12 * np.sin(np.arange(int(s * RATE)) / 900), s), s, 0.05) + noise(s) * 0.1, 200, 1500)
    humming = strip(hum, tune(0, -12, 0.5, 0, 24), 27, 70)
    pieces = walk(3, 9, 0.12, 0.7) + [
        (9.6, creak(310, 0.5), 0.12), (12.0, breath(1.6), 0.1), (15.5, penthouse_needle_down(), 0.5), (16.4, song, 0.3),
        (16.0, surface(45, 0.02, 7), 0.5), (31.0, humming, 0.2), (60.2, penthouse_needle_up(), 0.55)]
    pieces += walk(63.5, 5, 0.6, 0.5) + [(70, creak(250, 0.7), 0.13)] + walk(74, 12, 0.35, 1.0, 0.95)
    # They stop right behind the couch.
    pieces += [(88, breath(2.0), 0.16), (92, breath(2.2), 0.2), (96, hum(69, 1.5, 0.5), 0.25), (97.45, hum(72, 0.8, 0.5), 0.25), (98.2, hum(77, 1.9, 0.5), 0.25)]
    x = room(mix(106, *pieces), 0.9, 0.35, 2600, tail=False)
    x += band(dice.normal(0, 1, len(x)), 60, 260) * 0.02
    return shape(old_disc(x, 1.8, 0.010, 3, 4200), 0.5, 1.0)


def breath(seconds):
    t = times(seconds)
    return band(noise(seconds), 500, 1900) * np.sin(np.pi * t / seconds) ** 2


ORIGINALS = {"dinner_for_two": (dinner_for_two, 0.8), "the_room": (the_room, 0.75)}


# Small sounds.

def penthouse_needle_down():
    return mix(0.7, (0, decay(band(noise(0.1), 80, 900), 0.05), 1), (0.05, decay(band(noise(0.06), 1500, 6000), 0.01), 0.5),
               (0.09, shape(surface(0.6, 0.05, 40), 0.02, 0.3), 1.0))


def penthouse_needle_up():
    return mix(0.4, (0, decay(band(noise(0.12), 900, 5000), 0.04), 0.7), (0.12, ring(420, WOOD, 0.2), 0.35))


def loop_penthouse_crackle():
    """The empty last groove, 78 turns a minute."""
    turn, count = 60 / 78, 6
    x = surface(turn * count + 0.5, 0.02, 14)
    x = seamless(x, 0.5)[: int(turn * count * RATE)]
    tick = decay(band(noise(0.06), 200, 3000), 0.02)
    return x + mix(len(x) / RATE, *[(0.2 + i * turn, tick, 0.35) for i in range(count)], *[(0.31 + i * turn, tick, 0.14) for i in range(count)])[: len(x)]


def penthouse_metronome():
    return mix(0.25, (0, ring(1150, WOOD, 0.2), 1), (0, decay(band(noise(0.05), 1800, 7000), 0.008), 0.8), (0, ring(330, WOOD, 0.2), 0.5))


def penthouse_wind():
    return mix(1.0, *[(i * 0.075, decay(band(noise(0.05), 1400 + 60 * i, 6000), 0.012), dice.uniform(0.6, 1)) for i in range(12)])


def penthouse_box_lid():
    return mix(0.4, (0, ring(700, WOOD, 0.2), 0.8), (0.07, decay(band(noise(0.1), 300, 2500), 0.05), 0.4))


def comb(note, seconds, loud):
    return shape(ring(hertz(note), [(1, 1, 1.5), (2.0, 0.18, 0.6), (5.4, 0.25, 0.12), (8.9, 0.1, 0.05)], 1.8) * loud, 0.001, 0.4)


def loop_penthouse_music_box():
    notes = tune(0, 12, 0.6)
    for bar, (_, chord) in enumerate(CHORDS):
        notes += [(bar * 3 + 0.0, chord[0] + 12, 1, .26), (bar * 3 + 1, chord[1] + 12, 1, .2), (bar * 3 + 2, chord[2] + 12, 1, .2)]
    # Two teeth of the comb are missing.
    notes = [n for n in notes if n[1] not in (86, 91)]
    return echo_loop(strip(comb, notes, 48, 88), 0.4, 0.15, 5000)


def loop_penthouse_static():
    x = band(noise(7), 300, 6000) * (0.6 + 1.6 * band(noise(7), high=3)) + sine(slide(900, 1300, 7), 7) * 0.012
    for _ in range(26):
        i = int(dice.uniform(0, 6.5) * RATE)
        x[i:i + 2000] += decay(band(noise(2000 / RATE), 500, 7000), 0.02) * dice.uniform(0.3, 1.6)
    return seamless(x, 1.0)


def loop_penthouse_band():
    """A hotel band in a ballroom, a long way off."""
    keys, low, reeds, horn = [], [], [], []
    for turn in range(2):
        for bar, (root, chord) in enumerate(CHORDS):
            b = turn * 64 + bar * 4
            keys += [(b + s, n, 0.5, 0.3) for s in (1, 3) for n in chord]
            low += [(b, root - 0, 1.5, 0.8), (b + 2, root + 7 if root < 43 else root - 5, 1.5, 0.7)]
            reeds += [(b, n - 12, 3.6, 0.2) for n in chord] if turn else [(b + s, n - 12, 0.4, 0.3) for s in (0, 1.5, 2.5) for n in chord]
    four = lambda turn: [(turn * 64 + at // 3 * 4 + (at % 3) * 1.33, n, l * 1.3, 0.6) for at, n, l in TUNE]
    horn, lead = four(0), [(a, n + 0, l, w * 0.8) for a, n, l, w in four(1)]
    beats, tempo = 128, 138
    x = play(piano, keys, tempo, beats) * 0.7 + play(bass, low, tempo, beats) * 0.7 + play(clarinet, reeds, tempo, beats) * 0.35
    x += play(muted_trumpet, horn, tempo, beats) + play(clarinet, lead, tempo, beats) * 0.7
    beat = 60 / tempo
    x += mix(len(x) / RATE, *[(i * beat, brush(0.09, 0.16 if i % 2 else 0.07), 1) for i in range(beats)])[: len(x)]
    return band(echo_loop(x, 1.8, 0.5, 2400), 350, 2700)


def loop_penthouse_carrier():
    """A station that has stopped sending, but not switched off."""
    t = times(6)
    x = np.sin(2 * np.pi * 100 * t) * 0.3 + np.sin(2 * np.pi * 200 * t) * 0.15
    return x + seamless(band(noise(7), 300, 1800), 1.0) * (0.12 + 0.1 * np.sin(2 * np.pi * t / 3) ** 6)


def _cello(note):
    seconds = 2.2
    f, t = hertz(note), times(seconds)
    x = pluck(note, seconds - 0.4, 1.0)[: len(t)]
    body = band(x, 80, 260) * 1.1 + band(x, 260, 900) * 0.8 + band(x, 900, 3000) * 0.35
    return room(body * np.exp(-t * 1.3), 0.5, 0.18, 2500, tail=False)


def penthouse_cello_c():
    return _cello(36)


def penthouse_cello_g():
    return _cello(43)


def penthouse_cello_d():
    return _cello(50)


def penthouse_cello_a():
    return _cello(57)


def penthouse_hum_answer():
    """The next four bars, hummed from another room."""
    return band(room(strip(hum, tune(-6, -12, 0.6, 6, 18) + [(12, 65, 3, 0.4)], 16, 66), 1.8, 0.6, 1600), 90, 1500)


def penthouse_sip():
    return mix(0.8, (0, band(noise(0.35), 1200, 5000) * np.linspace(0, 1, int(0.35 * RATE)) ** 2, 0.35), (0.62, ring(1900, GLASS, 0.15), 0.4))


LOUD = {"loop_penthouse_static": 0.35, "loop_penthouse_crackle": 0.45, "loop_penthouse_carrier": 0.35, "penthouse_hum_answer": 0.45}
SMALL = {"loop_penthouse_music_box": 0, "loop_penthouse_band": 0}


def main():
    wanted = sys.argv[1:]
    for name in [*RECORDS, *ORIGINALS]:
        if (wanted and name in wanted) or (not wanted and not (MUSIC / f"{name}.ogg").exists()):
            if name in RECORDS:
                cut_record(name)
            else:
                make, loud = ORIGINALS[name]
                save(f"../music/penthouse/{name}", make(), loud, 1, "aresample=24000,asetrate=24000")
            print("made", name)
    here = [name for name in globals() if name.startswith(("penthouse_", "loop_penthouse_"))]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), LOUD.get(name, 0.7), SMALL.get(name, 1))
            print("made", name)


if __name__ == "__main__":
    main()
