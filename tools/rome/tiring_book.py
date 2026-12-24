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
    ("1.1", "Enter Flavius, Marullus", "Trumpets off. Crowd: 12 in the bill, 1 on the stairs."),
    ("1.1", "a mender of bad soles", "Wait for the groan."),
    ("1.1", "You blocks, you stones", "Not at the front row."),
    ("1.1", "To towers and windows", "Chimneys. In Rome. Let it stand."),
    ("1.1", "Disrobe the images", "Garland on a SLIP knot."),
    ("1.2", "Beware the Ides of March.", "He may not do the voice."),
    ("1.2", "He is a dreamer", "Exit L. Mind the step."),
    ("1.2", "The troubled Tiber chafing", "cut if raining", 6),
    ("1.2", "Another general shout?", "SHOUT 2. Ivy, twice as many."),
    ("1.2", "The fault, dear Brutus", "They know this one. Do not mouth it."),
    ("1.2", "He loves no plays", "Look at the house. Every time."),
    ("1.2", "threw up their sweaty night-caps", "9 caps thrown. 9 to be found again."),
    ("1.2", "pluck’d me ope his doublet", "Hooks, not laces."),
    ("1.2", "it was Greek to me", "It was."),
    ("1.3", "I met a lion", "The lion is off. Look surly at nothing."),
    ("1.3", "Thunder", "Sheet, then drum. NOT both."),
    ("1.3", "Held up his left hand", "Bucket standing by."),
    ("2.1", "What, Lucius, ho!", "He is asleep. Really."),
    ("2.1", "their hats are pluck’d about", "Hats. Six."),
    ("2.1", "Here lies the east", "It does not. That is the stairs.", 0),
    ("2.1", "count the clock", "Clock strikes THREE. Ask no questions."),
    ("2.1", "a dish fit for the gods", "Cook wants this one cut."),
    ("2.1", "Dwell I but in the suburbs", "Quiet in the gods."),
    ("2.2", "Nor heaven nor earth", "Night-gown, candle, wind."),
    ("2.2", "They could not find a heart", "Nor could we. See properties."),
    ("2.2", "Cowards die many times", "Four times on Tuesday, to be sure."),
    ("2.2", "Give me my robe", "Crimson, no holes. NO HOLES."),
    ("2.3", "Here will I stand till Caesar pass along", "And he does stand there."),
    ("2.4", "Run to the Capitol, and nothing else?", "Good boy. Stop him at the wall."),
    ("3.1", "The Ides of March are come.", "House very still."),
    ("3.1", "constant as the northern star", "Kneelers: one knee. The boards."),
    ("3.1", "Speak, hands, for me!", "Bladders. All blades PUSHED IN first."),
    ("3.1", "Et tu, Brute?", "Count three. He will not move."),
    ("3.1", "How many ages hence", "Look up here, once. He always does."),
    ("3.1", "Thou art the ruins", "On until he is done. Do not cough."),
    ("3.2", "We will be satisfied; let us be satisfied.", "All Rome. Mind her throat."),
    ("3.2", "Not that I loved Caesar less", "Clap here. They stop too soon."),
    ("3.2", "Friends, Romans, countrymen", "If he dries: LEND."),
    ("3.2", "ambition should be made", "", 0),
    ("3.2", "You all do know this mantle", "Now the one WITH holes."),
    ("3.2", "seventy-five drachmas", "They cheer. I would."),
    ("3.2", "Take up the body", "Bier wants a leg. Lift at the head."),
    ("3.3", "I am Cinna the poet", "Let him run. Nobody laughs."),
    ("3.3", "Tear him for his bad verses", "Real verses. The author is not told."),
    ("4.1", "their names are prick’d", "Fresh ink. Old names."),
    ("4.1", "with a spot I damn him", "One drop."),
    ("4.2", "A hot friend cooling", "Drum, far off."),
    ("4.3", "I had rather be a dog", "No barking from the wings."),
    ("4.3", "Portia is dead", "Told twice in this scene. Leave both in."),
    ("4.3", "There is a tide in the affairs", "Half past ten if on time."),
    ("4.3", "The strings, my lord, are false", "They are now."),
    ("4.3", "How ill this taper burns", "Pinch the wick from below."),
    ("4.3", "Thy evil spirit, Brutus", "Trap. Gauze. NO bell."),
    ("5.1", "Words before blows", "Swords up on SIGN."),
    ("5.1", "rob the Hybla bees", "", 0),
    ("5.1", "why, we shall smile", "They do not."),
    ("5.2", "let them all come down", "All come down. Seven, and hats."),
    ("5.3", "get higher on that hill", "Hill holds one."),
    ("5.3", "Alas, thou hast misconstrued everything", "As does the balcony."),
    ("5.4", "know me for Brutus", "This is Lucilius. Tell the front row."),
    ("5.5", "rest on this rock", "Rock: SIT GENTLY."),
    ("5.5", "The ghost of Caesar hath appear’d", "I have seen him too. Side stairs."),
    ("5.5", "This was the noblest Roman", "Lamps down slow. Slower."),
    ("5.5", "This was a man", "Hold the book shut until they have gone."),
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
