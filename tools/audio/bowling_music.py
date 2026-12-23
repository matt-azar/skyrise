#!/usr/bin/env python3
"""Cuts the jukebox's records and makes the sounds of the lounge's music corner.

  tools/audio/bowling_music.py                    Make whatever is missing
  tools/audio/bowling_music.py bowling_music_tuesday   Make these again

RECORDS are other people's recordings, all CC0 or in the public domain in the
United States; docs/assets.csv has the pages they come from. Downloads are kept
in $SKYRISE_RECORDS, or a folder in ~/.cache. The rest is made here.
"""
import os
import re
import subprocess
import sys
import tempfile
import time
import urllib.request
from pathlib import Path

import soundfile

import synth
from synth import *

CACHE = Path(os.environ.get("SKYRISE_RECORDS", Path.home() / ".cache/skyrise-tools/records"))
ARCHIVE = "https://archive.org/download/"
MUSIC = "https://freemusicarchive.org/music/"
CONGRESS = "https://tile.loc.gov/storage-services/master/mbrsrs/mbrsjukebox/"
FREESOUND = "https://freesound.org/s/"

LEVEL = -20.0  # LUFS, for every record alike.
# Scratches and hiss go down, not away: these are meant to sound like old records.
OLD = "highpass=f=90,adeclick=t=4,afftdn=nr=10:nf=-32,lowpass=f=6000"
# What a paper speaker in a wooden cabinet does to a clean recording.
CABINET = ("highpass=f=65,equalizer=f=160:t=q:w=0.8:g=2.5,equalizer=f=2600:t=q:w=1:g=-1.5,"
           "acompressor=threshold=-20dB:ratio=2:attack=20:release=250,lowpass=f=9000")

# name: (address, start, end, fade in, fade out, filters, sample rate)
RECORDS = {
    "see_you": (ARCHIVE + "ill-see-you-in-my-dreams-t-0-ezkz-piz-fa/I%27ll%20See%20You%20in%20My%20Dreams%20%5BT0EZKzPIzFA%5D.wav",
                0, 160, 0.05, 8, OLD, 32000),
    "rhapsody": (CONGRESS + "ucsb_victor_55225_01_c30173_02/ucsb_victor_55225_01_c30173_02.wav", 57.4, 203, 0.4, 7, OLD, 32000),
    "tin_roof": (ARCHIVE + "78_tin-root-blues_new-orleans-rhythm-kings_gbia0243728a/Tin%20Root%20Blues%20-%20New%20Orleans%20Rhythm%20Kings.flac",
                 2.4, 160, 0.3, 8, OLD, 32000),
    "down_hearted": (CONGRESS + "ucsb_col_a3844_01_80863_05/ucsb_col_a3844_01_80863_05.wav", 2.4, 160, 0.2, 7, OLD, 32000),
    "wailana": (ARCHIVE + "78_wailana-drowsy-waters_ferera-franchini_gbia0105610a/Wailana%20%28Drowsy%20Waters%29%20-%20Ferera%20%26%20Franchini.flac",
                4, 160, 0.3, 8, OLD, 32000),
    "martini": (MUSIC + "Frederic_Lardon_feat_Laura_Palme/Jazz__la_cool_pour_les_vacances__la_messe_comme_si_on_tait__ct_de_toi/"
                "Frederic_Lardon_feat_Laura_Palme_-__09_Dans_le_verre_de_Martini/", 0, 133, 0.02, 1.5, CABINET, 44100),
    "balade": (MUSIC + "Frederic_Lardon_feat_Laura_Palme/Jazz__la_cool_pour_les_vacances__la_messe_comme_si_on_tait__ct_de_toi/"
               "Frederic_Lardon_feat_Laura_Palme_-__03_Dans_la_petite_balade_sous_la_pluie/", 0, 120, 0.02, 2, CABINET, 44100),
    "nova_serenade": (MUSIC + "John_Bartmann/picnic-on-the-seine-euro-vacation-sounds/nova-serenade/", 0, 140.5, 0.02, 1, CABINET, 44100),
    "mellow_cafe": (MUSIC + "John_Bartmann/picnic-on-the-seine-euro-vacation-sounds/mellow-cafe-vibe/", 0, 99.4, 0.02, 1, CABINET, 44100),
    "ss_tipsy": (ARCHIVE + "CallItDone/SsTipsy.mp3", 1.8, 132.6, 0.05, 3, CABINET, 44100),
    "tequila_moonrise": (ARCHIVE + "TequilaMoonrise-IHateMyselfAndIWantToTieAndDye/Tequila%20Moonrise%20-%20I%20hate%20myself%20and%20"
                         "I%20want%20to%20tie%20and%20dye%20-%2004%20Tequila%20Moonrise.flac", 3, 142.5, 2.5, 3,
                         "afftdn=nr=14:nf=-38,equalizer=f=2580:t=q:w=3:g=-6," + CABINET, 44100),
}
OWN_RECORDS = ["bowling_music_paper_lagoon", "bowling_music_tuesday"]


