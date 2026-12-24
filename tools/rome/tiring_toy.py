#!/usr/bin/env python3
"""Writes the eighteen little plays of the toy theater in the tiring house, and their voices.

  tools/rome/tiring_toy.py && tools/audio/voices.py rome_tiring_1 rome_tiring_2 rome_tiring_3 rome_tiring_4 rome_tiring_5

It writes data/julius_caesar/tiring_toy.json and data/voices/rome_tiring_<act>.json. Every spoken
line is checked against data/julius_caesar/play.json, and the script stops if a word is different.

A beat is a list: what to do, and with what. x runs from -0.9 (the left of the stage) to 0.9, and
depth from 0 (the footlights) to 1. Only "say" and "wait" take time; the rest happen together.
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PLAY = {scene["id"]: scene["speeches"] for scene in json.loads((ROOT / "data/julius_caesar/play.json").read_text())["scenes"]}
VOICES = {"caesar": "bm_george", "brutus": "bm_lewis", "cassius": "bm_daniel", "casca": "am_fenrir", "soothsayer": "am_onyx", "decius": "am_eric", "artemidorus": "am_eric",
          "antony": "bm_fable", "octavius": "am_michael", "calpurnia": "bf_isabella", "portia": "bf_emma", "lucius": "am_liam", "poet": "am_puck", "titinius": "am_eric", "pindarus": "am_liam",
          "lucilius": "am_michael", "marullus": "am_eric", "flavius": "am_michael", "cobbler": "am_puck", "cinna": "am_echo", "lepidus": "am_adam", "strato": "am_adam", "ghost": "bm_george",
          "crowd1": "am_adam", "crowd2": "af_nova", "crowd3": "am_echo", "crowd4": "af_kore"}
# How the play names those whose names here are different.
SPEAKERS = {"calpurnia": "CALPHURNIA", "poet": "CINNA", "crowd1": "FIRST CITIZEN", "crowd2": "SECOND CITIZEN", "crowd3": "THIRD CITIZEN", "crowd4": "FOURTH CITIZEN"}
NAMES = {"poet": "Cinna the poet", "crowd1": "First citizen", "crowd2": "Second citizen", "crowd3": "Third citizen", "crowd4": "Fourth citizen", "ghost": "Ghost"}


def come(who, x, z, side=None): return ["in", who, x, z] + ([side] if side else [])
def go(who, x, z): return ["go", who, x, z]
def out(*who, side=None): return [["out", w] + ([side] if side else []) for w in who]
def do(who, what): return ["do", who, what]
def say(who, words, how="talk"): return ["say", who, words, how]
def wait(s): return ["wait", s]
def hold(who, what): return ["hold", who, what]
def put(what, x, z): return ["put", what, x, z]
def off(what): return ["off", what]
def light(what): return ["light", what]
def noise(what): return ["noise", what]
def all_(names, what): return [["do", n, what] for n in names]


THUNDER = noise("thunder")
CROWD = ["crowd1", "crowd2", "crowd3", "crowd4"]
CONSPIRATORS = ["casca", "cinna", "metellus", "cassius", "brutus"]

SCENES = {
    "1.1": ("street", "day", [
        put("image", -0.55, 0.75), come("crowd1", -0.35, 0.55), come("crowd2", 0.1, 0.65), come("cobbler", 0.3, 0.3), wait(1.4), *all_(["crowd1", "crowd2", "cobbler"], "cheer"), wait(1.2),
        come("flavius", -0.72, 0.2), come("marullus", 0.74, 0.35, "r"), wait(1.2),
        say("flavius", "Hence! home, you idle creatures, get you home.", "point"), do("cobbler", "bow"),
        say("cobbler", "Truly, sir, to wear out their shoes, to get myself into more work."),
        say("cobbler", "But\nindeed, sir, we make holiday to see Caesar", "cheer"), do("crowd1", "cheer"), do("crowd2", "cheer"), wait(0.6),
        say("marullus", "You blocks, you stones, you worse than senseless things!", "rage"), *all_(["crowd1", "crowd2", "cobbler"], "droop"), wait(0.8), *out("crowd2", "crowd1", "cobbler"),
        go("flavius", -0.38, 0.6), say("flavius", "They vanish tongue-tied in their guiltiness.", "talk"), do("flavius", "raise"), off("garland"), wait(1.2)]),
    "1.2": ("public", "day", [
        noise("shout"), come("antony", 0.55, 0.3), come("caesar", 0.12, 0.3), wait(0.6), come("calpurnia", -0.2, 0.55), come("casca", -0.42, 0.7), wait(1.2), come("soothsayer", 0.78, 0.75, "r"), wait(1.0),
        say("soothsayer", "Beware the Ides of March.", "raise"), do("caesar", "turn"), say("caesar", "He is a dreamer; let us leave him. Pass.", "point"),
        *out("antony", "caesar", side="r"), *out("calpurnia", side="r"), *out("soothsayer", "casca", side="r"), come("cassius", -0.2, 0.25), come("brutus", 0.3, 0.25), wait(1.0), noise("shout"),
        say("brutus", "What means this shouting? I do fear the people\nChoose Caesar for their king."),
        say("cassius", "Why, man, he doth bestride the narrow world\nLike a Colossus", "raise"), noise("shout"),
        say("cassius", "The fault, dear Brutus, is not in our stars,\nBut in ourselves, that we are underlings.", "point"), come("casca", 0.72, 0.4, "r"), hold("casca", "crown"), wait(0.8),
        say("casca", "there was a crown offer’d him; and being offer’d him, he put it by\nwith the back of his hand, thus", "raise"), noise("shout"),
        come("caesar", 0.45, 0.85, "r"), say("caesar", "Yond Cassius has a lean and hungry look;\nHe thinks too much: such men are dangerous.", "point"), do("cassius", "bow"), wait(1.0)]),
    "1.3": ("storm", "storm", [
        THUNDER, come("casca", -0.35, 0.3), hold("casca", "sword"), wait(1.2), come("lion", 0.6, 0.45, "r"), wait(1.3), do("lion", "roar"), do("casca", "shake"), wait(0.8),
        say("casca", "Against the Capitol I met a lion,\nWho glared upon me, and went surly by", "shake"), *out("lion", side="l"), THUNDER, come("fire", 0.45, 0.7, "r"), wait(1.0),
        come("cassius", 0.35, 0.25, "r"), wait(1.0), say("cassius", "And why should Caesar be a tyrant then?", "raise"), THUNDER,
        say("cassius", "He were no lion, were not Romans hinds.", "point"), say("casca", "And I will set this foot of mine as far\nAs who goes farthest.", "stamp"),
        go("casca", 0.05, 0.25), do("cassius", "shakehand"), do("casca", "shakehand"), wait(1.0), THUNDER, wait(1.2)]),
    "2.1": ("orchard", "night", [
        come("brutus", -0.3, 0.3), wait(1.4), say("brutus", "It must be by his death", "think"), come("lucius", 0.4, 0.4, "r"), hold("lucius", "letter"), wait(1.0), do("lucius", "bow"), hold("brutus", "letter"), hold("lucius", ""),
        wait(0.8), *out("lucius", side="r"), come("cassius", 0.15, 0.3, "r"), come("casca", 0.4, 0.45, "r"), come("cinna", 0.6, 0.6, "r"), come("metellus", 0.78, 0.35, "r"), wait(1.8),
        noise("clock"), wait(0.9), noise("clock"), wait(0.9), noise("clock"), say("brutus", "Peace! count the clock.", "raise"), say("cassius", "The clock hath stricken three."),
        say("brutus", "Let’s kill him boldly, but not wrathfully;\nLet’s carve him as a dish fit for the gods", "raise"), *all_(["cassius", "casca", "cinna", "metellus"], "raise"), wait(1.0),
        *out("metellus", "cinna", "casca", "cassius", side="r"), wait(0.8), come("portia", -0.72, 0.45), wait(1.0), do("portia", "kneel"),
        say("portia", "Dwell I but in the suburbs\nOf your good pleasure?", "plead"), do("brutus", "droop"), wait(1.2)]),
    "2.2": ("house", "storm", [
        THUNDER, come("caesar", 0.25, 0.4), wait(1.2), come("calpurnia", -0.45, 0.3), wait(1.0), do("calpurnia", "plead"),
        say("calpurnia", "When beggars die, there are no comets seen;\nThe heavens themselves blaze forth the death of princes.", "raise"), noise("comet"), wait(0.8),
        say("caesar", "Cowards die many times before their deaths;\nThe valiant never taste of death but once.", "talk"), do("calpurnia", "kneel"), wait(0.6), come("decius", 0.72, 0.25, "r"), wait(1.0), do("decius", "bow"),
        say("decius", "This dream is all amiss interpreted", "talk"), do("calpurnia", "droop"), say("caesar", "Give me my robe, for I will go.", "raise"), wait(0.4), *out("decius", side="r"), *out("caesar", side="r"), wait(1.2), do("calpurnia", "raise"), wait(1.4)]),
    "2.3": ("street", "day", [
        come("artemidorus", 0.0, 0.25), hold("artemidorus", "letter"), wait(1.6), say("artemidorus", "Caesar, beware of Brutus; take heed of Cassius; come not near Casca;", "read"),
        say("artemidorus", "have an eye to Cinna; trust not Trebonius; mark well Metellus Cimber;", "read"), say("artemidorus", "Here will I stand till Caesar pass along", "stamp"),
        noise("shout"), go("artemidorus", 0.4, 0.15), wait(0.6), say("artemidorus", "If thou read this, O Caesar, thou\nmayest live;", "raise"), wait(0.3), say("artemidorus", "If not, the Fates with traitors do contrive.", "droop"), wait(1.0)]),
    "2.4": ("street", "day", [
        come("portia", -0.3, 0.3), come("lucius", 0.05, 0.4), wait(1.4), say("portia", "I pr’ythee, boy, run to the Senate-house;\nStay not to answer me, but get thee gone.", "point"),
        go("lucius", 0.75, 0.4), wait(1.4), go("lucius", 0.1, 0.35), wait(1.5), say("lucius", "Madam, what should I do?\nRun to the Capitol, and nothing else?", "talk"),
        say("portia", "I have a man’s mind, but a woman’s might.", "think"), come("soothsayer", 0.7, 0.6, "r"), wait(0.8), noise("shout"),
        say("portia", "How hard it is for women to keep counsel!", "plead"), do("soothsayer", "raise"), wait(0.8), *out("lucius", side="r"), wait(0.4), do("portia", "droop"), wait(1.2)]),
    "3.1": ("capitol", "day", [
        put("pompey", 0.62, 0.85), put("chair", 0.1, 0.62), come("caesar", 0.1, 0.42), come("brutus", -0.55, 0.3), come("cassius", -0.75, 0.55), come("casca", 0.42, 0.7, "r"), come("cinna", 0.72, 0.5, "r"), come("metellus", 0.48, 0.2, "r"),
        come("soothsayer", -0.3, 0.8), wait(2.0), say("caesar", "The Ides of March are come."), say("soothsayer", "Ay, Caesar; but not gone.", "raise"), *out("soothsayer", side="l"), do("metellus", "kneel"), wait(0.8),
        say("caesar", "But I am constant as the northern star", "raise"), go("casca", 0.26, 0.52), *[hold(n, "dagger") for n in CONSPIRATORS], wait(0.9),
        say("casca", "Speak, hands, for me!", "stab"), noise("stab"), do("caesar", "shake"), go("cinna", 0.36, 0.34), go("cassius", -0.14, 0.52), wait(0.5), do("cinna", "stab"), noise("stab"), wait(0.4), do("cassius", "stab"), noise("stab"), wait(0.4), do("metellus", "stab"), noise("stab"),
        go("brutus", -0.12, 0.3), wait(0.9), do("caesar", "turn"), do("brutus", "stab"), noise("stab"), wait(0.5), say("caesar", "Et tu, Brute?—Then fall, Caesar!", "droop"), do("caesar", "fall"), light("dusk"), wait(1.6),
        say("cinna", "Liberty! Freedom! Tyranny is dead!", "cheer"), *out("cinna", "casca", "metellus", side="r"), *out("cassius", "brutus", side="l"), wait(1.4), come("antony", 0.45, 0.3, "r"), wait(1.2), do("antony", "kneel"),
        say("antony", "O mighty Caesar! Dost thou lie so low?", "plead"), wait(1.2)]),
    "3.2": ("forum", "day", [
        put("rostra", 0.45, 0.55), come("crowd1", -0.72, 0.3), come("crowd2", -0.45, 0.2), come("crowd3", -0.25, 0.45), come("crowd4", -0.6, 0.6), wait(1.2), come("brutus", 0.45, 0.55, "r"), wait(1.4),
        say("brutus", "Not that I loved Caesar less,\nbut that I loved Rome more.", "raise"), *all_(CROWD, "cheer"), wait(1.0), *out("brutus", side="r"), wait(0.8), put("bier", 0.12, 0.22), come("antony", 0.45, 0.55, "r"), wait(1.4),
        say("antony", "Friends, Romans, countrymen, lend me your ears;\nI come to bury Caesar, not to praise him.", "raise"),
        say("antony", "But Brutus says he was ambitious,\nAnd Brutus is an honourable man.", "talk"), say("crowd1", "Methinks there is much reason in his sayings.", "think"),
        say("antony", "If you have tears, prepare to shed them now.", "plead"), *all_(CROWD, "droop"), wait(1.0), light("fire"), *[hold(n, "torch") for n in CROWD], *all_(CROWD, "rage"),
        say("crowd1", "We’ll burn his body in the holy place", "rage"), noise("shout"), off("bier"), *out(*CROWD, side="l"), wait(1.4),
        say("antony", "Now let it work. Mischief, thou art afoot,\nTake thou what course thou wilt!", "raise"), wait(1.0)]),
    "3.3": ("street", "fire", [
        come("poet", 0.1, 0.25), hold("poet", "verses"), wait(1.4), come("crowd1", -0.6, 0.3), come("crowd2", 0.65, 0.3, "r"), come("crowd3", -0.35, 0.6), come("crowd4", 0.45, 0.65, "r"), wait(1.2),
        say("crowd1", "What is your name?", "point"), say("crowd2", "Whither are you going?", "point"), say("crowd3", "Where do you dwell?", "point"), say("poet", "Truly, my name is Cinna.", "bow"),
        say("crowd1", "Tear him to pieces! He’s a conspirator.", "rage"), *all_(CROWD, "rage"), say("poet", "I am Cinna the poet, I am Cinna the poet.", "plead"), say("crowd4", "Tear him for his bad verses", "rage"),
        *[go(n, x, z) for n, x, z in (("crowd1", -0.08, 0.2), ("crowd2", 0.28, 0.2), ("crowd3", 0.0, 0.42), ("crowd4", 0.22, 0.42))], wait(0.8), noise("tear"), noise("paper"), do("poet", "fall"), hold("poet", ""), wait(1.8),
        *out(*CROWD, side="l"), wait(1.8), light("dusk"), wait(1.6)]),
    "4.1": ("antony", "candle", [
        put("table", 0.05, 0.35), come("antony", -0.35, 0.35), come("octavius", 0.45, 0.35, "r"), come("lepidus", 0.05, 0.65, "r"), hold("antony", "quill"), wait(2.0),
        say("antony", "These many then shall die; their names are prick’d.", "talk"), noise("quill"), say("octavius", "Your brother too must die; consent you, Lepidus?", "point"), say("lepidus", "I do consent", "droop"), noise("quill"),
        say("antony", "He shall not live; look, with a spot I damn him.", "stab"), noise("quill"), do("lepidus", "bow"), wait(0.8), *out("lepidus", side="r"), wait(1.2),
        say("antony", "This is a slight unmeritable man,\nMeet to be sent on errands.", "point"), do("octavius", "think"), wait(1.2)]),
    "4.2": ("camp", "dusk", [
        noise("drum"), come("brutus", -0.3, 0.3), come("lucilius", -0.65, 0.5), wait(1.4), say("brutus", "Thou hast describ’d\nA hot friend cooling.", "think"), noise("drum"), come("cassius", 0.4, 0.3, "r"), come("soldier1", 0.68, 0.55, "r"), come("soldier2", 0.85, 0.3, "r"), wait(1.6),
        say("cassius", "Most noble brother, you have done me wrong.", "rage"), say("brutus", "Judge me, you gods; wrong I mine enemies?\nAnd if not so, how should I wrong a brother?", "raise"),
        *all_(["soldier1", "soldier2", "lucilius"], "turn"), wait(0.8), say("brutus", "Speak your griefs softly", "bow"), *out("lucilius", side="l"), *out("soldier1", "soldier2", side="r"), wait(1.2), *out("cassius", "brutus", side="l"), wait(1.2)]),
    "4.3": ("tent", "candle", [
        put("table", 0.35, 0.55), come("brutus", 0.1, 0.3), come("cassius", -0.4, 0.3), wait(1.4), say("brutus", "Remember March, the Ides of March remember", "point"), hold("cassius", "dagger"),
        say("cassius", "There is my dagger,\nAnd here my naked breast;", "plead"), say("brutus", "No man bears sorrow better. Portia is dead.", "droop"), hold("cassius", ""), go("cassius", -0.14, 0.3), do("cassius", "shakehand"), do("brutus", "shakehand"), wait(1.6), *out("cassius", side="l"),
        come("lucius", 0.65, 0.35, "r"), hold("lucius", "lute"), wait(1.2), noise("lute"), wait(2.4), do("lucius", "sleep"), say("brutus", "This is a sleepy tune.", "talk"), light("ghost"), come("ghost", -0.55, 0.65), wait(1.6),
        do("brutus", "shake"), say("brutus", "Ha! who comes here?", "shake"), say("ghost", "Thy evil spirit, Brutus.", "raise"), say("ghost", "To tell thee thou shalt see me at Philippi.", "point"), *out("ghost", side="l"), wait(1.6), light("candle"), wait(0.8)]),
    "5.1": ("plain", "day", [
        noise("drum"), come("octavius", 0.45, 0.25, "r"), come("antony", 0.65, 0.4, "r"), come("soldier3", 0.85, 0.65, "r"), come("brutus", -0.42, 0.25), come("cassius", -0.62, 0.4), come("soldier1", -0.84, 0.65), wait(1.8),
        say("brutus", "Words before blows: is it so, countrymen?", "raise"), say("octavius", "Not that we love words better, as you do.", "point"), say("brutus", "Good words are better than bad strokes, Octavius.", "talk"),
        say("antony", "In your bad strokes, Brutus, you give good words;\nWitness the hole you made in Caesar’s heart", "rage"), hold("octavius", "sword"), do("octavius", "raise"), noise("drum"), wait(1.0), *out("octavius", "antony", "soldier3", side="r"), wait(1.0),
        go("cassius", -0.1, 0.25), do("brutus", "turn"), wait(1.0), say("brutus", "If we do meet again, why, we shall smile;\nIf not, why then this parting was well made.", "talk"), do("brutus", "shakehand"), do("cassius", "shakehand"), wait(1.4)]),
    "5.2": ("plain", "dusk", [
        noise("drum"), come("messala", -0.1, 0.4), come("brutus", -0.55, 0.2), wait(1.4), say("brutus", "Ride, ride, Messala, ride, and give these bills\nUnto the legions on the other side.", "point"), hold("messala", "letter"),
        noise("hooves"), do("messala", "mount"), wait(0.8), go("messala", 0.7, 0.4), wait(1.2), go("messala", -0.7, 0.6), wait(1.8), go("messala", 0.6, 0.75), noise("drum"), hold("brutus", "sword"),
        say("brutus", "Ride, ride, Messala; let them all come down.", "raise"), *out("messala", side="r"), come("soldier1", 0.0, 0.5), come("soldier2", 0.3, 0.6), noise("shout"), wait(0.8), *out("soldier1", "soldier2", "brutus", side="r"), wait(1.6)]),
    "5.3": ("hill", "dusk", [
        put("hill", 0.55, 0.7), come("cassius", -0.3, 0.3), come("pindarus", 0.0, 0.35), wait(1.4), say("cassius", "Go, Pindarus, get higher on that hill,\nMy sight was ever thick.", "point"), go("pindarus", 0.55, 0.7), wait(2.0), noise("shout"),
        say("pindarus", "O my lord!", "rage"), go("pindarus", -0.02, 0.32), wait(1.6), hold("pindarus", "sword"), say("cassius", "Caesar, thou art reveng’d,\nEven with the sword that kill’d thee.", "raise"), do("pindarus", "stab"), noise("stab"), do("cassius", "fall"), wait(1.4), *out("pindarus", side="r"),
        come("titinius", 0.1, 0.3, "r"), hold("titinius", "wreath"), wait(1.8), do("titinius", "kneel"), say("titinius", "Alas, thou hast misconstrued everything!", "plead"), do("titinius", "fall"), wait(1.2),
        come("brutus", 0.45, 0.2, "r"), wait(1.2), say("brutus", "The last of all the Romans, fare thee well!", "raise"), wait(1.2)]),
    "5.4": ("hill", "dusk", [
        noise("drum"), come("lucilius", -0.1, 0.3), hold("lucilius", "sword"), come("soldier3", 0.6, 0.3, "r"), come("soldier4", 0.75, 0.55, "r"), wait(1.4), say("lucilius", "And I am Brutus, Marcus Brutus, I;", "raise"), hold("soldier3", "sword"), hold("soldier4", "sword"),
        do("soldier3", "stab"), do("lucilius", "stab"), noise("clash"), wait(0.7), do("soldier4", "stab"), do("lucilius", "stab"), noise("clash"), wait(0.7), do("soldier3", "stab"), noise("clash"), hold("lucilius", ""), do("lucilius", "kneel"), wait(0.8), come("antony", 0.3, 0.2, "r"), wait(1.4),
        say("antony", "This is not Brutus, friend; but, I assure you,\nA prize no less in worth.", "talk"), do("lucilius", "rest"), say("lucilius", "When you do find him, or alive or dead,\nHe will be found like Brutus, like himself.", "raise"), do("antony", "bow"), wait(1.4)]),
    "5.5": ("rock", "night", [
        put("rock", -0.35, 0.55), come("brutus", -0.1, 0.3), come("strato", 0.35, 0.4, "r"), come("volumnius", -0.65, 0.35), wait(1.8), say("brutus", "Come, poor remains of friends, rest on this rock.", "talk"), do("volumnius", "kneel"),
        say("brutus", "The ghost of Caesar hath appear’d to me\nTwo several times by night;", "think"), light("ghost"), come("ghost", -0.72, 0.85, "l"), wait(1.0), noise("shout"), hold("strato", "sword"),
        say("strato", "Give me your hand first. Fare you well, my lord.", "droop"), do("strato", "shakehand"), do("brutus", "shakehand"), wait(1.0), say("brutus", "Caesar, now be still:\nI kill’d not thee with half so good a will.", "raise"), do("strato", "raise"), go("brutus", 0.12, 0.34), wait(0.5), noise("stab"), do("brutus", "fall"),
        *out("ghost", side="l"), wait(1.6), light("night"), come("antony", 0.62, 0.2, "r"), come("octavius", 0.8, 0.45, "r"), wait(1.4), say("antony", "This was the noblest Roman of them all.", "bow"),
        say("antony", "This was a man!", "raise"), *all_(["antony", "octavius", "strato", "volumnius"], "bow"), wait(1.8)]),
}


def squash(text):
    return re.sub(r"\s+", " ", text).strip()


def main():
    scenes, files, wrong = {}, {}, []
    for id, (place, mood, beats) in SCENES.items():
        lines = files.setdefault(id[0], {})
        n, made = 0, []
        for beat in beats:
            if beat[0] == "say":
                who, words, how = beat[1:]
                speaker = SPEAKERS.get(who, who.upper())
                if not any(name == speaker and squash(words) in squash(speech) for name, speech in PLAY[id]):
                    near = [squash(speech) for name, speech in PLAY[id] if any(squash(words)[i:i + 14] in squash(speech) for i in (0, 9, 18))]
                    wrong.append(f"{id} {speaker}: {squash(words)!r}\n    near: {near[:1]}")
                n += 1
                key = f"{id.replace('.', '_')}_{n}"
                line = {"voice": VOICES[who], "text": words}
                # The model reads a line break as a full stop, and trips on old spellings.
                spoken = squash(words).replace("’d", "'d").replace("’", "'").replace("—", ", ").replace("pr'ythee", "prithee").replace("prick'd", "pricked").replace("kill'd", "killed").replace("offer'd", "offered").replace("describ'd", "described").replace("reveng'd", "revenged").replace("Et tu, Brute", "Et too, Brootay").replace("appear'd", "appeared")
                if spoken != words:
                    line["say"] = spoken
                if who == "soothsayer":
                    line["speed"] = 0.85
                if who == "ghost":
                    line["effect"] = "slow"
                lines[key] = line
                made.append(["say", who, f"rome_tiring_{id[0]}/{key}", how])
            else:
                made.append(beat)
        scenes[id] = {"place": place, "light": mood, "beats": made}
    if wrong:
        raise SystemExit("Not in the play:\n" + "\n".join(wrong))
    for act, lines in files.items():
        assert len(lines) <= 25, (act, len(lines))
        (ROOT / f"data/voices/rome_tiring_{act}.json").write_text(json.dumps({"lines": lines}, indent="\t", ensure_ascii=False) + "\n")
    body = ",\n".join('\t\t"%s": {"place": "%s", "light": "%s", "beats": [\n%s\n\t\t]}' % (k, v["place"], v["light"], ",\n".join("\t\t\t" + json.dumps(b, ensure_ascii=False) for b in v["beats"])) for k, v in scenes.items())
    (ROOT / "data/julius_caesar/tiring_toy.json").write_text('{\n\t"names": %s,\n\t"speakers": %s,\n\t"scenes": {\n%s\n\t}\n}\n' % (json.dumps(NAMES), json.dumps(SPEAKERS), body))
    print(sum(map(len, files.values())), "lines", {k: len(v) for k, v in files.items()})


main()
