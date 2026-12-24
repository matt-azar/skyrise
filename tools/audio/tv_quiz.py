#!/usr/bin/env python3
"""Makes the sounds of studio B, where Top Floor is played: the band's organ, the
buzzers, the prize wheel and a taped audience.

  tools/audio/tv_quiz.py                Make whatever is missing
  tools/audio/tv_quiz.py tv_quiz_buzz   Make these again

The laughs are many synthetic voices laid over each other, so those need the
same things as tools/audio/voices.py. The rest need only what sounds.py needs.
"""
import os
import sys

from synth import *


def _brass(note, seconds, loud):
    f, t = hertz(note), times(seconds + 0.08)
    bite = np.minimum(t / 0.05, 1) * np.exp(-t * 0.8)
    x = sum(np.sin(2 * np.pi * f * d * k * t) * bite ** (k * 0.25) / k for d in (0.996, 1.003) for k in range(1, 9))
    return shape(x * loud * 0.3, 0.012, 0.07)


def _theater_organ(note, seconds, loud):
    f, t = hertz(note), times(seconds + 0.12)
    shake = 1 + 0.004 * np.sin(2 * np.pi * 6.4 * t)
    phase = 2 * np.pi * np.cumsum(f * shake) / RATE
    x = sum(np.sin(phase * k) * w for k, w in ((0.5, .7), (1, 1), (2, .7), (3, .35), (4, .4), (6, .15), (8, .2)))
    return shape(x * (1 + 0.15 * np.sin(2 * np.pi * 6.4 * t)) * loud * 0.3, 0.012, 0.1)


def _chord(notes, start, length, loud=0.5):
    return [(start, n, length, loud) for n in notes]


def tv_quiz_theme():
    """Eight bars that promise a car, a trip and a dinette set."""
    lead = [(0, 67, .5, .9), (.5, 72, .5, .9), (1, 76, .5, .9), (1.5, 79, 1.5, 1), (3, 76, .5, .8), (3.5, 79, .5, .8),
            (4, 81, 1, 1), (5, 79, .5, .8), (5.5, 77, .5, .8), (6, 76, 1, .9), (7, 74, 1, .9),
            (8, 67, .5, .9), (8.5, 72, .5, .9), (9, 76, .5, .9), (9.5, 79, 1.5, 1), (11, 81, .5, .9), (11.5, 83, .5, .9), (12, 84, 3, 1)]
    beds = [(0, [60, 64, 67], 36), (4, [57, 60, 65], 41), (6, [59, 62, 67], 43), (8, [60, 64, 67], 36), (10, [58, 64, 67], 36), (12, [60, 64, 67, 72], 36)]
    low = [(s + i * 0.5, r + (12 if i % 2 else 0), .45, .8) for s, _, r in beds for i in range(6 if s == 12 else 4 if s in (6, 4, 8, 10) else 8)]
    keys = [n for s, c, _ in beds for n in _chord(c, s, 3 if s == 12 else 1.8, .45)]
    x = play(_brass, lead, 138, 18) + play(_theater_organ, keys, 138, 18) * .5 + play(bass, low, 138, 18) * .6
    beat = 60 / 138
    for i in range(30):
        x += mix(len(x) / RATE, (i * beat / 2, brush(.05, .3), 1), (i * beat if i < 15 else 99, kick(.5) if i % 2 == 0 else snare(.4), 1))
    return room(x, 1.0, .25)


