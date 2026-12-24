#!/usr/bin/env python3
"""Fetches the listening booths' recordings and cuts them clean.

  tools/assets/lib_stairs_voices.py [CACHE]     (originals are kept in CACHE, by default ~/.cache/skyrise-tools/lib_stairs)

data/grand_library/stairs_recordings.json says where each comes from (`source`, `file`), which seconds of it are
used (`cut`) and when each line is read. LibriVox gives its readings to the public domain; the discs of 1912 to
1918 are Victor's, published before 1923 and so out of copyright in the United States. LibriVox voices lose what a
brass horn would lose.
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


if __name__ == "__main__":
    main()