def download(address):
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / re.sub(r"\W+", "_", address)[-120:]
    if not path.exists():
        headers = {"User-Agent": "skyrise-assets/1.0"}
        time.sleep(2)  # These are free sites. Go gently.
        get = lambda url: urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=300).read()
        file = address
        if address.startswith(MUSIC):
            file = re.search(r'"playbackUrl":"([^"]+)"', get(address).decode().replace("&quot;", '"'))[1].replace("\\/", "/")
        elif address.startswith(FREESOUND):
            file = re.search(r"https://cdn\.freesound\.org/previews/[^\"']+-hq\.mp3", get(address).decode())[0]
        path.write_bytes(get(file))
    return path


def decode(path, start=0.0, end=None, filters="anull", rate=RATE):
    cut = ["-ss", str(start)] + (["-to", str(end)] if end else [])
    raw = subprocess.run(["ffmpeg", "-nostdin", "-v", "quiet", *cut, "-i", str(path), "-map", "0:a:0", "-af", filters,
                          "-ac", "1", "-ar", str(rate), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(float)


def loudness(x, rate):
    with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
        soundfile.write(raw.name, x, rate, subtype="FLOAT")
        said = subprocess.run(["ffmpeg", "-nostdin", "-i", raw.name, "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", said)[-1])


def press(name, x, rate, quality):
    """Saves a record at the same loudness as all the others."""
    for _ in range(2):  # The limiter takes a little off, so measure again.
        x = x * 10 ** ((LEVEL - loudness(x, rate)) / 20)
        x = np.tanh(x / 0.8) * 0.8
    with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
        soundfile.write(raw.name, x, rate)
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", raw.name, "-map_metadata", "-1", "-c:a", "libvorbis",
                        "-q:a", str(quality), str(OUT / f"{name}.ogg")], check=True)


def cut_record(name):
    address, start, end, fade_in, fade_out, filters, rate = RECORDS[name]
    x = decode(download(address), start, end, filters, rate)
    x[:int(fade_in * rate)] *= np.linspace(0, 1, int(fade_in * rate)) ** 2
    n = int(fade_out * rate)
    x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 1.5
    press("bowling_music_" + name, x, rate, 1 if rate == 32000 else 0)


# Records of our own

def drum_skin(pitch, seconds=0.35, loud=1.0):
    return (decay(sine(slide(pitch * 1.25, pitch, seconds, 0.3), seconds), seconds * 0.7) + decay(band(noise(seconds), 400, 3000), 0.02) * 0.4) * loud


def bird(start, end, seconds, turns):
    t = times(seconds)
    x = sine(slide(start, end, seconds) + 260 * np.sin(2 * np.pi * turns * t), seconds)
    return shape(x, 0.02, 0.05) * (0.7 + 0.3 * np.sin(2 * np.pi * turns * t))


