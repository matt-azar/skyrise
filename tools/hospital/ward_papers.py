#!/usr/bin/env python3
"""Writes the ward's charts, with Miss Greer's notes, from data/hospital/patients.json.

  python3 tools/hospital/ward_papers.py

It makes data/documents/hospital_ward.json. Edit the notes here, not there.
"""
import json
from pathlib import Path

R = Path(__file__).resolve().parents[2]
patients = json.loads((R / "data/hospital/patients.json").read_text())
medicines = patients["medicines"]

NOTES = {
    "quill": ["12:40  Ticking, after soup.", "2:15  Struck two. A little late.", "4:00  Four. Correct to the second.", "Do not let him near the ward clock. He looks at it like a surgeon."],
    "renner": ["1:10  Asked for the biscuit tin. It is on the low shelf now.", "2:30  Asked who moved the biscuit tin.", "4:00  Asleep with her good hand up.", "There was nothing on the top shelf. She says that is how she knows she was right to check."],
    "tull": ["12:55  Cough. Two stations.", "2:20  Cough. The whole Harbor Line, express.", "3:40  Mr. Dray in bed 5 got up and stood in the aisle with his bag.", "Have asked him to announce that this ward is the last stop."],
    "moss": ["Hiccups today: 2,114. She keeps the tally herself, in pencil, by subject.", "Tried: water, sugar, a fright.", "The fright was Dr. Farrow's idea. She shushed him.", "Turn her page when you pass. She will not ask."],
    "dray": ["1:30  Dreamed Mr. Lindgren's dream. Would not look down.", "2:45  Dreamed the switchboard. Woke saying \"connecting.\"", "3:50  Dreamed something very small, counting.", "I have put him at the far end, where there is less traffic."],
    "abbott": ["Color: poor. Pitch: B, going flat to B flat.", "3:00  Conducted in her sleep. Mr. Tull came in on time.", "The metronome may stay if it is slowed before it is stopped. She says anything else is rude."],
    "visitor": ["Walked in. No complaint. No hurry.", "Bed made up warm, as we do for anybody.", "If they lie down, let them. If they do the round for me, let them do that too.", "Chart is at the front desk. They may keep it."],
    "lindgren": ["Fell eleven inches, off a kitchen step. Has worked at eleven hundred feet for sixteen years.", "2:00  Asked for two eggs, two spoons and a second opinion.", "Says there is a smear on the window across from him. There is."],
    "ivy": ["4:00  Admitted. Nobody at the desk wrote it down.", "Bed 9 is made up for her, and then it wants making again.", "Milk warmed. Milk warmed. Milk warmed.", "Asked how far she has got. She said she would be done by now if people did not keep adding to it."],
    "crane": ["Forty years of nights. Cannot sleep in the dark, and will not sleep in the light.", "2:10  Out of bed, trying the doors. All locked. Pleased.", "3:15  Tried them again.", "Put his glasses away for him. While they are out, he is on duty."],
}
MORE = {
    "ivy": ["I sat with her a while at half past four.", "She wanted to know what floor this was, so I told her. She said yes, she had that one.", "I have not told the day staff. They think bed 9 is empty."],
}


def chart(who, notes, name=None, extra=None):
    p = patients["patients"][who]
    rows = [["Bed", str(p["bed"])], ["Name", p["name"]]]
    if p["work"]:
        rows.append(["Work", p["work"]])
    rows.append(["Age", str(p["age"]) if p["age"] else {"visitor": "Did not say", "ivy": "Eight, or so"}[who]])
    rows.append(["Diet", p["diet"]])
    if p["medicine"]:
        rows.append(["Rx", medicines[p["medicine"]]["name"]])
    first = [{"title": "Hale Memorial", "points": 50}, {"small": "WARD CHART. Leave on the bed."}, {"line": True}, {"columns": rows, "points": 28}, {"line": True},
             {"text": p["complaint"], "points": 30}]
    second = [{"title": "Night notes", "points": 44}, {"line": True}] + [{"hand": n, "points": 44} for n in notes] + [{"gap": 8}, {"hand": "E. Greer", "points": 54}]
    pages = [first, second]
    if extra:
        pages.append([{"title": "Night notes, continued", "points": 40}, {"line": True}] + [{"hand": n, "points": 44} for n in extra] + [{"gap": 8}, {"hand": "E. Greer", "points": 54}])
    return {"name": name or ("your chart" if who == "visitor" else "the chart of " + p["name"]), "style": "typed", "paper": "f1e8d0", "accent": "17307f", "size": [0.22, 0.3], "pages": pages}


