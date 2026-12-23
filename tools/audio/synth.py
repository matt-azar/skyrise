"""Sound-making helpers for tools/audio/sounds.py. Everything is mono, 44.1 kHz."""
import subprocess
import tempfile
from pathlib import Path

import numpy as np
import soundfile
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

RATE = 44100
OUT = Path(__file__).resolve().parent.parent.parent / "art" / "sounds"
dice = np.random.default_rng(7)


def times(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def silence(seconds):
    return np.zeros(int(seconds * RATE))


def noise(seconds):
    return dice.uniform(-1, 1, int(seconds * RATE))


def sine(pitch, seconds, phase=0.0):
    """`pitch` may be a number or an array of hertz over time."""
    t = times(seconds)
    if np.isscalar(pitch):
        return np.sin(2 * np.pi * pitch * t + phase)
    return np.sin(2 * np.pi * np.cumsum(pitch[: len(t)]) / RATE + phase)


def slide(start, end, seconds, curve=1.0):
    return start + (end - start) * np.linspace(0, 1, int(seconds * RATE)) ** curve


def band(x, low=None, high=None, order=2):
    if low and high:
        return sosfilt(butter(order, [low, high], "band", fs=RATE, output="sos"), x)
    if low:
        return sosfilt(butter(order, low, "high", fs=RATE, output="sos"), x)
    return sosfilt(butter(order, high, "low", fs=RATE, output="sos"), x)


def decay(x, seconds, attack=0.002):
    t = np.arange(len(x)) / RATE
    return x * np.exp(-t / seconds * 4.6) * np.minimum(t / attack, 1)


def shape(x, attack=0.01, release=0.05):
    a, r = int(attack * RATE), int(release * RATE)
    x = x.copy()
    x[:a] *= np.linspace(0, 1, a)
    x[-r:] *= np.linspace(1, 0, r)
    return x


def ring(pitch, partials, seconds, spread=0.0):
    """Struck metal, glass or wood: [(ratio, loudness, decay seconds), ...]."""
    out = silence(seconds)
    for ratio, loud, fade in partials:
        out += decay(sine(pitch * ratio * (1 + spread * dice.uniform(-1, 1)), seconds, dice.uniform(0, 6)), fade) * loud
    return out


BELL = [(0.5, 0.3, 1.0), (1, 1, 0.9), (1.19, 0.5, 0.7), (1.56, 0.35, 0.5), (2, 0.5, 0.45), (2.66, 0.3, 0.3), (3.01, 0.2, 0.2), (4.2, 0.15, 0.1)]
GLASS = [(1, 1, 0.5), (2.32, 0.6, 0.3), (4.25, 0.4, 0.18), (6.63, 0.25, 0.1)]
WOOD = [(1, 1, 0.09), (2.7, 0.5, 0.05), (5.1, 0.25, 0.03)]
METAL = [(1, 1, 0.35), (1.47, 0.7, 0.3), (2.09, 0.6, 0.22), (2.56, 0.5, 0.2), (3.9, 0.3, 0.12), (5.3, 0.25, 0.08)]


def mix(length, *placed):
    """Lays sounds on a silent strip: (start seconds, sound, loudness)."""
    out = silence(length)
    for start, x, loud in placed:
        i = int(start * RATE)
        n = min(len(x), len(out) - i)
        if n > 0:
            out[i:i + n] += x[:n] * loud
    return out


def room(x, seconds=0.8, wet=0.25, bright=4000, tail=True):
    impulse = decay(noise(seconds), seconds)
    impulse = band(impulse, 150, bright)
    impulse /= np.sqrt(np.sum(impulse ** 2)) + 1e-9
    if tail:
        x = np.concatenate([x, silence(seconds)])
    return x + fftconvolve(x, impulse)[: len(x)] * wet


def seamless(x, seconds=1.0):
    """Fades the end into the beginning so it can repeat."""
    n = int(seconds * RATE)
    ramp = np.sqrt(np.linspace(0, 1, n))
    body = x[n:].copy()
    body[-n:] = body[-n:] * ramp[::-1] + x[:n] * ramp
    return body


def echo_loop(x, seconds=1.2, wet=0.25, bright=4000):
    """A room for music that repeats: the tail wraps round to the beginning."""
    doubled = room(np.concatenate([x, x]), seconds, wet, bright, tail=False)
    return doubled[len(x):]


def save(name, x, peak=0.7, quality=2, filters="anull"):
    x = np.nan_to_num(x)
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    path = OUT / f"{name}.ogg"
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
        soundfile.write(raw.name, x, RATE)
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", raw.name, "-af", filters, "-ar", "44100",
                        "-c:a", "libvorbis", "-q:a", str(quality), str(path)], check=True)


# Music. A note is (beat, MIDI number, beats long, loudness).

