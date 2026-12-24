#!/usr/bin/env python3
"""Records the lines in data/voices/*.json into art/voices/ with a free synthetic voice.

  tools/audio/voices.py            Record lines that are new or changed
  tools/audio/voices.py hotel      Only one file

Needs the kokoro-onnx package and ffmpeg, and kokoro-v1.0.onnx and
voices-v1.0.bin (Apache 2.0) from its releases in the folder $KOKORO.

Each file has "effects" (names for ffmpeg filters) and "lines":
  {"id": {"voice": "af_heart", "text": "...", "effect": "phone", "speed": 1.0}}
"say" replaces "text" for the recording when spelling and sound differ.
"""
import hashlib
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

import soundfile
from kokoro_onnx import Kokoro

ROOT = Path(__file__).resolve().parent.parent.parent
FILTERS = {
    "": "anull",
    "phone": "highpass=f=350,lowpass=f=3000,acompressor=threshold=-20dB:ratio=6,volume=1.3",
    "radio": "highpass=f=250,lowpass=f=4200,acompressor=threshold=-22dB:ratio=8,volume=1.2",
    "speaker": "highpass=f=300,lowpass=f=4500,aecho=0.8:0.6:45|110:0.25|0.15",
    "tape": "highpass=f=180,lowpass=f=5000,vibrato=f=0.7:d=0.04,volume=1.1",
    "far": "lowpass=f=1500,aecho=0.8:0.7:120|260:0.4|0.25,volume=0.8",
    "backward": "areverse,highpass=f=350,lowpass=f=3000,acompressor=threshold=-20dB:ratio=6,volume=1.3",
    "slow": "rubberband=pitch=0.82:tempo=0.85,aecho=0.8:0.6:70:0.2",
}


def main():
    folder = Path(os.environ.get("KOKORO", Path.home() / ".cache/skyrise-tools"))
    kokoro = None
    for source in sorted((ROOT / "data" / "voices").glob("*.json")):
        if len(sys.argv) > 1 and source.stem not in sys.argv[1:]:
            continue
        data = json.loads(source.read_text(encoding="utf-8"))
        out = ROOT / "art" / "voices" / source.stem
        out.mkdir(parents=True, exist_ok=True)
        stamps_path = out / "recorded.json"
        stamps = json.loads(stamps_path.read_text()) if stamps_path.exists() else {}
        for name, line in data["lines"].items():
            stamp = hashlib.md5(json.dumps(line, sort_keys=True).encode()).hexdigest()[:10]
            path = out / f"{name}.ogg"
            if line.get("silent") or (stamps.get(name) == stamp and path.exists()):
                continue
            kokoro = kokoro or Kokoro(str(folder / "kokoro-v1.0.onnx"), str(folder / "voices-v1.0.bin"))
            samples, rate = kokoro.create(line.get("say", line["text"]), voice=line["voice"],
                                          speed=line.get("speed", 1.0), lang="en-gb" if line["voice"][0] == "b" else "en-us")
            with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
                soundfile.write(raw.name, samples, rate)
                subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", raw.name, "-af",
                                FILTERS[line.get("effect", "")] + ",loudnorm=I=-20:TP=-2", "-ar", "24000", "-ac", "1",
                                "-c:a", "libvorbis", "-q:a", "1", str(path)], check=True)
            stamps[name] = stamp
            print("recorded", source.stem, name)
        for old in out.glob("*.ogg"):
            if old.stem not in data["lines"]:
                old.unlink()
        stamps_path.write_text(json.dumps({k: v for k, v in sorted(stamps.items()) if k in data["lines"]}, indent=1) + "\n")


main()