def bowling_music_paper_lagoon():
    """Vibraphone, bongos and rubber birds: a tropical island as imagined on the ninth floor."""
    tempo, beat = 92, 60 / 92
    a = [(38, [62, 65, 69, 71]), (38, [62, 65, 69, 71]), (39, [62, 67, 70, 74]), (39, [62, 67, 70, 74]),
         (43, [62, 65, 70, 76]), (45, [61, 67, 70, 76]), (38, [62, 65, 69, 71]), (38, [62, 65, 69, 71])]
    b = [(46, [62, 65, 69, 74]), (46, [62, 65, 69, 74]), (45, [60, 64, 67, 72]), (45, [60, 64, 67, 72]),
         (43, [58, 62, 65, 69]), (36, [58, 64, 67, 74]), (41, [57, 60, 64, 69]), (45, [61, 65, 67, 73])]
    tune_a = [(0, 74, 1.5), (1.5, 77, .5), (2, 81, 2), (4, 80, 1), (5, 81, .5), (5.5, 77, 2.5), (8, 79, 1.5), (9.5, 82, .5), (10, 86, 2), (12, 84, 1), (13, 82, 3),
              (16, 81, 1.5), (17.5, 79, .5), (18, 76, 2), (20, 73, 1), (21, 76, 1), (22, 79, 1), (23, 76, 1), (24, 77, 1.5), (25.5, 76, .5), (26, 74, 6)]
    tune_b = [(0, 86, 3), (3, 84, 1), (4, 81, 1.5), (5.5, 77, 2.5), (8, 84, 3), (11, 83, 1), (12, 79, 1.5), (13.5, 76, 2.5),
              (16, 82, 1.5), (17.5, 81, .5), (18, 77, 2), (20, 76, 1), (21, 74, 1), (22, 70, 2), (24, 72, 3), (27, 69, 1), (28, 73, 2), (30, 77, 2)]
    form = [("intro", a[:4]), ("a", a), ("a2", a), ("b", b), ("a", a), ("out", a[6:] + a[6:])]
    keys, low, lead, shimmer, bar = [], [], [], [], 0
    for part, chords in form:
        for i, (root, notes) in enumerate(chords):
            at = (bar + i) * 4
            low += [(at, root, 1.4, .8), (at + 1.5, root + 7, .5, .5), (at + 2, root + 12, .9, .6), (at + 3, root + 7, .9, .6)]
            if part != "intro":
                keys += [(at + s + 0.02 * k, n, 1.2, .2) for s in (0.5, 2.5) for k, n in enumerate(notes)]
            if part in ("intro", "out"):
                shimmer += [(at + s * 0.5, notes[[0, 1, 2, 3, 2, 1, 2, 3][s]] + 12, 1, .3 - .02 * s) for s in range(8)]
        lead += [(bar * 4 + s, n, l, .62) for s, n, l in {"a": tune_a, "b": tune_b}.get(part, [])]
        if part == "a2":  # A little variation the second time: the tune an octave down, with answers above.
            lead += [(bar * 4 + s, n - 12, l, .6) for s, n, l in tune_a]
            shimmer += [(bar * 4 + s + off, n, .5, .22) for s in (6.5, 14, 22.5, 28) for off, n in ((0, 86), (.25, 89), (.5, 93))]
        bar += len(chords)
    beats = bar * 4
    span = beats * beat + 6
    lay = lambda instrument, notes: np.concatenate([play(instrument, notes, tempo, beats + 8), silence(1)])[: int(span * RATE)]
    x = lay(vibes, lead) * 0.75 + lay(vibes, shimmer) * 0.5 + lay(bass, low) * 0.6 + lay(piano, keys) * 0.55
    hits = []
    pattern = [(0, 210, .5), (.5, 320, .25), (1, 320, .4), (1.5, 210, .2), (2, 210, .45), (2.5, 320, .3), (2.75, 320, .2), (3, 330, .45), (3.5, 150, .5)]
    for i in range(1, bar - 1):
        hits += [((i * 4 + s) * beat + dice.uniform(0, .008), drum_skin(p, 0.28), l * .55 * dice.uniform(.8, 1.1)) for s, p, l in pattern]
        hits += [((i * 4 + s) * beat, brush(0.07, .5), .16) for s in (0, 1, 2, 3)]
    for at in (1.2, 4.6, 12.0, 31.5, 47.2, 63.0, 84.4, 92.0):
        kind = int(at * 10) % 3
        call = [bird(2300, 1700, 0.35, 9), bird(1500, 2600, 0.22, 3), bird(3100, 2900, 0.5, 16)][kind]
        hits += [(at + j * 0.4, call, 0.09 - 0.02 * j) for j in range(3)]
    x += mix(span, *[(s, y, l) for s, y, l in hits if s < span - 1])
    x = room(band(x, 60, 8000), 1.9, 0.4, 3200)[: int(span * RATE)]
    x = x[: -int(3.4 * RATE)]
    x[-RATE * 4:] *= np.linspace(1, 0, RATE * 4) ** 1.5
    press("bowling_music_paper_lagoon", x, RATE, 0)


