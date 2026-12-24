#!/usr/bin/env python3
"""Makes the sounds of Cloud Pier's booth, back rooms, penny machines and weather. Name some to make only those again."""
import sys

from synth import *

TIN = [(1, 1, 0.22), (1.83, 0.7, 0.16), (2.71, 0.6, 0.12), (4.3, 0.4, 0.08), (6.1, 0.3, 0.05)]


def _tick(pitch=1800, loud=1.0, wide=0.03):
    return decay(band(noise(wide + 0.02), pitch * 0.6, pitch * 1.8), wide) * loud


def _calliope(notes, beat, far=True):
    """Steam whistles, a little out of tune, blown about by the wind."""
    long = sum(n[1] for n in notes) * beat + 1.4
    out = silence(long)
    at = 0.0
    for note, beats in notes:
        if note:
            for up, loud in ((0, 1), (12, 0.35), (-12, 0.3)):
                s = beats * beat * 0.92
                f = hertz(note + up) * (1 + dice.uniform(-0.007, 0.007))
                t = times(s)
                x = np.sin(2 * np.pi * f * t + 0.35 * np.sin(2 * np.pi * 6.2 * t)) + 0.24 * np.sin(4 * np.pi * f * t) + 0.1 * np.sin(6 * np.pi * f * t)
                x += band(noise(s), f * 0.9, f * 2.2) * 0.25
                out[int(at * RATE):int(at * RATE) + len(x)] += shape(x, 0.03, 0.05)[: len(out) - int(at * RATE)] * loud
        at += beats * beat
    gust = np.clip(np.interp(times(long), np.linspace(0, long, 9), dice.uniform(0.15, 1, 9)), 0, 1)
    out = shape(out * gust[: len(out)], 0.4, 1.2)
    return room(band(out, 250, 1700), 2.6, 0.9, 1800) if far else out


# Our own tunes in waltz time.
WALTZ = [(67, 1), (72, 1), (76, 1), (79, 2), (76, 1), (77, 1), (74, 1), (71, 1), (72, 2), (0, 1), (74, 1), (77, 1), (81, 1), (79, 2), (76, 1), (72, 1), (74, 1), (71, 1), (72, 3)]
LILT = [(76, 2), (74, 1), (72, 2), (69, 1), (67, 1), (69, 1), (72, 1), (74, 3), (77, 2), (76, 1), (74, 2), (71, 1), (67, 1), (71, 1), (74, 1), (72, 3)]


def pier_story_far_0():
    return _calliope(WALTZ[:11], 0.34)


def pier_story_far_1():
    return _calliope(LILT, 0.31)


def pier_story_far_2():
    return _calliope(WALTZ[10:], 0.4)


def _gull(cries, seed):
    out = silence(2.6)
    at = 0.05
    for k in range(cries):
        s = 0.34 - 0.03 * k
        f = np.concatenate([slide(900, 1750, s * 0.25), slide(1750, 1050, s * 0.75, 0.7)])[: int(s * RATE)]
        x = sum(sine(f * m, len(f) / RATE) * w for m, w in ((1, 1), (2, 0.6), (3, 0.35), (4, 0.15)))
        x *= 1 + 0.5 * np.sin(2 * np.pi * 63 * times(len(x) / RATE))[: len(x)]
        out = mix(2.6, (0, out, 1), (at, shape(x, 0.02, 0.09), 1 - 0.13 * k))
        at += s + 0.06 + 0.02 * k
    return room(band(out, 700, 3600), 2.2, 0.8, 2600)


def pier_story_gull_0():
    return _gull(4, 1)


def pier_story_gull_1():
    return _gull(2, 2)


def loop_pier_story_draft():
    """Air finding its way through a taped-up pane."""
    t = times(9)
    pitch = 420 + 60 * np.sin(2 * np.pi * t / 4) + 25 * np.sin(2 * np.pi * t * 0.75)
    whistle = band(noise(9), 380, 620) * 0.5 + sine(pitch, 9) * 0.05
    gust = 0.55 + 0.45 * np.sin(2 * np.pi * t / 8 + 1)
    flutter = np.maximum(np.sin(2 * np.pi * 21 * t), 0) ** 6 * band(noise(9), 900, 4000) * np.clip(gust - 0.6, 0, 1) * 0.7
    return seamless(whistle * gust + band(noise(9), 90, 380) * gust * 0.7 + flutter)


def _drip(pitch):
    return room(mix(1.1, (0, ring(pitch, TIN, 0.6), 0.6), (0.004, decay(sine(slide(700, 1500, 0.07), 0.07), 0.05), 0.5), (0, _tick(3000, 1, 0.012), 0.5)), 1.0, 0.3)


def pier_story_drip_0():
    return _drip(690)


def pier_story_drip_1():
    return _drip(810)


def pier_story_drip_2():
    return _drip(575)


