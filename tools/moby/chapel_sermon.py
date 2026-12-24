#!/usr/bin/env python3
"""Cuts Father Mapple's sermon out of the book, for the chapel on the Moby Dick floor.

  tools/moby/chapel_sermon.py && tools/audio/voices.py moby_chapel

Writes data/voices/moby_chapel.json and data/moby_dick/chapel_service.json. The words are
chapter 9's own. Each line is one unbroken piece of the text, and only whole sentences
between lines are left out, to keep the service under twelve minutes.
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
VOICE = "bm_lewis"
# Paragraphs of the hymn are broken oddly in the source, so its lines are written out and checked.
HYMN = [
    ["The ribs and terrors in the whale,", "Arched over me a dismal gloom,", "While all God’s sun-lit waves rolled by,", "And lift me deepening down to doom."],
    ["I saw the opening maw of hell,", "With endless pains and sorrows there;", "Which none but they that feel can tell—", "Oh, I was plunging to despair."],
    ["In black distress, I called my God,", "When I could scarce believe him mine,", "He bowed his ear to my complaints—", "No more the whale did me confine."],
    ["With speed he flew to my relief,", "As on a radiant dolphin borne;", "Awful, yet bright, as lightning shone", "The face of my Deliverer God."],
    ["My song for ever shall record", "That terrible, that joyful hour;", "I give the glory to my God,", "His all the mercy and the power."],
]
# (id, title, storm at its loudest, speed, lines). A line is "first words ... last words".
SECTIONS = [
    ("text", "The text", 0.3, 0.98, [
        "Beloved shipmates, clinch ... to swallow up Jonah.’",
        "Shipmates, this book, containing ... Jonah’s deep sealine sound!",
        "what a pregnant lesson ... boisterously grand!",
        "We feel the floods ... sea is about us!",
        "But what is this lesson ... pilot of the living God.",
        "But all the things ... endeavors to persuade.",
        "And if we obey God, ... obeying God consists."]),
    ("flight", "Jonah finds a ship", 0.35, 1.04, [
        "With this sin of disobedience ... flee from Him.",
        "He thinks that a ship ... Captains of this earth.",
        "He skulks about ... bound for Tarshish.",
        "And where is Cadiz, shipmates? ... almost unknown sea.",
        "See ye not then, shipmates, ... world-wide from God?",
        "Miserable man! ... cross the seas.",
        "How plainly he’s a fugitive! ... with their adieux.",
        "Strong intuitions ... be no innocent.",
        "In their gamesome ... he’s a bigamist;",
        "So he makes the best of it; ... descends into the cabin."]),
    ("fare", "The passage money", 0.45, 1.04, [
        "‘Who’s there?’ cries the Captain ... for the Customs",
        "Oh! how that harmless question ... But he rallies.",
        "‘I seek a passage ... sail ye, sir?’",
        "‘We sail with the next ... intently eyeing him.",
        "‘No sooner, sir?’ ... goes a passenger.’",
        "Ha! Jonah, that’s another ... from that scent.",
        "‘I’ll sail with ye,’ ... I’ll pay now.’",
        "Now Jonah’s Captain, ... in the penniless.",
        "In this world, shipmates, ... stopped at all frontiers.",
        "He rings every coin ... down for his passage.",
        "‘Point out my state-room, ... there’s thy room.’"]),
    ("lamp", "The crooked lamp", 0.55, 1.0, [
        "All dressed and dusty ... resting on his forehead.",
        "The air is close, and Jonah gasps.",
        "Screwed at its axis ... oscillates in Jonah’s room;",
        "and the ship, heeling over ... levels among which it hung.",
        "But that contradiction ... are all awry.",
        "‘Oh! so my conscience ... all in crookedness!’",
        "so, after sore wrestlings ... drowning down to sleep."]),
    ("storm", "The storm", 1.0, 1.06, [
        "And now the time of tide ... glides to sea.",
        "That ship, my friends, ... contraband was Jonah.",
        "But the sea rebels; ... like to break.",
        "But now when the boatswain ... clattering overboard;",
        "when the wind is shrieking, ... his hideous sleep.",
        "But the frightened master ... arise!’",
        "But at that moment ... over the bulwarks.",
        "And ever, as the white moon ... towards the tormented deep.",
        "The lot is Jonah’s; ... with their questions.",
        "‘What is thine occupation? ... What people?’",
        "‘I am a Hebrew,’ ... the dry land!’",
        "Fear him, O Jonah? ... Lord God then!",
        "But all in vain; ... lay hold of Jonah.",
        "And now behold Jonah ... dropped into the sea;",
        "when instantly an oily calmness ... smooth water behind.",
        "He goes down in the whirling ... jaws awaiting him;",
        "and the whale shoots-to ... upon his prison.",
        "Then Jonah prayed ... weighty lesson.",
        "And here, shipmates, ... grateful for punishment.",
        "Sin not; ... repent of it like Jonah."]),
    ("pilot", "The pilot’s lesson", 0.4, 1.0, [
        "Shipmates, God has laid ... press upon me.",
        "And now how gladly ... listen as you listen,",
        "But God is everywhere; ... he never reached.",
        "Yet even then beyond ... prophet when he cried.",
        "Then God spake unto the fish; ... delights of air and earth;",
        "and ‘vomited out Jonah ... did the Almighty’s bidding.",
        "And what was that, shipmates? ... That was it!",
        "This, shipmates, this is ... who slights it.",
        "Woe to him whom this world ... into a gale!",
        "Woe to him who seeks to please ... more to him than goodness!",
        "Yea, woe to him who, ... himself a castaway!"]),
    ("delight", "Delight", 0.12, 0.97, [
        "But oh! shipmates! ... the woe is deep.",
        "Is not the main-truck ... kelson is low?",
        "Delight is to him—a far, ... own inexorable self.",
        "Delight is to him whose strong ... gone down beneath him.",
        "Delight,—top-gallant delight ... patriot to heaven.",
        "And eternal delight and deliciousness ... here I die.",
        "I have striven to be Thine, ... or mine own.",
        "Yet this is nothing: ... lifetime of his God?"]),
]


def main():
    book = json.loads((ROOT / "data/moby_dick/book.json").read_text(encoding="utf-8"))
    chapter = next(c for c in book["chapters"] if c["title"].startswith("CHAPTER 9."))
    whole = re.sub(r"\s+", " ", " ".join(chapter["paragraphs"]).replace("_", "")).replace("'", "’")
    bare = re.sub(r"[“”]", "", whole)

    def cut(piece):
        first, last = piece.split(" ... ") if " ... " in piece else (piece, piece)
        start = bare.find(first)
        assert start >= 0, first
        end = bare.find(last, start)
        assert end >= 0, last
        text = bare[start:end + len(last)]
        assert text in bare and len(text) < 420, (len(text), text)
        return text.replace("—Jack, he’s robbed a widow; or, Joe, do you mark him; he’s a bigamist;", "—‘Jack, he’s robbed a widow;’ or, ‘Joe, do you mark him; he’s a bigamist;’") # Speech marks, inside the speech

    lines, sections = {}, []

    def add(id, text, speed, say=None):
        spoken = say or text
        spoken = spoken.replace("?—", "? ").replace("?’—", "? ").replace("—‘", ", ").replace("’—", ", ").replace("‘", "").replace("—", ", ").replace("shoots-to", "shoots to")
        spoken = re.sub(r"(?<=[,;.!?])’", "", spoken)
        spoken = re.sub(r",[\s,]*,\s*", ", ", spoken).replace("’", "'")
        lines[id] = {"voice": VOICE, "text": text[0].upper() + text[1:], **({"speed": speed} if speed != 1 else {}), **({"say": spoken} if spoken != text else {})}

    orders = "Starboard gangway, there! side away to larboard—larboard gangway to starboard! Midships! midships!"
    assert orders in bare
    add("orders", orders, 0.95, "Starboard gangway, there! Side away to larboard! Larboard gangway, to starboard! Midships! Midships!")
    ids = []
    for i, verse in enumerate(HYMN):
        assert " ".join(verse) in bare, verse
        add(f"hymn_{i + 1}", "\n".join(verse), 0.88 if i < 3 else 0.98, " ".join(verse))
        ids.append(f"hymn_{i + 1}")
    sections.append({"id": "orders", "title": "Orders, and the hymn read", "storm": 0.25, "lines": ["orders"] + ids})
    sections.append({"id": "hymn", "title": "The hymn sung", "storm": 0.35, "lines": []})
    for id, title, storm, speed, pieces in SECTIONS:
        ids = []
        for i, piece in enumerate(pieces):
            add(f"{id}_{i + 1:02d}", cut(piece), speed)
            ids.append(f"{id}_{i + 1:02d}")
        sections.append({"id": id, "title": title, "storm": storm, "lines": ids})
    path = ROOT / "data/voices/moby_chapel.json"
    path.write_text(json.dumps({"lines": lines}, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    path = ROOT / "data/moby_dick/chapel_service.json"
    path.write_text(json.dumps({"hymn": HYMN, "sections": sections}, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    print(len(lines), "lines,", sum(len(v["text"].split()) for v in lines.values()), "words")


main()
