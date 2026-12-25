#!/usr/bin/env python3
"""Writes the ward's charts and cards from data/hospital/patients.json.

  python3 tools/hospital/ward_papers.py

It makes data/documents/hospital_ward.json and data/hospital/ward.json. Edit the words
here, not there.
"""
import json
from pathlib import Path

R = Path(__file__).resolve().parents[2]
patients = json.loads((R / "data/hospital/patients.json").read_text())
medicines = patients["medicines"]

NOTES = {
    "quill": ["12:30  X-ray shows the key in the stomach.", "4:00  No pain. Took some toast."],
    "renner": ["1:10  Wrist elevated on a pillow.", "3:00  Slept. Keep the water carafe within reach of her right hand."],
    "tull": ["12:55  Coughing. Syrup given.", "3:40  Quieter. Turn the radio down when he sleeps."],
    "moss": ["Hiccups continue, about ten a minute.", "Sugar and cold water tried without result."],
    "dray": ["2:45  Woke from a dream. Settled after ten minutes.", "Dr. Farrow asks him to write his dreams down."],
    "abbott": ["Pale. Blood count again on Thursday.", "The metronome helps her fall asleep. Stop it afterward."],
    "visitor": ["Bed ready for rest between tests."],
    "lindgren": ["Ankle swollen. No fracture on X-ray.", "Two eggs at breakfast."],
    "ivy": ["1:00  Awake. Warm milk.", "3:00  Awake. Warm milk."],
    "crane": ["Drops given at midnight.", "Glasses off at night."],
}


def chart(who, notes):
    p = patients["patients"][who]
    rows = [["Bed", str(p["bed"])], ["Name", p["name"]]]
    if p["work"] and who != "visitor":
        rows.append(["Work", p["work"]])
    if p["age"]:
        rows.append(["Age", str(p["age"])])
    rows.append(["Diet", p["diet"]])
    if p["medicine"]:
        rows.append(["Rx", medicines[p["medicine"]]["name"]])
    pages = [[{"title": "Hale Memorial", "points": 50}, {"small": "WARD CHART"}, {"line": True}, {"columns": rows, "points": 28}, {"line": True}, {"text": p["complaint"], "points": 30}],
             [{"title": "Night notes", "points": 44}, {"line": True}] + [{"hand": n, "points": 44} for n in notes] + [{"gap": 8}, {"hand": "E. Greer", "points": 54}]]
    return {"name": "your chart" if who == "visitor" else "the chart of " + p["name"], "style": "typed", "paper": "f1e8d0", "accent": "17307f", "size": [0.22, 0.3], "pages": pages}


docs = {"chart_" + who: chart(who, notes) for who, notes in NOTES.items()}
docs["log"] = {"name": "the ward book", "style": "letter", "paper": "f1e8d0", "accent": "17307f", "size": [0.2, 0.27], "pages": [
    [{"title": "Night round", "points": 56}, {"line": True}, {"hand": "Start at bed 1. Take the night lamp.", "points": 46},
     {"hand": "A card at the foot of each bed says what is needed.", "points": 46},
     {"hand": "Medicines come from the pharmacy. Check the chart before you leave one.", "points": 46}, {"hand": "E. Greer", "points": 56}]]}
docs["linen"] = {"name": "the linen list", "style": "typed", "paper": "f1e8d0", "accent": "17307f", "size": [0.16, 0.2], "pages": [[
    {"title": "Linen, week 51", "points": 46}, {"line": True}, {"columns": [["Sheets", "40"], ["Blankets", "22"], ["Pillows", "24"], ["Hot-water bottles", "3"], ["Nightgowns", "20"]], "points": 32}]]}
(R / "data/documents/hospital_ward.json").write_text(json.dumps(docs, indent=2, ensure_ascii=False) + "\n")

# The round's sheet and card, the drawer's paper and what the X-ray shows.
WARD = {
    "quill": {"short": "wind his clock", "card": "Wind the clock.\nFour turns.", "drawer": "Spare key is\nwith Mrs. Quill.", "film": "Key in the stomach."},
    "renner": {"short": "fill her carafe", "card": "Fill the carafe\nat the sink.", "drawer": "Call Ruth about\nthe cat.", "film": "Fracture of the left wrist."},
    "tull": {"short": "turn radio down", "card": "Turn the radio\ndown.", "drawer": "Umbrella: ask at\nLost Property.", "film": "Lungs clear."},
    "moss": {"short": "turn her page", "card": "Turn the page\nof her book.", "drawer": "Library books\ndue Thursday.", "pages": [
        ["a lamp in the upper\nhall. When she got to\nthe landing the lamp\nwas out.\n\n212", "Clara felt her way\nalong the wall to\nher aunt's door and\nknocked.\n\n213"],
        ["\"The fuse has gone,\"\nsaid her aunt. \"Sit\ndown until I find a\ncandle.\"\n\n214", "They sat by the\nwindow and watched\nthe rain until it\nwas light.\n\n215"],
        ["CHAPTER NINE\n\nThe man from the\nelectric company\ncame at eight.\n\n216", "He asked who had\nbeen in the cellar.\nNobody had been in\nthe cellar.\n\n217"]]},
    "dray": {"short": "turn his pillow", "card": "Turn the pillow\nover.", "drawer": "Boyle takes my\nshift on Friday.", "dreams": ["\"Monday. I carried a trunk up a long staircase.\"", "\"Tuesday. A wedding. I did not know the couple.\"", "\"Wednesday. No dream.\""]},
    "abbott": {"short": "stop metronome", "card": "Slow the\nmetronome, then\nstop it.", "drawer": "Mon. Clara\nTue. Paul\nWed. no lesson"},
    "visitor": {"short": "turn down the bed", "card": "Turn down the\nblanket.", "drawer": "Toothbrush\nSoap\nSlippers", "film": "Hand. Normal."},
    "lindgren": {"short": "wipe window 3", "card": "Wipe the mark off\nthe third window.", "drawer": "Belt and rope are\nwith the porter.", "film": "Ankle. No fracture."},
    "ivy": {"short": "make the bed", "card": "Make the bed.", "drawer": "", "film": "Normal."},
    "crane": {"short": "glasses in case", "card": "Put the glasses\nin their case.", "drawer": "Daughter visits\nSunday at 2:00."},
}
(R / "data/hospital/ward.json").write_text(json.dumps({"about": "What the ward knows of its patients: the round's card, the drawer and so on. Written by tools/hospital/ward_papers.py.", "patients": WARD}, indent=1, ensure_ascii=False) + "\n")
print("wrote the ward's papers")