def loop_tv_quiz_think():
    """A clock, a vibraphone and nobody in a hurry."""
    tune = [(0, 64, 1, .6), (1, 67, 1, .5), (2, 71, 1.5, .6), (4, 69, 1, .5), (5, 66, 1, .5), (6, 62, 1.5, .6),
            (8, 64, 1, .6), (9, 67, 1, .5), (10, 74, 1.5, .6), (12, 71, .5, .5), (12.5, 69, .5, .5), (13, 66, 1, .5), (14, 64, 2, .6)]
    low = [(i, [40, 47, 38, 45][i // 4 % 4] + (7 if i % 2 else 0), .8, .7) for i in range(16)]
    tock = [(i, 96 if i % 2 else 91, .1, .4) for i in range(16)]
    x = play(vibes, tune, 112, 16) + play(bass, low, 112, 16) * .7
    x += play(lambda n, s, l: ring(hertz(n), WOOD, .15) * l, tock, 112, 16)
    return echo_loop(x, 1.0, .25)


def tv_quiz_sting_suspense():
    x = play(_theater_organ, _chord([36, 48, 51, 54, 57], 0, 2.6, .8) + _chord([60, 63, 66, 69], .5, 2.1, .6), 100, 6)
    return room(x[: int(3.0 * RATE)], 1.4, .4)


def tv_quiz_sting_fanfare():
    notes = [(0, 67, .3, .9), (.33, 67, .3, .9), (.66, 67, .3, .9)] + _chord([60, 64, 67, 72, 76], 1, 2.2, .8)
    return room(play(_brass, notes, 130, 5) + play(_theater_organ, notes, 130, 5) * .5, 1.1, .3)


def tv_quiz_sting_sad():
    notes = [(i * .9, n, .85, .9) for i, n in enumerate((58, 57, 56))] + [(2.7, 55, 2.2, .9)]
    x = play(muted_trumpet, notes, 130, 7)
    wah = 0.55 + 0.45 * np.sin(2 * np.pi * 3.2 * np.arange(len(x)) / RATE)
    return room(x * wah, .8, .25)


def tv_quiz_sting_doors():
    """Up and up and up, as the curtains are chosen."""
    notes = [(i * .22, 48 + s, .25, .6 + i * .02) for i, s in enumerate((0, 3, 6, 9, 12, 15, 18, 21, 24, 27, 30, 33))] + _chord([55, 59, 62, 65, 71], 2.8, 1.8, .7)
    return room(play(_theater_organ, notes, 120, 6), 1.0, .3)


def tv_quiz_sting_goodnight():
    """The end of the broadcast day, in four chords."""
    notes = _chord([48, 64, 67, 72], 0, 1.8, .6) + _chord([45, 64, 69, 72], 2, 1.8, .6) + _chord([41, 65, 69, 72], 4, 1.8, .6) + _chord([36, 64, 67, 70, 74], 6, 3.5, .6)
    return room(play(_theater_organ, notes, 84, 11), 1.5, .35)


def tv_quiz_buzz():
    t = times(.55)
    x = np.sign(np.sin(2 * np.pi * 196 * t)) * .5 + np.sign(np.sin(2 * np.pi * 294 * t)) * .35
    return room(shape(band(x, 120, 3500), .004, .08), .4, .2)


def tv_quiz_right():
    return room(mix(1.1, *[(i * .085, ring(hertz(n), GLASS, .6), .7) for i, n in enumerate((79, 84, 88, 91))]), .7, .2)


def tv_quiz_wrong():
    t = times(.8)
    x = np.sign(np.sin(2 * np.pi * 98 * t)) + np.sign(np.sin(2 * np.pi * 103 * t))
    return room(shape(band(x, 70, 1600), .006, .12), .5, .2)


def tv_quiz_climb():
    """One floor going by."""
    return mix(.5, (0, ring(1568, BELL, .45), .7), (0, decay(band(noise(.12), 300, 1600), .06), .4))


def tv_quiz_clack():
    return mix(.12, (0, decay(band(noise(.08), 900, 6000), .018), 1), (0, ring(740, WOOD, .1), .9), (.012, ring(1180, WOOD, .08), .4))


def tv_quiz_curtain():
    x = band(noise(1.1), 500, 4500) * (np.sin(np.linspace(0, np.pi, int(1.1 * RATE))) ** 1.5)
    rings = [(dice.uniform(.05, .95), ring(dice.uniform(2600, 4200), METAL, .08), .18) for _ in range(26)]
    return mix(1.2, (0, x, .6), *rings)


def tv_quiz_mic():
    """Two taps, and the speakers object."""
    tap = decay(band(noise(.2), 60, 700), .1)
    howl = sine(slide(1180, 1240, 1.1), 1.1) * np.sin(np.linspace(0, np.pi, int(1.1 * RATE))) ** 2
    return room(mix(1.9, (0, tap, 1), (.3, tap, 1), (.55, howl, .22)), 1.0, .4)


def tv_quiz_fog():
    x = band(noise(2.6), 900, 9000)
    return shape(x * (1 - .5 * np.linspace(0, 1, len(x))), .15, 1.2)


def tv_quiz_confetti():
    pop = mix(.5, (0, decay(noise(.2), .03), 1), (0, decay(sine(slide(300, 70, .3, .4), .3), .15), 1))
    return room(mix(1.4, (0, pop, 1), (.12, pop, .8), (.1, shape(band(noise(1.2), 3000, 9000), .1, .9), .12)), .8, .25)


def tv_quiz_bell():
    """The end of the Express."""
    return room(mix(1.8, *[(i * .085, ring(1046, BELL, .8), .7) for i in range(11)]), .8, .2)


def _tape(x):
    """An audience that was recorded some years ago."""
    t = np.arange(len(x)) / RATE
    x = np.interp(t + .0012 * np.sin(2 * np.pi * 1.1 * t) + .00015 * np.sin(2 * np.pi * 9 * t), t, x)
    return band(x, 160, 5200) + band(noise(len(x) / RATE + .01)[: len(x)], 2000, 7000) * .004 * np.max(np.abs(x))


def _claps(seconds, people, fade):
    """Each person claps at their own pace and tires at their own time."""
    out = silence(seconds + .3)
    for _ in range(people):
        tone, pace = dice.uniform(700, 1900), dice.uniform(.17, .27)
        hand = decay(band(noise(.07), tone * .6, tone * 1.9), dice.uniform(.018, .04)) * dice.uniform(.25, 1)
        at, stop = dice.uniform(0, .45), seconds - abs(dice.normal(0, fade))
        while at < stop:
            i = int(at * RATE)
            tired = min(1.0, (stop - at) / 1.2) * min(1.0, .35 + at)
            out[i:i + len(hand)] += hand[: len(out) - i] * tired
            at += pace * dice.uniform(.9, 1.1)
    return out


def tv_quiz_applause():
    return _tape(room(_claps(5.6, 110, 1.0), 1.0, .5, 5000))


def _voices(words, speed):
    from kokoro_onnx import Kokoro
    folder = Path(os.environ.get("KOKORO", Path.home() / ".cache/skyrise-tools"))
    kokoro = Kokoro(str(folder / "kokoro-v1.0.onnx"), str(folder / "voices-v1.0.bin"))
    names = ["af_heart", "af_bella", "af_sarah", "af_sky", "am_adam", "am_michael", "am_fenrir", "am_puck", "bf_emma", "bf_isabella", "bm_george", "bm_lewis"]
    found = []
    for i, name in enumerate(names):
        x, rate = kokoro.create(words[i % len(words)], voice=name, speed=speed)
        found.append(np.interp(np.arange(int(len(x) * RATE / rate)) * rate / RATE, np.arange(len(x)), x))
    return found


def _crowd(voices, seconds, people, spread):
    out = silence(seconds)
    for i in range(people):
        x = voices[i % len(voices)]
        pitch = dice.uniform(.84, 1.2)
        x = np.interp(np.arange(int(len(x) / pitch)) * pitch, np.arange(len(x)), x)
        out += mix(seconds, (abs(dice.normal(0, spread)), x, dice.uniform(.2, 1)))
    return out


def tv_quiz_laugh():
    laughs = _voices(["Ha ha ha ha ha ha!", "Hah hah hah hah!", "Heh heh heh heh heh.", "Hoo hoo ha ha ha!"], 1.15)
    return _tape(room(shape(_crowd(laughs, 3.4, 42, .55), .02, .8) + mix(3.4, (.7, _claps(2.2, 24, .6), .25)), 1.0, .5))


def tv_quiz_ooh():
    return _tape(room(shape(_crowd(_voices(["Ooooooh!"], .8), 2.2, 34, .16), .05, .5), 1.0, .5))


def tv_quiz_aww():
    return _tape(room(shape(_crowd(_voices(["Awwwwww."], .8), 2.2, 34, .16), .05, .5), 1.0, .5))


QUIET = {"loop_tv_quiz_think": 0.4, "tv_quiz_fog": 0.3, "tv_quiz_curtain": 0.45}


def main():
    wanted = sys.argv[1:]
    here = [name for name, made in globals().items() if callable(made) and getattr(made, "__module__", "") == "__main__"
            and name != "main" and not name.startswith("_")]
    for name in here:
        if (wanted and name in wanted) or (not wanted and not (OUT / f"{name}.ogg").exists()):
            save(name, globals()[name](), QUIET.get(name, 0.7), quality=1)
            print("made", name)


if __name__ == "__main__":
    main()