def bed(numbers, seconds, joint=2.5):
    """One long murmur out of short recordings, each fading into the next."""
    out = silence(seconds + 40)
    at = 0.0
    ramp = np.sqrt(np.linspace(0, 1, int(joint * RATE)))
    i = 0
    while at < seconds:
        number, start, end = numbers[i % len(numbers)]
        x = decode(download(FREESOUND + number + "/"), start, end, "highpass=f=170,lowpass=f=7000")
        x = x / (np.sqrt(np.mean(x ** 2)) + 1e-9) * 0.1
        x[:len(ramp)] *= ramp
        x[-len(ramp):] *= ramp[::-1]
        place = int(at * RATE)
        out[place:place + len(x)] += x
        at += len(x) / RATE - joint
        i += 1
    return out[: int(seconds * RATE)]


def bowling_music_tuesday():
    """This room with everybody in it, until a door closes."""
    length, shut = 92.0, 86.4
    clip = lambda number, start, end, extra="anull": decode(download(FREESOUND + number + "/"), start, end, "highpass=f=140," + extra)
    level = lambda x, loud: x / (np.max(np.abs(x)) + 1e-9) * loud
    talk = bed([("675070", 0.5, 20), ("675184", 0.3, 18), ("480724", 4.5, 18), ("675182", 0.3, 19.5), ("675041", 1, 28)], length)
    talk = talk * (0.85 + 0.25 * band(noise(length), high=0.2, order=1) / 0.01)
    talk = np.clip(talk, -0.6, 0.6)
    far = lambda x: room(band(x, 60, 1100), 1.4, 0.6, 1000, tail=False)
    lanes = silence(length)
    for at, start, end in ((3, 0.6, 9), (17, 24.5, 33), (33, 43, 51), (52, 0.6, 9), (69, 24.5, 32)):
        y = shape(level(clip("675333", start, end), 1.0), 0.3, 0.8)
        lanes += mix(length, (at, y, 0.3))
    laughs = mix(length, (9.5, shape(level(clip("486183", 11, 17), 1), .3, .8), .22), (26, shape(level(clip("486177", 1, 8), 1), 1, 1.5), .16),
                 (41.5, shape(level(clip("675070", 21.5, 26), 1), .15, 1), .26), (58, shape(level(clip("486183", 19.5, 25), 1), .3, 1), .24),
                 (66, shape(level(clip("480806", .2, 6), 1), .4, 1.2), .15))
    glasses = mix(length, *[(at, level(clip("850373", s, s + 1.2), 1), loud) for at, s, loud in
                            ((6.2, 1.1, .1), (14.8, 3.1, .07), (22.1, 6.1, .12), (37.4, 8.3, .08), (38.0, 1.1, .06), (55.3, 10.8, .1), (71.2, 13, .07), (78.5, 15.3, .06))],
                  *[(at, ring(dice.uniform(1900, 3300), GLASS, 0.5), 0.02) for at in (11, 19.4, 30.2, 46.6, 49, 62.7, 75.1)])
    # Somebody at the piano plays the lagoon tune from memory, and stops where they always stop.
    tune = [(0, 74, 1.4), (1.6, 77, .5), (2.1, 81, 2), (4.3, 80, .9), (5.3, 81, .5), (5.8, 77, 2.4), (8.6, 79, 1.4), (10.2, 82, .5), (10.7, 86, 2.2), (13.1, 84, 1), (14.2, 82, 2.8),
            (17.4, 81, 1.4), (19, 79, .5), (19.5, 76, 2), (21.8, 73, 1), (22.9, 76, 1), (24, 79, 1), (25.1, 76, 1.2), (26.6, 77, 1.5), (28.3, 76, .6), (29, 74, 3)]
    left = [(0, 50, 57, 65), (4.3, 50, 57, 65), (8.6, 51, 58, 67), (13.1, 51, 58, 67), (17.4, 43, 58, 65), (21.8, 45, 55, 61), (26.6, 38, 57, 65)]
    notes = [(s + dice.uniform(0, .06), n, l, dice.uniform(.4, .6)) for s, n, l in tune]
    notes += [(s + k * .09, n, 3.2, .32) for s, *chord in left for k, n in enumerate(chord)]
    again = [(s + 38, n, l, v) for s, n, l, v in notes if s < 24.5]
    keys = play(piano, notes + again, 76, 110)
    keys = np.concatenate([silence(12), room(band(keys, 90, 3800), 1.3, 0.5, 2600)])[: int(length * RATE)]
    x = band(talk, high=3600) * 0.36 + lanes * 0.75 + laughs * 1.25 + glasses * 1.4 + keys / np.max(np.abs(keys)) * 0.25
    x = np.concatenate([x, silence(1)])[: int(length * RATE)]
    lanes_far = far(x)
    # The elevator arrives, people turn to look, and the door shuts on all of it.
    t = times(length)
    hush = np.interp(t, [0, 78.6, 80.5, 84.5, shut], [1, 1, 0.55, 0.35, 0.3])
    x = x * hush
    ding = decode(OUT / "elevator_ding.ogg")
    door = decode(OUT / "door_close.ogg")
    open_part = np.interp(t, [0, 1.2, shut - 0.05, shut + 0.06], [0, 1, 1, 0])
    behind = np.interp(t, [0, shut, shut + 0.08, shut + 0.9, length], [0, 0, 0.16, 0, 0])
    x = room(x, 1.0, 0.18, 3500, tail=False) * open_part + lanes_far * behind
    x += mix(length, (78.4, band(ding, 300, 4000), 0.1), (shut - 0.04, band(door, high=2500), 0.5))
    x += needle_noise(length, 0.0035)
    x[-RATE:] *= np.linspace(1, 0, RATE)
    press("bowling_music_tuesday", band(x, 90, 6500), RATE, 0)


