#!/usr/bin/env python3
"""Makes the school's sounds: bells, lockers, chalk, projectors, instruments and quiet halls.

  tools/audio/school.py              Make whatever is missing
  tools/audio/school.py bell dial    Make these again (names without "school_")

The class behind the door of Room 23 needs $KOKORO, as voices.py does.
"""
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from synth import *  # noqa: E402,F403


def thud(low, seconds, loud=1.0, high=900):
    return decay(band(noise(seconds + 0.05), low, high), seconds) * loud


def bell():
    """An old gong bell with a clapper, about two and a half seconds."""
    strike = ring(1240, [(1, 1, 0.5), (1.51, 0.7, 0.4), (2.4, 0.5, 0.25), (3.7, 0.3, 0.12), (5.2, 0.2, 0.08)], 0.7)
    hits = [(0.02 + i * 0.047, strike, 0.5 + 0.1 * dice.random()) for i in range(48)]
    return room(mix(3.4, *hits), 1.6, 0.35, 5000)


def clunk():
    """Every clock in the building, moving one minute."""
    return mix(0.4, (0, ring(320, WOOD, 0.2), 0.7), (0, thud(300, 0.02, high=3500), 0.8), (0.09, ring(260, METAL, 0.2), 0.25))


def locker_open():
    return mix(0.9, (0, thud(700, 0.02, high=5000), 0.9), (0.05, ring(310, METAL, 0.5), 0.35), (0.06, thud(120, 0.09), 0.9),
               (0.18, shape(band(sine(slide(520, 760, 0.35), 0.35) * noise(0.35), 400, 3000), 0.05, 0.1), 0.35))


def locker_close():
    return room(mix(0.8, (0, thud(90, 0.12, high=1400), 1.4), (0, ring(182, METAL, 0.7), 0.5), (0.02, thud(900, 0.03, high=6000), 0.6), (0.07, ring(420, METAL, 0.3), 0.15)), 1.2, 0.3, 2500)


def locker_locked():
    return mix(0.5, (0, thud(500, 0.03, high=4000), 1), (0.09, thud(500, 0.03, high=4000), 0.8), (0.02, ring(330, METAL, 0.3), 0.25), (0.12, ring(300, METAL, 0.25), 0.2))


def dial():
    return mix(0.05, (0, decay(band(noise(0.04), 2500, 9000), 0.004), 1), (0, ring(2100, METAL, 0.03), 0.3))


def latch():
    return mix(0.35, (0, thud(800, 0.012, high=5000), 0.8), (0.07, thud(300, 0.03, high=2500), 1), (0.07, ring(520, METAL, 0.2), 0.2))


def door_shut():
    return room(mix(0.7, (0, thud(70, 0.16, high=700), 1.5), (0.02, thud(600, 0.02, high=4000), 0.6), (0.05, ring(480, METAL, 0.25), 0.2)), 1.3, 0.3, 2200)


def loop_chalk():
    t = times(2.4)
    grit = band(noise(2.4), 1200, 6500) * (0.6 + 0.8 * np.abs(band(noise(2.4), high=22)) * 6)
    return seamless(grit + 0.05 * np.sin(2 * np.pi * (2350 + 160 * np.sin(t * 9)) * t), 0.4)


def chalk_tap():
    return mix(0.1, (0, ring(1150, WOOD, 0.08), 1), (0, thud(1500, 0.01, high=8000), 0.7))


def loop_eraser():
    return seamless(band(noise(2.4), 180, 1500) * (0.7 + 2.0 * band(noise(2.4), high=6)), 0.4)


def clap():
    return room(mix(0.4, (0, thud(150, 0.06, high=1300), 1.5), (0.0, thud(1500, 0.03, high=5000), 0.25)), 0.7, 0.25, 2500)


def map_pull():
    run = band(noise(1.0), 300, 3600) * (0.55 + 0.45 * np.sign(sine(slide(20, 38, 1.0), 1.0)))
    return mix(1.25, (0, shape(run, 0.05, 0.12), 0.6), (1.0, thud(400, 0.03, high=3000), 1), (1.0, ring(620, METAL, 0.15), 0.2))


def map_snap():
    flap = band(noise(0.7), 300, 4000) * (0.4 + 0.6 * np.sign(sine(slide(30, 80, 0.7), 0.7)))
    return mix(1.3, (0, shape(flap, 0.02, 0.05), 0.7), *[(0.7 + i * 0.07, thud(500, 0.03, high=3500), 0.9 - i * 0.15) for i in range(5)])