def pier_story_turnstile():
    """Three ratchet teeth and the counter wheels falling over."""
    return room(mix(0.7, (0, ring(420, METAL, 0.1), 0.5), (0, _tick(1500), 0.7), (0.09, _tick(1700), 0.6), (0.18, ring(310, METAL, 0.2), 0.9), (0.18, _tick(1100, 1, 0.05), 1),
                    (0.3, _tick(3100), 0.45), (0.33, _tick(2800), 0.35)), 0.5, 0.15)


def pier_story_ratchet():
    return mix(0.09, (0, _tick(2100), 0.8), (0, ring(950, METAL, 0.05), 0.3))


def pier_story_coin():
    """A penny down a brass chute."""
    hits = [(0, 1), (0.07, 0.7), (0.12, 0.5), (0.2, 0.75), (0.26, 0.3), (0.36, 0.8)]
    return room(mix(0.9, *[(a, ring(dice.uniform(2500, 3300), METAL, 0.25), l) for a, l in hits], (0.37, ring(500, METAL, 0.2), 0.5)), 0.3, 0.12)


def pier_story_card():
    """A stiff card down a slot."""
    return mix(0.35, (0, decay(band(noise(0.14), 1200, 6000), 0.12, 0.03), 0.6), (0.15, _tick(900, 1, 0.05), 1), (0.2, _tick(1300), 0.4))


def loop_pier_story_teller():
    """Clockwork behind a curtain."""
    out = silence(6)
    for i in range(48):
        out = mix(6, (0, out, 1), (i * 0.125, _tick(1700 if i % 2 else 2200, 1, 0.012), 0.5 + 0.2 * (i % 4 == 0)))
    t = times(6)
    whir = band(noise(6), 300, 1300) * (0.5 + 0.2 * np.sin(2 * np.pi * 4 * t)) * 0.22
    return seamless(out + whir + sine(96, 6) * 0.05)


def pier_story_squeeze():
    """A stiff spring being pressed."""
    teeth = np.maximum(np.sin(2 * np.pi * np.cumsum(slide(26, 14, 1.4)) / RATE), 0) ** 10
    return shape(band(teeth * noise(1.4), 500, 1500) + 0.4 * band(teeth * noise(1.4), 1900, 2700), 0.05, 0.2)


def pier_story_lamp_step():
    return mix(0.25, (0, _tick(1500), 0.5), (0, ring(880, METAL, 0.18), 0.4))


def pier_story_verdict():
    return room(mix(1.4, (0, ring(1320, BELL, 1.0), 1), (0.13, ring(1320, BELL, 1.0), 0.8), (0.26, ring(1760, BELL, 1.1), 0.9)), 0.6, 0.2)


def pier_story_press():
    """Iron rollers biting through a penny."""
    return room(mix(1.0, (0, ring(140, METAL, 0.5), 0.9), (0.02, decay(band(noise(0.5), 180, 900), 0.4, 0.05), 0.9), (0.3, shape(band(noise(0.3) * np.maximum(np.sin(2 * np.pi * 42 * times(0.3)), 0) ** 4, 900, 2600), 0.05, 0.1), 0.6), (0.62, ring(230, METAL, 0.3), 0.7)), 0.4, 0.15)


def pier_story_scale():
    wobble = 1 + 0.02 * np.sin(2 * np.pi * 7 * times(0.9))
    return room(mix(1.1, (0, ring(120, METAL, 0.3), 0.8), (0.02, decay(sine(230 * wobble, 0.9), 0.7) + 0.5 * decay(sine(613 * wobble, 0.9), 0.4), 0.5), (0.05, _tick(700, 1, 0.08), 0.7)), 0.4, 0.15)


def pier_story_shutter():
    return mix(0.2, (0, _tick(1300, 1, 0.03), 1), (0.05, ring(620, METAL, 0.1), 0.5))


def loop_pier_story_telescope():
    out = silence(4)
    for i in range(20):
        out = mix(4, (0, out, 1), (i * 0.2, _tick(2600, 1, 0.01), 0.7), (i * 0.2 + 0.1, _tick(2000, 1, 0.01), 0.45))
    return seamless(out + band(noise(4), 400, 1500) * 0.03)


def _tine(note, at, loud=1.0):
    return (at, ring(hertz(note), [(1, 1, 0.8), (2, 0.25, 0.4), (5.4, 0.18, 0.1)], 1.0), loud)


JACK = [72, 76, 79, 76, 77, 74, 71, 74, 76, 72, 79, 84] # Our own little tune, one note for each part of a turn.


def _jack_note(i):
    return room(mix(1.0, _tine(JACK[i], 0), (0, _tick(2600, 1, 0.01), 0.12)), 0.3, 0.1)


for _i in range(12):
    exec(f"def pier_story_jack_{_i}():\n    return _jack_note({_i})")


def pier_story_jack_pop():
    spring = sine(slide(260, 90, 1.0, 0.5) * (1 + 0.24 * np.sin(2 * np.pi * 15 * times(1.0))), 1.0)
    return room(mix(1.3, (0, _tick(900, 1, 0.05), 1), (0.01, decay(np.tanh(spring * 2), 0.8), 0.6), (0.02, ring(2100, BELL, 0.5), 0.2), (0.17, ring(2300, BELL, 0.5), 0.15)), 0.4, 0.15)


