#!/usr/bin/env python3
"""Writes the Forum's voice lines, quoting the play, and works out when each word is spoken.

  tools/rome/forum_words.py            Write data/voices/rome_forum*.json, after checking every line against the play
  tools/audio/voices.py rome_forum rome_forum_crowd
  tools/rome/forum_words.py timing     Measure the recordings and write data/julius_caesar/forum_words.json

The orator's line lights up word by word, so its words need times. A word's share of the time
between two silences is taken from its length in letters, which is close enough to follow.
"""
import json
import re
import sys
from itertools import combinations
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ANTONY, BRUTUS, CAESAR, ARTEMIDORUS = "bm_fable", "bm_lewis", "bm_george", "am_eric"
ONE, TWO, THREE, FOUR = "am_adam", "af_nova", "am_echo", "af_kore"

SPEECH = {
    "friends": (ANTONY, "3.2", "Friends, Romans, countrymen, lend me your ears;\nI come to bury Caesar, not to praise him."),
    "honourable": (ANTONY, "3.2", "He was my friend, faithful and just to me;\nBut Brutus says he was ambitious,\nAnd Brutus is an honourable man."),
    "daggers": (ANTONY, "3.2", "I fear I wrong the honourable men\nWhose daggers have stabb’d Caesar; I do fear it."),
    "crown": (ANTONY, "3.2", "I thrice presented him a kingly crown,\nWhich he did thrice refuse. Was this ambition?"),
    "wept": (ANTONY, "3.2", "When that the poor have cried, Caesar hath wept;\nAmbition should be made of sterner stuff:"),
    "coffin": (ANTONY, "3.2", "My heart is in the coffin there with Caesar,\nAnd I must pause till it come back to me."),
    "testament": (ANTONY, "3.2", "Let but the commons hear this testament,\nWhich, pardon me, I do not mean to read,"),
    "patience": (ANTONY, "3.2", "Have patience, gentle friends, I must not read it.\nIt is not meet you know how Caesar loved you."),
    "tears": (ANTONY, "3.2", "If you have tears, prepare to shed them now.\nYou all do know this mantle."),
    "cassius": (ANTONY, "3.2", "Look, in this place ran Cassius’ dagger through:"),
    "casca": (ANTONY, "3.2", "See what a rent the envious Casca made:"),
    "brutus": (ANTONY, "3.2", "Through this the well-beloved Brutus stabb’d;"),
    "unkindest": (ANTONY, "3.2", "This was the most unkindest cut of all;"),
    "sweet": (ANTONY, "3.2", "Good friends, sweet friends, let me not stir you up\nTo such a sudden flood of mutiny."),
    "drachmas": (ANTONY, "3.2", "To every Roman citizen he gives,\nTo every several man, seventy-five drachmas."),
    "walks": (ANTONY, "3.2", "Moreover, he hath left you all his walks,\nHis private arbors, and new-planted orchards,\nOn this side Tiber;"),
    "another": (ANTONY, "3.2", "Here was a Caesar! when comes such another?"),
    "work": (ANTONY, "3.2", "Now let it work. Mischief, thou art afoot,\nTake thou what course thou wilt!"),
    "lovers": (BRUTUS, "3.2", "Romans, countrymen, and lovers, hear me for my cause; and be silent,\nthat you may hear."),
    "rome_more": (BRUTUS, "3.2", "Not that I loved Caesar less,\nbut that I loved Rome more."),
    "slaves": (BRUTUS, "3.2", "Had you rather Caesar were living, and die\nall slaves, than that Caesar were dead, to live all free men?"),
    "slew": (BRUTUS, "3.2", "as he\nwas valiant, I honour him; but, as he was ambitious, I slew him."),
    "reply": (BRUTUS, "3.2", "Who is here so\nvile, that will not love his country? If any, speak; for him have I\noffended. I pause for a reply."),
    "dagger": (BRUTUS, "3.2", "I have the same dagger for\nmyself, when it shall please my country to need my death."),
}
CROWD = {
    "tyrant": (ONE, "3.2", "This Caesar was a tyrant."),
    "blest": (THREE, "3.2", "We are blest that Rome is rid of him."),
    "reason": (ONE, "3.2", "Methinks there is much reason in his sayings."),
    "wrong": (TWO, "3.2", "Caesar has had great wrong."),
    "poor_soul": (TWO, "3.2", "Poor soul, his eyes are red as fire with weeping."),
    "will": (THREE, "3.2", "The will, the will! We will hear Caesar’s will."),
    "traitors": (FOUR, "3.2", "They were traitors. Honourable men!"),
    "piteous": (ONE, "3.2", "O piteous spectacle!"),
    "noble": (TWO, "3.2", "O noble Caesar!"),
    "revenged": (TWO, "3.2", "We will be revenged."),
    "most_noble": (TWO, "3.2", "Most noble Caesar! We’ll revenge his death."),
    "never": (ONE, "3.2", "Never, never. Come, away, away!"),
    "fire": (TWO, "3.2", "Go, fetch fire."),
    "none": (FOUR, "3.2", "None, Brutus, none."),
    "live": (ONE, "3.2", "Live, Brutus! live, live!"),
    "let_him": (THREE, "3.2", "Let him be Caesar."),
    "compare": (TWO, "3.2", "I will hear Cassius; and compare their reasons,"),
    "peace": (ONE, "3.2", "Peace, ho!"),
    "stand": (ARTEMIDORUS, "2.3", "Here will I stand till Caesar pass along,"),
    "hail": (ARTEMIDORUS, "3.1", "Hail, Caesar! Read this schedule."),
    "mine_first": (ARTEMIDORUS, "3.1", "O Caesar, read mine first; for mine’s a suit\nThat touches Caesar nearer. Read it, great Caesar."),
    "delay": (ARTEMIDORUS, "3.1", "Delay not, Caesar. Read it instantly."),
    "last": (CAESAR, "3.1", "What touches us ourself shall be last serv’d."),
    "mad": (CAESAR, "3.1", "What, is the fellow mad?"),
}
SPEED = {"friends": 0.9, "coffin": 0.85, "unkindest": 0.85, "work": 0.9, "tears": 0.9, "another": 0.9, "reply": 0.95, "slew": 0.92}