def hertz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def electric_piano(note, seconds, loud):
    f, t = hertz(note), times(seconds + 0.6)
    tine = np.sin(2 * np.pi * f * 14 * t) * np.exp(-t * 14) * 0.35 * loud
    body = np.sin(2 * np.pi * f * t + (1.1 * loud * np.exp(-t * 2.2)) * np.sin(2 * np.pi * f * t) + tine)
    x = body * np.exp(-t * (1.0 + f / 900)) * loud
    return shape(x, 0.003, 0.5)


def vibes(note, seconds, loud):
    f, t = hertz(note), times(max(seconds, 0.5) + 1.2)
    x = (np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t * 6)) * np.exp(-t * 1.6)
    return shape(x * (1 + 0.25 * np.sin(2 * np.pi * 5.2 * t)) * loud, 0.002, 0.6)


def bass(note, seconds, loud):
    f, t = hertz(note), times(seconds + 0.1)
    x = np.sin(2 * np.pi * f * t) + 0.4 * np.sin(4 * np.pi * f * t) * np.exp(-t * 6) + 0.15 * np.sin(6 * np.pi * f * t) * np.exp(-t * 9)
    return shape(x * np.exp(-t * 1.5) * loud, 0.006, 0.09)


def strings(note, seconds, loud):
    f, t = hertz(note), times(seconds + 0.5)
    x = sum(np.sin(2 * np.pi * f * d * k * t + 0.02 * np.sin(2 * np.pi * 5 * t) * k) / k ** 1.5 for d in (0.997, 1, 1.004) for k in (1, 2, 3, 4, 5))
    return shape(x * loud * 0.4, min(0.25, seconds / 3), 0.5)


def clarinet(note, seconds, loud):
    f, t = hertz(note), times(seconds + 0.08)
    wobble = 0.012 * np.sin(2 * np.pi * 5.3 * t) * np.minimum(t / 0.4, 1)
    x = sum(np.sin(2 * np.pi * f * k * t + k * wobble * 8) / k ** 1.15 for k in (1, 3, 5, 7))
    return shape(x * loud * 0.6, 0.04, 0.07)


def muted_trumpet(note, seconds, loud):
    f, t = hertz(note), times(seconds + 0.06)
    wobble = 0.02 * np.sin(2 * np.pi * 5.6 * t) * np.minimum(t / 0.35, 1)
    x = sum(np.sin(2 * np.pi * f * k * t + k * wobble * 6) * w for k, w in zip(range(1, 10), (0.5, 0.7, 1, 0.8, 0.9, 0.5, 0.4, 0.3, 0.2)))
    return shape(band(x, 500, 5000) * loud * 0.3, 0.03, 0.05)


def organ(note, seconds, loud):
    f, t = hertz(note), times(seconds + 0.05)
    x = sum(np.sin(2 * np.pi * f * k * t * (1 + 0.0015 * np.sin(2 * np.pi * 6 * t))) * w for k, w in ((0.5, 0.6), (1, 1), (1.5, 0.4), (2, 0.6), (3, 0.3), (4, 0.3), (8, 0.15)))
    return shape(x * loud * 0.35, 0.01, 0.04)


def piano(note, seconds, loud):
    f, t = hertz(note), times(seconds + 0.4)
    x = 0
    for k in range(1, 9):
        partial = f * k * np.sqrt(1 + 0.0004 * k * k)
        if partial < 9000:
            x = x + np.sin(2 * np.pi * partial * t + k) * np.exp(-t * (0.8 + k * 0.5 + f / 500)) / k ** (1.7 - 0.5 * loud)
    knock = band(noise(0.03), 200, 1800) * 0.1
    x[: len(knock)] += knock * np.linspace(1, 0, len(knock))
    return shape(x * loud, 0.002, 0.35)


def pluck(note, seconds, loud):
    period = int(RATE / hertz(note))
    burst = np.zeros(int((seconds + 0.4) * RATE))
    burst[:period] = dice.uniform(-1, 1, period)
    a = np.zeros(period + 2)
    a[0], a[period], a[period + 1] = 1, -0.498, -0.498
    return shape(lfilter([1], a, burst) * loud * 0.6, 0.001, 0.3)


def brush(seconds=0.12, loud=0.3):
    return decay(band(noise(seconds + 0.05), 3000, 9000), seconds) * loud


def kick(loud=0.8):
    return decay(sine(slide(110, 45, 0.25, 0.4), 0.25), 0.2) * loud


def snare(loud=0.5):
    return decay(band(noise(0.2), 900, 7000), 0.14) * loud + decay(sine(190, 0.2), 0.08) * loud * 0.6


def play(instrument, notes, tempo, beats, swing=0.0):
    """Renders notes to a strip `beats` long whose tails wrap round."""
    beat = 60.0 / tempo
    total = int(beats * beat * RATE)
    out = np.zeros(total * 2)
    for start, note, length, loud in notes:
        if swing and abs(start % 1 - 0.5) < 0.01:
            start += swing
        x = instrument(note, length * beat, loud)
        i = int(start * beat * RATE)
        n = min(len(x), len(out) - i)
        out[i:i + n] += x[:n]
    return out[:total] + out[total:]