# The machine

def needle_noise(seconds, loud=0.02):
    hiss = band(noise(seconds), 700, 7000) * 0.35
    ticks = band((dice.random(int(seconds * RATE)) > 0.99985) * dice.uniform(-1, 1, int(seconds * RATE)), 600, 8000) * 18
    turn = 1 + 0.3 * np.sin(2 * np.pi * 0.75 * times(seconds))
    return (hiss * turn + ticks) * loud


def bowling_music_needle():
    thump = decay(sine(slide(95, 50, 0.2), 0.2), 0.15) + decay(band(noise(0.2), 200, 2500), 0.05)
    crackle = shape(needle_noise(2.2, 1.0), 0.05, 0.9)
    return mix(2.3, (0.02, thump, 0.8), (0.1, crackle, 0.7), (0.32, decay(band(noise(0.1), 500, 5000), 0.02), 0.7))


def bowling_music_carousel():
    """The rack of records turning, a click for each one that goes by."""
    seconds = 1.9
    motor = (sine(118, seconds) * 0.2 + band(np.sign(sine(59, seconds)), 100, 900) * 0.1 + band(noise(seconds), 200, 1500) * 0.12)
    clicks = [(0.08 + i * 0.105, decay(band(noise(0.06), 900, 5000), 0.015), dice.uniform(0.35, 0.55)) for i in range(16)]
    return mix(2.1, (0, shape(motor, 0.12, 0.2), 1), *clicks, (1.82, decay(band(noise(0.15), 150, 1800), 0.06), 0.9))


def bowling_music_arm():
    motor = shape(sine(slide(150, 172, 0.7), 0.7) * 0.15 + band(noise(0.7), 300, 1600) * 0.1, 0.05, 0.1)
    return mix(1.2, (0, decay(band(noise(0.08), 400, 3000), 0.03), 0.7), (0.05, motor, 1), (0.74, ring(420, METAL, 0.3), 0.25),
               (0.76, decay(band(noise(0.12), 150, 1400), 0.05), 0.9))


def bowling_music_select():
    return mix(0.6, (0, decay(band(noise(0.06), 700, 4500), 0.015), 0.9), (0.09, decay(band(noise(0.08), 200, 1600), 0.03), 0.8),
               (0.13, ring(1180, GLASS, 0.4), 0.16))


def bowling_music_reject():
    slow = shape(sine(slide(170, 40, 0.8, 0.6), 0.8) * 0.4, 0.01, 0.2)
    return mix(1.0, (0, decay(band(noise(0.1), 300, 3500), 0.04), 1), (0.02, slow, 0.7), (0.6, decay(band(noise(0.1), 150, 900), 0.05), 0.5))


def bowling_music_flip():
    return mix(0.3, (0, decay(band(noise(0.05), 2000, 8000), 0.02), 0.6), (0.07, decay(band(noise(0.08), 700, 4000), 0.03), 1))


# The stage

def bowling_music_mic_tap():
    tap = decay(sine(slide(190, 90, 0.12), 0.12), 0.08) + decay(band(noise(0.12), 200, 1800), 0.03) * 0.6
    return room(mix(0.9, (0, tap, 1), (0.24, tap, 0.85)), 1.4, 0.5, 2200)


