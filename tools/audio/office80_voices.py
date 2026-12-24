#!/usr/bin/env python3
"""Records data/voices/office80_voice.json with real pauses, for comic timing.

  tools/audio/office80_voices.py             Record lines that are new or changed
  tools/audio/office80_voices.py --all       Record every line again

"..." in a line is a long pause and the end of a sentence a short one. It uses
the voices and effects of voices.py and leaves the same marks, so voices.py
counts these lines as recorded and does not make them again without the pauses.
"""
import ast
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy
import onnxruntime
import soundfile
from kokoro_onnx import Kokoro

ROOT = Path(__file__).resolve().parent.parent.parent
NAME = "office80_voice"
LONG, SHORT = 0.75, 0.3


def filters():
    for node in ast.parse((ROOT / "tools/audio/voices.py").read_text()).body:
        if isinstance(node, ast.Assign) and node.targets[0].id == "FILTERS":
            return ast.literal_eval(node.value)


def read(kokoro, line):
    """The line's sentences one by one, trimmed and laid out with silences."""
    out, rate = [], 24000
    for i, part in enumerate(re.split(r"\s*\.\.\.\s*", line.get("say", line["text"]))):
        if i:
            out.append(numpy.zeros(int(LONG * rate)))
        sentences = [s for s in re.split(r"(?<=[.?!])\s+", part.strip()) if re.search(r"\w", s)]
        # Very short sentences sound better read together with the next one.
        joined = []
        for sentence in sentences:
            if joined and len(joined[-1]) < 16:
                joined[-1] += " " + sentence
            else:
                joined.append(sentence)
        for j, sentence in enumerate(joined):
            if j:
                out.append(numpy.zeros(int(SHORT * rate)))
            samples, rate = kokoro.create(sentence, voice=line["voice"], speed=line.get("speed", 1.0) * 0.95,
                                          lang="en-gb" if line["voice"][0] == "b" else "en-us")
            loud = numpy.nonzero(numpy.abs(samples) > 0.006)[0]
            out.append(samples[max(loud[0] - 400, 0):loud[-1] + 1200])
    return numpy.concatenate(out), rate


def main():
    folder = Path(os.environ.get("KOKORO", Path.home() / ".cache/skyrise-tools"))
    lines = json.loads((ROOT / f"data/voices/{NAME}.json").read_text(encoding="utf-8"))["lines"]
    out = ROOT / "art/voices" / NAME
    out.mkdir(parents=True, exist_ok=True)
    marks_path = out / "recorded.json"
    marks = json.loads(marks_path.read_text()) if marks_path.exists() and "--all" not in sys.argv else {}
    effects = filters()
    options = onnxruntime.SessionOptions()
    options.intra_op_num_threads = 2
    options.add_session_config_entry("session.intra_op.allow_spinning", "0")  # Kind to a busy computer.
    session = onnxruntime.InferenceSession(str(folder / "kokoro-v1.0.onnx"), options, providers=["CPUExecutionProvider"])
    kokoro = Kokoro.from_session(session, str(folder / "voices-v1.0.bin"))
    for name, line in lines.items():
        mark = hashlib.md5(json.dumps(line, sort_keys=True).encode()).hexdigest()[:10]
        path = out / f"{name}.ogg"
        if marks.get(name) == mark and path.exists():
            continue
        samples, rate = read(kokoro, line)
        with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
            soundfile.write(raw.name, samples, rate)
            # Loudness is measured over a few seconds, so short lines get some quiet to finish in.
            subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", raw.name, "-af",
                            effects[line.get("effect", "")] + ",apad=pad_dur=3,loudnorm=I=-20:TP=-2,"
                            f"atrim=end={len(samples) / rate + 0.15}", "-ar", "24000", "-ac", "1",
                            "-c:a", "libvorbis", "-q:a", "1", str(path)], check=True)
        marks[name] = mark
        marks_path.write_text(json.dumps({k: marks[k] for k in sorted(marks) if k in lines}, indent=1) + "\n")
        print("recorded", name, flush=True)
    for old in out.glob("*.ogg"):
        if old.stem not in lines:
            old.unlink()


main()
