#!/usr/bin/env python3
"""Fetches the listening booths' recordings and cuts them clean.

  tools/assets/lib_stairs_voices.py [CACHE]     (originals are kept in CACHE, by default ~/.cache/skyrise-tools/lib_stairs)

data/grand_library/stairs_recordings.json says where each comes from (`source`, `file`), which seconds of it are
used (`cut`) and when each line is read. LibriVox gives its readings to the public domain; the discs of 1912 to
1918 are Victor's, published before 1923 and so out of copyright in the United States. LibriVox voices lose what a
brass horn would lose. The piece that is on no list is our own: `unlisted` comes from data/voices/lib_stairs.json,
which tools/audio/voices.py records.
"""
import json
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LIST = ROOT / "data/grand_library/stairs_recordings.json"
OUT = ROOT / "art/grand_library/stairs/voices"
HORN = "highpass=f=170,lowpass=f=6200,equalizer=f=1100:t=q:w=0.9:g=4,equalizer=f=2600:t=q:w=1.2:g=3,"
DISC = "highpass=f=90,lowpass=f=7000,"
WAX = ("highpass=f=320,lowpass=f=3100,equalizer=f=1300:t=q:w=1:g=6,vibrato=f=1.3:d=0.05,acompressor=threshold=-22dB:ratio=5,volume=1.4[voice];"
       "anoisesrc=d=90:c=pink:a=0.05:r=24000,highpass=f=500,lowpass=f=5200,tremolo=f=2.6:d=0.5[hiss];[voice][hiss]amix=inputs=2:duration=first:normalize=0,")


def cut(source, start, end, sound, to):
    fades = f"afade=t=in:d=0.08,afade=t=out:st={end - start - 0.35:.2f}:d=0.35,"
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-ss", str(start), "-t", str(end - start), "-i", str(source),
                    "-filter_complex", sound + fades + "loudnorm=I=-19:TP=-2", "-ar", "32000", "-ac", "1", "-c:a", "libvorbis", "-b:a", "60k", "-map_metadata", "-1", str(to)], check=True)
    print(to.name, round(to.stat().st_size / 1000), "kB")


def main():
    cache = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / ".cache/skyrise-tools/lib_stairs"
    cache.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    listed = json.loads(LIST.read_text(encoding="utf-8"))
    for booth in ("old", "night", "page"):
        for one in listed[booth]:
            original = cache / f"voice_{one['id']}.mp3"
            if not original.exists():
                url = one["source"].replace("/details/", "/download/") + "/" + one["file"]
                original.write_bytes(urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=120).read())
                time.sleep(3)
            cut(original, *one["cut"], DISC if booth == "old" else HORN, OUT / f"{one['id']}.ogg")
    own = ROOT / "art/voices/lib_stairs/unlisted.ogg"
    if own.exists():
        import numpy
        import soundfile
        voice, rate = soundfile.read(own)
        parts, last = [numpy.zeros(int(0.4 * rate))], 0
        for at, long in listed["unlisted"]["pauses"]: # She was not used to talking to a horn.
            parts += [voice[last:int(at * rate)], numpy.zeros(int(long * rate))]
            last = int(at * rate)
        slow = cache / "unlisted_slow.wav"
        soundfile.write(slow, numpy.concatenate([*parts, voice[last:], numpy.zeros(rate)]), rate)
        cut(slow, 0, listed["unlisted"]["seconds"], WAX, OUT / "unlisted.ogg")


if __name__ == "__main__":
    main()