def bowling_music_mic_on():
    pop = decay(sine(slide(120, 45, 0.3), 0.3), 0.2)
    squeal = shape(sine(1180, 1.1) * np.linspace(0, 1, int(1.1 * RATE)) ** 2, 0.3, 0.25)
    return room(mix(1.8, (0, pop, 1), (0.35, squeal, 0.12)), 1.6, 0.4, 3000)


def bowling_music_mic_speak():
    """What is left of a word when the room has finished with it."""
    breath = shape(band(noise(0.35), 250, 1400) * (0.6 + 0.4 * np.sin(2 * np.pi * 7 * times(0.35))), 0.05, 0.15)
    return room(mix(3.0, *[(i * 0.42, band(breath, 200, 1600 - 300 * i), 0.6 ** i) for i in range(4)]), 1.6, 0.6, 1500)


def bowling_music_mic_answer():
    """Needs kokoro-onnx, like tools/audio/voices.py."""
    from kokoro_onnx import Kokoro
    folder = Path(os.environ.get("KOKORO", Path.home() / ".cache/skyrise-tools"))
    words, rate = Kokoro(str(folder / "kokoro-v1.0.onnx"), str(folder / "voices-v1.0.bin")).create(
        "It's always on, honey.", voice="af_nicole", speed=0.85, lang="en-us")
    words = np.interp(np.arange(0, len(words) / rate, 1 / RATE), np.arange(len(words)) / rate, words)
    return room(band(words, 280, 3600), 1.8, 0.5, 2200)


def bowling_music_mic_hum():
    t = times(3)
    return sum(np.sin(2 * np.pi * f * t) * a for f, a in ((60, 0.6), (120, 1), (180, .3), (240, .35), (360, .12))) + seamless(band(noise(3.5), 1500, 6000), 0.5) * 0.12


def wires(seconds, loud):
    return decay(band(noise(seconds), 1200, 9000), seconds * 0.8) * loud


def cymbal(seconds, fade, bright=1.0):
    x = sum(np.sign(sine(p, seconds, i)) * 0.2 for i, p in enumerate((317, 421, 536, 685, 812, 1093)))
    x = band(x, 5200, 15000) * bright + band(noise(seconds), 6000, 15000) * 0.4 + band(x, 2600, 5000) * 0.25
    return decay(x, fade, 0.001)


def bowling_music_kick():
    return mix(0.6, (0, decay(sine(slide(118, 52, 0.45, 0.3), 0.45), 0.36), 1), (0, decay(band(noise(0.03), 800, 3500), 0.01), 0.35))


def bowling_music_snare():
    body = decay(sine(slide(235, 188, 0.2), 0.2), 0.11) * 0.7 + decay(sine(331, 0.2), 0.06) * 0.3
    return room(mix(0.6, (0, body, 1), (0, wires(0.28, 0.8), 1)), 0.5, 0.15, 6000)


def bowling_music_rim():
    return room(mix(0.4, (0, ring(1650, WOOD, 0.15), 0.8), (0, decay(sine(420, 0.1), 0.04), 0.6), (0, wires(0.06, 0.2), 1)), 0.5, 0.15)


def bowling_music_hat():
    return cymbal(0.18, 0.07)


def bowling_music_hat_open():
    return cymbal(1.1, 0.75)


def bowling_music_ride():
    ping = ring(3150, [(1, .5, .5), (1.41, .4, .4), (1.93, .35, .3), (2.7, .2, .2)], 1.9)
    return mix(2.0, (0, ping, 0.5), (0, cymbal(1.9, 1.5, 0.6), 0.55), (0, decay(band(noise(0.02), 3000, 9000), 0.006), 0.5))


SHORT = 0.7
QUIET = {"bowling_music_mic_hum": 0.3, "bowling_music_flip": 0.4, "bowling_music_carousel": 0.5}


def main():
    synth.OUT.mkdir(parents=True, exist_ok=True)
    wanted = sys.argv[1:]
    needed = lambda name: name in wanted if wanted else not (OUT / f"{name}.ogg").exists()
    for name in RECORDS:
        if needed("bowling_music_" + name):
            cut_record(name)
            print("cut", name)
    for name, made in list(globals().items()):
        if name.startswith("bowling_music_") and needed(name):
            x = made()
            if name not in OWN_RECORDS:
                save(name, x, QUIET.get(name, SHORT), 1)
            print("made", name)


if __name__ == "__main__":
    main()