docs = {"chart_" + who: chart(who, notes, extra=MORE.get(who)) for who, notes in NOTES.items()}
docs["chart_ivy_asleep"] = chart("ivy", ["4:39  Asleep.", "Pencil down. Milk gone. I checked the glass twice.", "She got to the end of them. I did not wake her to say it is four o'clock again.", "Bed 9: occupied."], extra=None)
docs["log"] = {"name": "the ward book", "style": "letter", "paper": "f1e8d0", "accent": "17307f", "size": [0.2, 0.27], "pages": [
    [{"title": "The round", "points": 56}, {"line": True}, {"hand": "Begin at one and go down. Come back up the other side.", "points": 46},
     {"hand": "One small thing at each bed. The card at the foot says which.", "points": 46}, {"hand": "Take the night lamp. Not for you. So they can see who it is.", "points": 46},
     {"hand": "If somebody is awake, be awake with them.", "points": 46}, {"hand": "E. Greer", "points": 56}],
    [{"title": "Also", "points": 56}, {"line": True}, {"hand": "The star lantern is Nurse Bell's. She made it from a bean tin for the children, and they sent it down to us. Light it when the round is done.", "points": 44},
     {"hand": "A call light goes out by itself when it has been answered.", "points": 44}, {"hand": "The beds are warm. Do not write that in the day book. They will send a man.", "points": 44}, {"hand": "E. Greer", "points": 56}]]}
docs["linen"] = {"name": "the linen list", "style": "typed", "paper": "f1e8d0", "accent": "17307f", "size": [0.16, 0.2], "pages": [[
    {"title": "Linen, week 51", "points": 46}, {"line": True}, {"columns": [["Sheets", "40"], ["Blankets, striped", "22"], ["Pillows", "24"], ["Bottles, hot water", "6"], ["Nightgowns, adult", "20"], ["Nightgown, small", "1"]], "points": 32},
    {"line": True}, {"small": "We did not order a small one. It is in the wash every morning."}]]}
(R / "data/documents/hospital_ward.json").write_text(json.dumps(docs, indent=2, ensure_ascii=False) + "\n")