def loop_globe():
    return seamless(band(noise(2.2), 250, 1400) * (0.7 + 0.3 * sine(6, 2.2)) * 0.7 + 0.1 * band(noise(2.2), 2500, 6000), 0.4)


def stamp():
    return mix(0.45, (0, thud(180, 0.05, high=1600), 1.3), (0.0, ring(210, WOOD, 0.15), 0.7), (0.19, thud(900, 0.015, high=4500), 0.35))


def film_beep():
    """The tone that means turn the knob. Nobody forgets it."""
    return shape(sine(1000, 0.62), 0.01, 0.04) * 0.8


def film_advance():
    return mix(0.4, *[(i * 0.035, decay(band(noise(0.03), 900, 5000), 0.007), 0.7) for i in range(6)], (0.24, thud(300, 0.04, high=2500), 1.1))


def loop_projector():
    t = times(4)
    return seamless(band(noise(4), 200, 2600) * 0.7 + 0.09 * np.sin(2 * np.pi * 118 * t) + 0.05 * np.sin(2 * np.pi * 236 * t), 0.5)


def loop_record():
    """Classroom music from under the narrator, worn: a flute, a vibraphone and dust."""
    tune = [(0, 72, 1.5, .5), (1.5, 76, .5, .4), (2, 79, 2, .5), (4, 77, 1.5, .5), (5.5, 74, .5, .4), (6, 72, 2, .45), (8, 74, 1.5, .5), (9.5, 77, .5, .4), (10, 81, 2, .5), (12, 79, 3, .5)]
    chords = [(0, (48, 64, 67, 71)), (4, (50, 65, 69, 72)), (8, (50, 65, 69, 72)), (12, (48, 64, 67, 71))]
    soft = play(vibes, [(b, n, 3, .22) for b, c in chords for n in c], 84, 16)
    air = play(clarinet, [(b, n, l, v * 0.5) for b, n, l, v in tune], 84, 16)
    n = min(len(soft), len(air))
    x = soft[:n] * 0.7 + air[:n]
    warp = np.interp(np.arange(n) + 55 * np.sin(2 * np.pi * np.arange(n) / RATE * (3 / (n / RATE))), np.arange(n), x)
    crackle = band(noise(n / RATE), 2500, 9000)[:n] * (dice.random(n) > 0.9993).astype(float) * 14
    hiss = band(noise(n / RATE), 700, 5200)[:n] * 0.035
    return band(warp, 160, 4300) + band(crackle, 1200, 7000) + hiss


def needle():
    return mix(0.6, (0, thud(150, 0.07, high=1500), 0.8), (0.1, band(noise(0.45), 1500, 8000) * (dice.random(int(0.45 * RATE)) > 0.99), 3.0))


def xylophone():
    """C, an octave above the middle one. The others are this, faster."""
    return ring(1046.5, [(1, 1, 0.35), (3.0, 0.35, 0.12), (6.2, 0.18, 0.05)], 0.9) + mix(0.9, (0, thud(900, 0.008, high=5000), 0.35))


def triangle():
    return ring(3120, [(1, 0.7, 2.2), (1.41, 0.6, 2.0), (2.03, 0.5, 1.6), (2.77, 0.35, 1.2), (0.52, 0.2, 1.2)], 3.2, 0.004)


def recorder():
    """One held note on a plastic recorder, a little sharp, as they are."""
    t = times(0.62)
    f = 792 * (1 + 0.012 * np.exp(-t * 18)) * (1 + 0.004 * np.sin(2 * np.pi * 5.5 * t))
    x = sine(f, 0.62) + 0.18 * sine(2 * f, 0.62) + 0.09 * sine(3 * f, 0.62)
    return shape(x + band(noise(0.62), 1500, 6000) * 0.12, 0.025, 0.07)


def tick():
    return ring(1500, WOOD, 0.12) + mix(0.12, (0, thud(700, 0.01, high=5000), 0.6))


def tock():
    return ring(1180, WOOD, 0.12) + mix(0.12, (0, thud(500, 0.01, high=4000), 0.6))


def chime():
    """The three notes before an announcement."""
    note = lambda f: ring(f, [(1, 1, 1.0), (2, 0.3, 0.6), (4.1, 0.12, 0.2)], 1.4)
    return room(band(mix(2.6, (0, note(784), 0.6), (0.42, note(659), 0.6), (0.84, note(523), 0.7)), 300, 4200), 1.4, 0.3, 3000)


def mic_key():
    return mix(0.35, (0, thud(400, 0.02, high=3500), 1), (0.05, shape(band(noise(0.25), 500, 3800), 0.02, 0.1), 0.2))


