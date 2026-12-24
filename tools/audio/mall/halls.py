"""Makes the music in the mall's halls: bright pop of about the year 2000, our own tune.
Run it to make it again."""
from west16 import *

CHORDS = [(45, [57, 60, 64]), (41, [57, 60, 65]), (48, [55, 60, 64]), (43, [55, 59, 62])]
HOOK = [(0, 76, .5), (.75, 76, .25), (1, 74, .5), (1.5, 72, .5), (2.5, 69, .5), (3, 72, 1), (4, 72, .5), (4.75, 72, .25), (5, 74, .5), (5.5, 76, .5), (6.5, 77, .5), (7, 76, 1),
        (8, 79, .5), (8.75, 79, .25), (9, 76, .5), (9.5, 74, .5), (10.5, 72, .5), (11, 74, 1), (12, 74, .5), (12.75, 71, .25), (13, 72, .5), (13.5, 74, 1.5)]
VERSE = [(.5, 64, .5), (1, 67, .5), (1.5, 69, 1), (3, 67, .5), (3.5, 64, .5), (4.5, 65, .5), (5, 67, .5), (5.5, 69, 1.5), (8.5, 67, .5), (9, 69, .5), (9.5, 72, 1), (11, 69, .5), (11.5, 67, .5),
         (12.5, 67, .5), (13, 69, .5), (13.5, 71, 1.5)]


def pluck(note, seconds, loud):
    """A short bright string, the kind every hit had that year."""
    t = times(.5)
    x = saws(hertz(note), t, .004, 2)
    return shape((band(x, None, 5200) * np.exp(-t * 22) + band(x, None, 1300) * np.exp(-t * 9) * .7) * loud, .002, .05)


def hit(note, seconds, loud):
    """A whole orchestra on one key."""
    return shape(sum(brass(note + up, .22, loud * .5) for up in (0, 7, 12, 19)), .002, .06)


def loop_mall_pop():
    tempo, beats = 102, 128
    low, keys, stabs, soft, lead, bells = [], [], [], [], [], []
    for bar in range(beats // 4):
        b, (root, notes), part = bar * 4, CHORDS[bar % 4], bar // 8  # Verse, chorus, verse, chorus.
        chorus = part % 2 == 1
        low += [(b + at, root - 12 * (root > 44) + up, .3, .9) for at, up in ((0, 0), (.75, 0), (1.5, 12), (2.25, 0), (2.75, 7), (3.5, 12))]
        keys += [(b + i * .5, notes[(i * 2) % 3] + 12 * (1 + i % 2), .25, .34) for i in range(8)]
        if chorus:
            soft += [(b, n, 3.8, .3) for n in notes]
            stabs += [(b + at, root + 12, .2, .5) for at in ((0, 1.5) if bar % 2 == 0 else (0, 3, 3.5))]
    for part in range(4):
        start = part * 32
        tune = HOOK if part % 2 else VERSE
        for again in (0, 16):
            lead += [(start + again + at, note, long, .62 if part % 2 else .5) for at, note, long in tune]
            if part % 2:
                bells += [(start + again + at, note + 12, long, .2) for at, note, long in tune]
                bells += [(start + again + at, note - 5 if note % 12 in (0, 5) else note - 4 if note % 12 in (4, 9, 11) else note - 3, long, .22) for at, note, long in tune]
    x = play(synth_bass, low, tempo, beats) * .8 + play(pluck, keys, tempo, beats) + play(pad, soft, tempo, beats) + play(hit, stabs, tempo, beats) * .7
    x += play(brass, lead, tempo, beats) * .55 + play(pluck, lead, tempo, beats) * .8 + play(bell, bells, tempo, beats) * .8
    full = [i for i in range(0, beats, 1) if i % 32 not in (30, 31)]
    beat = drums(tempo, beats, [
        (BOOM, 1, [b + at for b in range(0, beats, 4) for at in (0, .75, 2.5) if b + int(at) in full]),
        (clap, .75, bars([1, 3], beats)), (big_snare, .35, bars([1, 3], beats)),
        (HAT, .22, every(.25, beats)), (OPEN, .16, every(2, beats, 1.5)),
        (clap, .4, [b + at for b in range(28, beats, 32) for at in (2.5, 2.75, 3.25, 3.5, 3.75)])])
    n = min(len(x), len(beat))
    return band(echo_loop(x[:n] / np.max(np.abs(x)) + beat[:n] / np.max(np.abs(beat)) * .6, 1.4, .3, 3200), 160, 6500)


if __name__ == "__main__":
    save("loop_mall_pop", loop_mall_pop(), .5, 1)