def pier_story_lid():
    return mix(0.25, (0, ring(300, WOOD, 0.2), 1), (0, _tick(1200), 0.6), (0.06, ring(1500, METAL, 0.1), 0.2))


def pier_story_pump():
    """The plunger of a humming top."""
    return mix(0.45, (0, shape(band(noise(0.36), 700, 2600) * np.maximum(np.sin(2 * np.pi * 38 * times(0.36)), 0) ** 3, 0.03, 0.05), 0.8), (0.34, _tick(700, 1, 0.04), 0.9))


def loop_pier_story_top():
    """Tin reeds, all breathing at once."""
    t = times(6)
    x = sum(np.sin(2 * np.pi * hertz(n) * t + 0.4 * np.sin(2 * np.pi * (3 + k * 0.5) * t)) * w for k, (n, w) in enumerate(((64, 1), (68, 0.7), (71, 0.8), (76, 0.5), (52, 0.4))))
    return seamless(x * (0.8 + 0.2 * np.sin(2 * np.pi * 5 * t)) + band(noise(6), 500, 2500) * 0.3)


def pier_story_block_0():
    return ring(690, WOOD, 0.2)


def pier_story_block_1():
    return ring(820, WOOD, 0.2)


def pier_story_drawer():
    return room(mix(0.6, (0, shape(band(noise(0.38), 180, 1100), 0.06, 0.1), 0.8), (0.36, ring(190, WOOD, 0.2), 1), (0.38, ring(740, METAL, 0.15), 0.25)), 0.3, 0.12)


def pier_story_door():
    """The little iron door of a safe."""
    return room(mix(1.2, (0, ring(210, METAL, 0.5), 0.8), (0, _tick(500, 1, 0.08), 1), (0.1, shape(band(noise(0.7) * np.maximum(np.sin(2 * np.pi * 23 * times(0.7)), 0) ** 6, 400, 900), 0.1, 0.2), 0.6)), 0.6, 0.2)


def pier_story_wheel_tick():
    return mix(0.08, (0, _tick(2700, 1, 0.012), 1), (0, ring(1900, METAL, 0.05), 0.3))


def pier_story_stuck():
    return mix(0.3, (0, ring(260, METAL, 0.15), 0.8), (0.09, ring(240, METAL, 0.15), 0.9), (0, _tick(600, 1, 0.05), 0.7))


def pier_story_switch():
    return mix(0.25, (0, _tick(1000, 1, 0.03), 1), (0.015, ring(420, WOOD, 0.1), 0.8), (0.03, ring(1600, METAL, 0.1), 0.2))


def pier_story_bulb():
    """A bulb turned in its socket: dry brass."""
    out = [(k * 0.13, shape(band(noise(0.1), 2200, 6500), 0.03, 0.04), 0.6 + 0.15 * k) for k in range(4)]
    return mix(0.65, *out, (0.5, _tick(3200), 0.5))


def pier_story_brush():
    return shape(band(noise(0.5), 900, 4200) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 3 * times(0.5)))), 0.06, 0.15)


def pier_story_oil():
    """An oil can's thin bottom, pressed and let go."""
    return mix(0.5, (0, ring(480, TIN, 0.15), 0.9), (0.05, decay(sine(slide(500, 1100, 0.08), 0.08), 0.06), 0.4), (0.24, ring(560, TIN, 0.15), 0.7))


def pier_story_receiver():
    return room(mix(0.4, (0, ring(700, WOOD, 0.15), 0.9), (0.02, ring(1250, METAL, 0.15), 0.4), (0.09, _tick(1300), 0.5)), 0.2, 0.08)


def pier_story_ringing():
    """A call going through, heard in the earpiece."""
    t = times(1.6)
    x = np.sin(2 * np.pi * 420 * t) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 21 * t))) + band(noise(1.6), 400, 2600) * 0.08
    return shape(band(x, 350, 2700), 0.02, 0.1)


def pier_story_shake():
    """Water and flakes in a glass ball."""
    return mix(0.6, (0, shape(band(noise(0.45), 250, 1200) * np.abs(np.sin(2 * np.pi * 4 * times(0.45))), 0.03, 0.1), 1), (0.1, ring(1900, GLASS, 0.2), 0.12))


def pier_story_tarp():
    return room(shape(band(noise(0.9), 150, 2300) * np.interp(times(0.9), [0, 0.15, 0.4, 0.55, 0.9], [0, 1, 0.4, 0.9, 0]), 0.02, 0.1), 0.4, 0.15)


for name, made in list(globals().items()):
    if name.startswith(("pier_", "loop_")) and callable(made):
        if name in sys.argv[1:] or (not sys.argv[1:] and not (OUT / f"{name}.ogg").exists()):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, quality=1)
            print("made", name)