def loop_fountain():
    x = band(noise(3), 700, 5200) * (0.75 + 0.5 * band(noise(3), high=14) * 4)
    drops = sum(mix(3, (dice.uniform(0, 2.85), decay(sine(slide(700, 1500, 0.05), 0.05), 0.03), 0.4)) for _ in range(46))
    return seamless(x * 0.4 + drops * 0.5, 0.4)


def fountain_button():
    return mix(0.5, (0, thud(300, 0.03, high=2500), 1), (0.04, shape(band(noise(0.4), 200, 1200), 0.02, 0.2), 0.3))


def loop_buffer():
    """A floor machine: a slow motor and a wet brush going around."""
    t = times(4)
    hum = sum(np.sin(2 * np.pi * f * t + i) * a for i, (f, a) in enumerate(((58, .8), (116, .6), (174, .3), (232, .2), (348, .12))))
    swish = band(noise(4), 500, 3800) * (0.55 + 0.45 * np.sin(2 * np.pi * 2.75 * t))
    return seamless(hum * 0.4 + swish * 0.5, 0.5)


def table():
    return room(mix(1.3, (0, thud(300, 0.04, high=2800), 0.8), (0.1, shape(band(noise(0.5) * (0.6 + 0.4 * sine(31, 0.5)), 200, 1800), 0.05, 0.1), 0.35),
                    (0.66, thud(70, 0.16, high=1000), 1.5), (0.66, ring(230, METAL, 0.5), 0.35)), 1.6, 0.35, 2500)


def chair():
    return room(mix(0.6, (0, thud(200, 0.03, high=2000), 0.4), (0.22, thud(120, 0.05, high=1800), 1.1), (0.24, ring(560, METAL, 0.2), 0.2), (0.28, thud(150, 0.04, high=1500), 0.6)), 0.8, 0.25, 2500)


def milk_open():
    return mix(0.5, (0, shape(band(noise(0.14), 900, 5000), 0.02, 0.05), 0.5), (0.2, shape(band(noise(0.12), 700, 4000), 0.02, 0.04), 0.7), (0.3, thud(500, 0.02, high=3500), 0.8))


def milk_sip():
    return mix(0.8, (0, shape(band(noise(0.4), 500, 2600) * (0.5 + 0.5 * sine(17, 0.4)), 0.06, 0.1), 0.6), (0.5, decay(sine(slide(180, 110, 0.12), 0.12), 0.08), 0.9))


def ditto_crank():
    drum = band(noise(0.9), 200, 2200) * (0.4 + 0.6 * sine(1.1, 0.9) ** 2)
    return mix(1.2, (0, shape(drum, 0.08, 0.1), 0.6), (0.5, shape(band(noise(0.3), 1800, 8000), 0.03, 0.15), 0.45), (0.92, thud(200, 0.05, high=1800), 1.1))


def fold():
    return mix(0.7, *[(i * 0.2, shape(band(noise(0.13), 1500, 8000), 0.01, 0.08), 0.6 + 0.2 * i) for i in range(3)])


def throw():
    return shape(band(noise(0.3), 400, 2800) * slide(0.3, 1, 0.3), 0.08, 0.15)


def loop_wheel():
    """An exercise wheel, going around."""
    t = times(2.8)
    out = silence(2.8)
    for i in range(8):
        out += mix(2.8, (i * 0.35, shape(sine(slide(1900, 2300, 0.09), 0.09), 0.02, 0.04), 0.25), (i * 0.35 + 0.15, thud(400, 0.03, high=2500), 0.3))
    return out + band(noise(2.8), 300, 1200) * 0.04 * (1 + np.sin(2 * np.pi * t / 0.35))


def volcano():
    fizz = band(noise(5.5), 1800, 9000) * np.exp(-times(5.5) * 0.7)
    glug = sum(mix(5.5, (0.1 + dice.random() ** 1.6 * 4.5, decay(sine(slide(160, 420, 0.09), 0.09), 0.05), dice.uniform(0.2, 0.9))) for _ in range(60))
    return shape(fizz * 0.5 + glug * 0.6, 0.15, 1.0)


def pour():
    return shape(band(noise(0.9), 500, 4200) * (0.6 + 0.4 * band(noise(0.9), high=20) * 5), 0.1, 0.25)


def cot():
    return mix(1.0, (0, shape(sine(slide(310, 240, 0.25), 0.25) * (1 + sine(63, 0.25)), 0.05, 0.1), 0.25), (0.2, shape(band(noise(0.5), 400, 2600), 0.1, 0.25), 0.4))


