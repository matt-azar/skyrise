#!/usr/bin/env python3
"""Writes the prompter's notes in the margins of the prompt-book: data/julius_caesar/tiring_book.json.

  tools/rome/tiring_book.py

Each note is a scene, a few words of the verse it stands beside, and what the prompter wrote. A number
at the end cuts that many lines. The words are checked against the play.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PLAY = {scene["id"]: [line for _, speech in scene["speeches"] for line in speech.split("\n")] for scene in json.loads((ROOT / "data/julius_caesar/play.json").read_text())["scenes"]}
NOTES = [
    ("1.1", "Enter Flavius, Marullus", "Trumpets off. Crowd ready on the stairs."),
    ("1.1", "a mender of bad soles", "Wait for the laugh."),
    ("1.1", "You blocks, you stones", "Speak to the crowd, upstage."),
    ("1.1", "To towers and windows", "Point to the gallery."),
    ("1.1", "Disrobe the images", "Garland on a SLIP knot."),
    ("1.2", "Beware the Ides of March.", "Plain voice, from the back."),
    ("1.2", "He is a dreamer", "All exit L."),
    ("1.2", "The troubled Tiber chafing", "cut if raining", 6),
    ("1.2", "Another general shout?", "SHOUT 2. Louder than the first."),
    ("1.2", "The fault, dear Brutus", "Do not hurry this."),
    ("1.2", "He loves no plays", "Antony looks up here."),
    ("1.2", "threw up their sweaty night-caps", "9 caps. Collect after the scene."),
    ("1.2", "pluck’d me ope his doublet", "Hooks, not laces."),
    ("1.2", "it was Greek to me", "Casca shrugs."),
    ("1.3", "I met a lion", "Look off R. at the lion."),
    ("1.3", "Thunder", "Sheet, then drum. NOT both."),
    ("1.3", "Held up his left hand", "Bucket standing by."),
    ("2.1", "What, Lucius, ho!", "Lucius asleep on the bench."),
    ("2.1", "their hats are pluck’d about", "6 hats."),
    ("2.1", "Here lies the east", "Point to the stairs.", 0),
    ("2.1", "count the clock", "Clock strikes THREE."),
    ("2.1", "a dish fit for the gods", "Slowly."),
    ("2.1", "Dwell I but in the suburbs", "Portia kneels."),
    ("2.2", "Nor heaven nor earth", "Night-gown, candle, wind."),
    ("2.2", "They could not find a heart", "Heart is on the property table."),
    ("2.2", "Cowards die many times", "Down center."),
    ("2.2", "Give me my robe", "Crimson, the one WITHOUT holes."),
    ("2.3", "Here will I stand till Caesar pass along", "Stand by the arch, L."),
    ("2.4", "Run to the Capitol, and nothing else?", "Lucius runs off R. and back."),
    ("3.1", "The Ides of March are come.", "Everyone on. Trumpet."),
    ("3.1", "constant as the northern star", "All kneel on one knee."),
    ("3.1", "Speak, hands, for me!", "Bladders. All blades PUSHED IN first."),
    ("3.1", "Et tu, Brute?", "Count three before he falls."),
    ("3.1", "How many ages hence", "Look up to the gallery."),
    ("3.1", "Thou art the ruins", "Everyone still until the end."),
    ("3.2", "We will be satisfied; let us be satisfied.", "Whole crowd."),
    ("3.2", "Not that I loved Caesar less", "Crowd claps here."),
    ("3.2", "Friends, Romans, countrymen", "Crowd quiet by “countrymen.”"),
    ("3.2", "ambition should be made", "", 0),
    ("3.2", "You all do know this mantle", "Now the one WITH holes."),
    ("3.2", "seventy-five drachmas", "Crowd cheers."),
    ("3.2", "Take up the body", "Bier has a loose leg. Lift at the head."),
    ("3.3", "I am Cinna the poet", "He runs L. to R."),
    ("3.3", "Tear him for his bad verses", "Loose sheets, 12."),
    ("4.1", "their names are prick’d", "List and pen on the table."),
    ("4.1", "with a spot I damn him", "Dip the pen."),
    ("4.2", "A hot friend cooling", "Drum, far off."),
    ("4.3", "I had rather be a dog", "No barking from the wings."),
    ("4.3", "Portia is dead", "Told twice in this scene. Keep both."),
    ("4.3", "There is a tide in the affairs", "Should be half past four here."),
    ("4.3", "The strings, my lord, are false", "Untune the top string."),
    ("4.3", "How ill this taper burns", "Pinch the wick from below."),
    ("4.3", "Thy evil spirit, Brutus", "Trap open. Gauze down."),
    ("5.1", "Words before blows", "Swords up on SIGN."),
    ("5.1", "rob the Hybla bees", "", 0),
    ("5.1", "why, we shall smile", "They shake hands."),
    ("5.2", "let them all come down", "Everyone on from L."),
    ("5.3", "get higher on that hill", "Hill holds one player only."),
    ("5.3", "Alas, thou hast misconstrued everything", "Kneel by the body."),
    ("5.4", "know me for Brutus", "This is Lucilius, in the blue cloak."),
    ("5.5", "rest on this rock", "Sit GENTLY on the rock."),
    ("5.5", "The ghost of Caesar hath appear’d", "Slowly."),
    ("5.5", "This was the noblest Roman", "Lamps down slowly."),
    ("5.5", "This was a man", "Drum. All exit."),
]


def main():
    out, wrong = [], []
    for scene, words, note, *cut in NOTES:
        if not note and not (cut and cut[0]):
            continue
        if not any(words.lower() in line.lower() for line in PLAY[scene]):
            wrong.append((scene, words))
        out.append({"scene": scene, "at": words, "note": note, **({"cut": cut[0]} if cut and cut[0] else {})})
    if wrong:
        raise SystemExit(f"Not in the play: {wrong}")
    (ROOT / "data/julius_caesar/tiring_book.json").write_text('{\n\t"notes": [\n' + ",\n".join("\t\t" + json.dumps(n, ensure_ascii=False) for n in out) + "\n\t]\n}\n")
    print(len(out), "notes")


main()