def flat(text):
    return re.sub(r"\s+", " ", text).strip()


def write():
    scenes = {scene["id"]: [flat(words) for _, words in scene["speeches"]] for scene in json.loads((ROOT / "data/julius_caesar/play.json").read_text())["scenes"]}
    for file, lines in (("rome_forum", SPEECH), ("rome_forum_crowd", CROWD)):
        made = {}
        for id, (voice, scene, text) in lines.items():
            assert any(flat(text) in words for words in scenes[scene]), f"not in {scene}: {text}"
            made[id] = {"voice": voice, "text": text, "say": flat(text).replace("’d", "'d").replace("’", "'")}
            if id in SPEED:
                made[id]["speed"] = SPEED[id]
        (ROOT / f"data/voices/{file}.json").write_text(json.dumps({"lines": made}, indent=2, ensure_ascii=False) + "\n")


def spans(path):
    """The stretches of sound in a recording, in seconds, and its length."""
    import numpy as np
    import soundfile
    x, rate = soundfile.read(path)
    step = rate // 100
    loud = np.sqrt([np.mean(x[i:i + step] ** 2) for i in range(0, len(x) - step, step)])
    on = loud > loud.max() * 0.045
    found = []
    for i, yes in enumerate(on):
        if yes:
            if found and i - found[-1][1] <= 12: # A gap under 0.12 s is part of a word.
                found[-1][1] = i + 1
            else:
                found.append([i, i + 1])
    return [(a / 100, b / 100) for a, b in found if b - a > 4], len(x) / rate


def timing():
    made = {}
    for id, (_, _, text) in SPEECH.items():
        sounds, long = spans(ROOT / f"art/voices/rome_forum/{id}.ogg")
        words = text.split()
        weight = [len(re.sub(r"\W", "", w)) + 1.2 for w in words]
        phrases = [[]]
        for i, w in enumerate(words):
            phrases[-1].append(i)
            if re.search(r"[,.;:?!]’?$", w) and i < len(words) - 1:
                phrases.append([])
        # Give each run of phrases a run of sounds, so that all are spoken at about one speed.
        pace = sum(b - a for a, b in sounds) / sum(weight)
        best = (1e9, None)
        for k in range(1, min(len(phrases), len(sounds)) + 1):
            for cut_p in combinations(range(1, len(phrases)), k - 1):
                p = [sum(phrases[i:j], []) for i, j in zip((0,) + cut_p, cut_p + (len(phrases),))]
                for cut_s in combinations(range(1, len(sounds)), k - 1):
                    s = [(sounds[i][0], sounds[j - 1][1]) for i, j in zip((0,) + cut_s, cut_s + (len(sounds),))]
                    cost = sum(abs(b - a - pace * sum(weight[i] for i in run)) for (a, b), run in zip(s, p)) - 0.06 * k
                    best = min(best, (cost, (s, p)), key=lambda c: c[0])
        sounds, phrases = best[1]
        starts = []
        for (a, b), phrase in zip(sounds, phrases):
            total, so_far = sum(weight[i] for i in phrase), 0
            for i in phrase:
                starts.append(round(a + (b - a) * so_far / total, 2))
                so_far += weight[i]
        made[id] = {"starts": starts, "ends": round(sounds[-1][1], 2), "long": round(long, 2)}
        print(id, len(phrases), " ".join(f"{w}@{t}" for w, t in zip(words, starts)))
    (ROOT / "data/julius_caesar/forum_words.json").write_text(json.dumps(made) + "\n")


timing() if sys.argv[1:] == ["timing"] else write()