def hop():
    return mix(0.25, (0, thud(110, 0.05, high=900), 1), (0, thud(900, 0.012, high=4000), 0.2))


def done():
    return mix(1.8, *[(i * 0.11, ring(hertz(n), [(1, 1, 0.9), (2, 0.25, 0.4)], 1.3), 0.4) for i, n in enumerate((72, 76, 79, 84))])


def rummage():
    return sum(mix(1.0, (dice.uniform(0, 0.8), shape(band(noise(0.18), dice.uniform(200, 900), dice.uniform(1500, 5000)), 0.04, 0.08), dice.uniform(0.3, 1))) for _ in range(9))


def wood_drawer():
    return mix(0.7, (0, shape(band(noise(0.45), 150, 1500), 0.06, 0.1), 0.6), (0.46, thud(120, 0.06, high=1200), 1))


def loop_hall():
    """A long hall with nobody in it: ballasts, pipes and the far end."""
    t = times(12)
    hum = 0.35 * np.sin(2 * np.pi * 120 * t) + 0.16 * np.sin(2 * np.pi * 240 * t) * (1 + 0.3 * np.sin(2 * np.pi * 0.25 * t)) + 0.05 * np.sin(2 * np.pi * 360 * t)
    buzz = band(np.sign(np.sin(2 * np.pi * 120 * t)), 2200, 6000) * 0.05 * (1 + band(noise(12), high=3) * 6)
    air = band(noise(12), 60, 420) * 0.7
    far = mix(12, (2.6, thud(60, 0.5, high=260), 0.7), (8.9, ring(196, [(1, 1, 1.6), (2.3, .3, .8)], 2.0), 0.06))
    return seamless(hum * 0.45 + buzz + air + room(far, 2.5, 0.8, 600, tail=False), 2.0)


def loop_room():
    """A classroom after everyone has gone: a unit ventilator under the windows."""
    t = times(8)
    return seamless(band(noise(8), 90, 700) * (1 + 0.15 * np.sin(2 * np.pi * 0.5 * t)) + 0.05 * np.sin(2 * np.pi * 120 * t) + band(noise(8), 2500, 6000) * 0.05, 1.5)


def loop_class():
    """Twenty-six children saying the sevens, through a wall."""
    import soundfile
    from kokoro_onnx import Kokoro
    from scipy.signal import resample
    folder = Path(os.environ.get("KOKORO", Path.home() / ".cache/skyrise-tools"))
    kokoro = Kokoro(str(folder / "kokoro-v1.0.onnx"), str(folder / "voices-v1.0.bin"))
    said = ["Seven ones are seven.", "Seven twos are fourteen.", "Seven threes are twenty-one.", "Seven fours are twenty-eight.", "Seven fives are thirty-five.", "Seven sixes are twenty-seven."]
    voices = [("af_sky", 1.3), ("af_bella", 1.36), ("am_puck", 1.62), ("af_nicole", 1.24), ("am_echo", 1.7), ("af_jessica", 1.4), ("af_sarah", 1.3)]
    out = silence(26)
    for i, line in enumerate(said):
        start = 1.6 + i * 3.4
        for voice, higher in voices:
            x, rate = kokoro.create(line, voice=voice, speed=0.62, lang="en-us")
            x = resample(x, int(len(x) * RATE / rate / higher * 1.0))
            for copy in range(3):
                out += mix(26, (start + dice.uniform(-0.09, 0.14), x, dice.uniform(0.2, 0.5)))
    teacher, rate = kokoro.create("Good. Once more.", voice="af_heart", speed=0.85, lang="en-us")
    out += mix(26, (22.8, resample(teacher, int(len(teacher) * RATE / rate)), 1.4))
    shuffle = sum(mix(26, (dice.uniform(0, 25), thud(150, 0.05, high=900), dice.uniform(0.05, 0.25))) for _ in range(40))
    return seamless(room(band(out + shuffle, 160, 950), 0.9, 0.5, 1200, tail=False), 0.8)


SOUNDS = {name: made for name, made in list(globals().items()) if callable(made) and getattr(made, "__module__", "") == "__main__" and name not in ("thud", "main")}


def file_of(name):
    return "loop_school_" + name[5:] if name.startswith("loop_") else "school_" + name


if __name__ == "__main__":
    for name, made in SOUNDS.items():
        if name in sys.argv[1:] or (len(sys.argv) < 2 and not (OUT / f"{file_of(name)}.ogg").exists()):
            quiet = name in ("loop_hall", "loop_room")
            save(file_of(name), made(), 0.35 if quiet else 0.5 if name.startswith("loop_") else 0.7)
            print("made", file_of(name))
