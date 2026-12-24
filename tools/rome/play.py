#!/usr/bin/env python3
"""Cuts the play into scenes and speeches, into data/julius_caesar/play.json.

  tools/rome/play.py pg1522.txt    The plain text of Project Gutenberg's eBook 1522

The words are Shakespeare's and in the public domain. Nothing of the eBook but the play is kept.
A speech is [who, text], and a stage direction is ["", text]. Lines of verse stay apart.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
NUMBERS = {"I": 1, "II": 2, "III": 3, "IV": 4, "V": 5}
text = Path(sys.argv[1]).read_text(encoding="utf-8").split("*** START OF")[1].split("*** END OF")[0]
text = text[text.index("\nACT I\n", text.index("SCENE: Rome")):].replace("\r", "").replace("_", "")
scenes, act = [], 0
for block in re.split(r"\n\s*\n", text):
    lines = [line.strip() for line in block.strip().split("\n")]
    if not lines[0]:
        continue
    if match := re.fullmatch(r"ACT (\w+)", lines[0]):
        act = NUMBERS[match[1]]
    elif match := re.match(r"SCENE (\w+)\. (.+)", " ".join(lines)):
        scenes.append({"id": f"{act}.{NUMBERS[match[1]]}", "place": match[2], "speeches": []})
    elif re.fullmatch(r"[A-Z][A-Z ’,.]+\.", lines[0]) and len(lines) > 1:
        scenes[-1]["speeches"].append([lines[0].rstrip("."), "\n".join(lines[1:])])
    elif lines[0][0] == "[" or re.match(r" ?(Enter|Exit|Exeunt|Re-enter|Alarum|Flourish|Thunder|Sennet|Music)", lines[0]):
        scenes[-1]["speeches"].append(["", " ".join(lines).strip("[]")])
    else: # The same speaker goes on after a stage direction.
        who = next((s[0] for s in reversed(scenes[-1]["speeches"]) if s[0]), "")
        scenes[-1]["speeches"].append([who, "\n".join(lines)])
out = ROOT / "data" / "julius_caesar" / "play.json"
out.write_text("{\n  \"scenes\": [\n" + ",\n".join(
    f'    {{ "id": "{s["id"]}", "place": {json.dumps(s["place"], ensure_ascii=False)}, "speeches": [\n' +
    ",\n".join("      " + json.dumps(x, ensure_ascii=False) for x in s["speeches"]) + "\n    ] }" for s in scenes) + "\n  ]\n}\n", encoding="utf-8")
for s in scenes:
    print(s["id"], s["place"], len(s["speeches"]))
print(sorted({x[0] for s in scenes for x in s["speeches"]}))