WARD = {
    "quill": {"short": "wind his clock", "card": "Wind his clock.\nFour turns.", "done": "It ticks. From the pillow, half a beat late, something ticks back.", "lie": "Still warm. The mattress ticks.",
              "temperature": "98.6, on the second.", "pulse": {"gaps": [1.0], "said": "Sixty. Exactly sixty."}, "thanks": "The ticking slows to a polite volume.",
              "drawer": "PLEASE\ndo not wind\nthe patient.\nMiss Greer", "film": "There is the key. It is turning.", "bottle": "Tucked in. It ticks a little faster, being comfortable."},
    "renner": {"short": "fill her carafe", "card": "Fill her carafe\nat the sink.", "done": "Full, and on the low shelf, where she can reach it.", "lie": "Still warm. Everything you want is just out of reach.",
               "temperature": "99.0. She says it was higher.", "pulse": {"gaps": [0.86], "said": "Seventy, and up on its toes."}, "thanks": "The pillow settles. It has stopped aching to be somewhere higher.",
               "drawer": "On the top shelf:\n1. Nothing.\nI checked. Opal", "film": "A clean break, mending. The hand is still reaching."},
    "tull": {"short": "radio, down", "card": "Turn his radio\ndown. He talks\nover it.", "done": "Quiet. The 4:12 has left without anybody.", "lie": "Still warm. It rocks a little, as if over points.",
             "temperature": "99.5, calling at 100 and 101.", "pulse": {"gaps": [0.34, 0.86], "said": "Da-dum, da-dum, da-dum. On time at every stop."}, "thanks": "The cough gets as far as Elmhurst Junction, and changes there for sleep.",
             "drawer": "Lost property:\n1 umbrella\n1 umbrella\n1 umbrella", "film": "Two lungs and a branch line."},
    "moss": {"short": "turn her page", "card": "Turn her page.\nShe will not ask.", "done": "Page 215. It was just getting good.", "lie": "Still warm. The pillow smells of paper.",
             "temperature": "98.4. 98.9. 98.4. That was a hiccup.", "pulse": {"gaps": [0.8, 0.8, 0.8, 0.36, 1.24], "said": "Seventy-four, and one extra."}, "thanks": "You wait for the next one. It does not come. It... no. There it is. Smaller.",
             "drawer": "Cures tried: 41\nCures overdue: 3", "pages": [
                 ["lamp went by on the\nstairs, and then no\nlamp. \"It is only the\nhouse,\" she said,\n\"getting comfort-\"\n\n212", "able.\" But she had\nput her hand on the\nbanister, and it was\nwarm, as if it had\njust been let go.\n\n213"],
                 ["So she sat down on\nthe stair to wait.\nIt was a good stair.\nAll the best ones\nare in the middle.\n\n214", "By and by somebody\nsat down beside her,\nand neither of them\nsaid a word about it\nuntil morning.\n\n215"],
                 ["CHAPTER NINE\n\nIn Which the Lamp\nIs Found to Have\nBeen Lit All Along\n\n216", "\"Well,\" said her aunt\nat breakfast, \"you\nlook as if you had\nslept.\" And, oddly,\nshe had.\n\n217"]]},
    "dray": {"short": "turn his pillow", "card": "Turn his pillow\nto the cool side.", "done": "Cool side up. Whoever was dreaming that can have it back.", "lie": "Still warm. You remember a house you never lived in.",
             "temperature": "97.9. Somebody else's.", "pulse": {"gaps": [1.18, 1.1], "said": "Fifty-two. It belongs to a man asleep in the hotel."}, "thanks": "Tonight he dreams his own: a door, propped open, and a breeze.",
             "drawer": "Returned dreams:\nflying, 3\nteeth, 1\nlate for a ship, 1", "dreams": [
                 "\"Monday. A lighthouse, from the lighthouse's side.\"", "\"Tuesday. Somebody's sister's wedding. Lovely. I did not know a soul.\"", "\"Wednesday. Mine, I think. I was carrying a trunk upstairs and it was not heavy.\"",
                 "\"Thursday. Falling. I handed it back at eleven inches.\"", "\"Tonight. Stairs. A great many stairs, and a small hand on the rail.\""]},
    "abbott": {"short": "metronome, slowly", "card": "Slow her\nmetronome. Then\nlet it stop.", "done": "It stops on the one. She would want that.", "lie": "Still warm. Your fingers want to do scales.",
               "temperature": "98.1. A little flat.", "pulse": {"gaps": [0.7, 0.62, 0.62], "said": "Three-four time. A slow waltz."}, "thanks": "A little color comes into the sheet music.",
               "drawer": "Practice.\nThen sleep.\nThen practice."},
    "visitor": {"short": "turn down the bed", "card": "Turn down the\nblanket. They have\nbeen walking.", "done": "Turned down. It is exactly your size.", "lie": "Warm already. It was expecting you.",
                "temperature": "98.6. That one is yours.", "pulse": {"gaps": [0.92], "said": "Yours. It is doing very well."}, "thanks": "It has your name on it. Sip slowly. Hold still. Think of nothing.",
                "drawer": "Toothbrush: yours\nSlippers: yours\nHurry: none", "film": "Your own hand. It has held a good many things today."},
    "lindgren": {"short": "wipe window 3", "card": "Wipe the smear off\nthe third window.\nHe can see it\nfrom here.", "done": "Clear. In bed 8 the pillow unclenches.", "lie": "Still warm. Lower than it looks.",
                 "temperature": "98.6 and 98.6. He asked for two.", "pulse": {"gaps": [0.3, 0.95], "said": "Two at a time. He does nothing by halves."}, "thanks": "The ankle sighs. It will stay off ladders. It cannot speak for him.",
                 "drawer": "Eleven inches is\nplenty, if you\ndon't expect it.", "film": "A sprain. The foot looks surprised."},
    "ivy": {"short": "sit with her", "card": "Sit with her.\nTell her which\nfloor this is.", "done": "You tell her this is the thirty-ninth. It is a while before you get up.", "lie": "Still warm. It is a very big bed, for her.",
            "temperature": "Warm. It will not say how warm.", "pulse": {"gaps": [0.62], "said": "Quick and light. It gets to thirty-nine, and stops to look around, and goes on."}, "thanks": "",
            "drawer": "how many are there\nplease dont say\nyou dont know", "film": "Small, and quite all right. One arm is up, as if she had a question.", "bottle": "You tuck it in where her feet would be. After a moment it has moved up a little.", "flowers": "One of them is already lying on the pillow."},
    "crane": {"short": "glasses in case", "card": "Put his glasses\nin their case. He\nhas seen enough.", "done": "Folded. The doors can watch themselves.", "lie": "Still warm. From here you can see every door.",
              "temperature": "98.2. He checked it twice on his rounds.", "pulse": {"gaps": [1.08], "said": "Fifty-five. It walks the whole building once an hour."}, "thanks": "Two drops. Then look again. Everything is where he left it.",
              "drawer": "1:00  all quiet\n2:00  all quiet\n3:00  all quiet\n4:00  a visitor.\nNice face."},
}
(R / "data/hospital/ward.json").write_text(json.dumps({"about": "What the ward knows of its patients: the round's card, the pulse and so on. Written by tools/hospital/ward_papers.py.", "patients": WARD}, indent=1, ensure_ascii=False) + "\n")
print("wrote the ward's papers")
