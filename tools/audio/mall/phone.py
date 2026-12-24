"""Makes the sounds of the Blip phone kiosk on level 15: keys, a game and ringtones.
Run it to make them again, or name some: phone.py mall_phone_snap. The tunes are by
Beethoven, Grieg and Bach, all long in the public domain, and one is our own."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from synth import *

SMALL = "highpass=350,lowpass=7000" # A very small speaker.


def beep(note, seconds):
    x = np.sign(sine(hertz(note), seconds) + 0.25)
    return shape(x, 0.002, 0.008)


def ringtone(tempo, notes):
    """One note at a time: (MIDI number or None, beats long)."""
    beat = 60 / tempo
    parts = []
    for note, long in notes:
        seconds = long * beat
        parts.append(silence(seconds) if note is None else np.concatenate([beep(note, seconds * 0.86), silence(seconds * 0.14)]))
    return np.concatenate(parts + [silence(0.1)])


def mall_phone_key():
    return shape(np.sign(sine(1250, 0.045)), 0.002, 0.01)


def mall_phone_crumb():
    return np.concatenate([beep(84, 0.05), beep(91, 0.07)])


def mall_phone_lost():
    return np.concatenate([beep(76, 0.12), beep(71, 0.12), beep(64, 0.3)])


def mall_phone_snap():
    return mix(0.3, (0, decay(band(noise(0.05), 900, 6000), 0.02), 0.6), (0.09, decay(band(noise(0.08), 500, 5000), 0.03), 1),
               (0.09, ring(620, WOOD, 0.15), 0.4))


def mall_phone_tune_ode():
    a = [(76, 1), (76, 1), (77, 1), (79, 1), (79, 1), (77, 1), (76, 1), (74, 1), (72, 1), (72, 1), (74, 1), (76, 1)]
    return ringtone(190, a + [(76, 1.5), (74, .5), (74, 2)] + a + [(74, 1.5), (72, .5), (72, 2)])


def mall_phone_tune_elise():
    a = [(88, 1), (87, 1), (88, 1), (87, 1), (88, 1), (83, 1), (86, 1), (84, 1), (81, 2), (None, 1)]
    b = [(72, 1), (76, 1), (81, 1), (83, 2), (None, 1)]
    return ringtone(400, a + b + [(76, 1), (80, 1), (83, 1), (84, 2), (None, 1), (76, 1)] + a + b
                    + [(76, 1), (84, 1), (83, 1), (81, 4)])


def mall_phone_tune_king():
    a = [(69, 1), (71, 1), (72, 1), (74, 1), (76, 1), (72, 1), (76, 2)]
    b = [(75, 1), (71, 1), (75, 2), (74, 1), (70, 1), (74, 2)]
    c = [(69, 1), (71, 1), (72, 1), (74, 1), (76, 1), (72, 1), (76, 1), (81, 1), (79, 1), (76, 1), (72, 1), (76, 1), (79, 4)]
    slow, fast = ringtone(330, a + b + c), ringtone(470, a + b + c)
    return np.concatenate([slow, fast])


def mall_phone_tune_toccata():
    return ringtone(240, [(81, .5), (79, .5), (81, 3), (None, 1), (79, .5), (77, .5), (76, .5), (74, .5), (73, 1.5), (74, 3), (None, 2),
                          (69, .5), (67, .5), (69, 3), (None, 1), (64, 1), (65, 1), (61, 1.5), (62, 3)])


def mall_phone_tune_nobody():
    """Our own. It asks twice, waits for an answer and hangs up."""
    ask = [(83, .5), (86, .5), (90, 1), (88, .5), (86, .5), (81, 1)]
    return ringtone(200, ask + [(None, 1)] + ask + [(None, 3), (78, .5), (None, .5), (78, .5), (None, 2), (77, 2)])


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for name, make in list(globals().items()):
        if name.startswith("mall_phone_") and callable(make) and (not wanted or name in wanted):
            save(name, make(), peak=0.5, quality=1, filters="anull" if name == "mall_phone_snap" else SMALL)
            print(name)
