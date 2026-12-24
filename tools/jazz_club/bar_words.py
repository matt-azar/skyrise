#!/usr/bin/env python3
"""What can be mixed at the Lull's bar, what the tables ask for, and the bar's papers.

  python3 tools/jazz_club/bar_words.py

Writes data/jazz_club/bar.json and data/documents/jazz_bar.json. Edit the lists here, not the JSON.
Bottles: how the liquid looks and hides light, the glass, its shape (stock.gd) and label (bar_labels.py), and its taste,
in which each number is how much of that an ounce brings.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def bottle(id, name, tint, stops, glass, shape, label, plain=None, fizz=False, **taste):
    made = {"id": id, "name": name, "plain": plain or name.lower(), "tint": tint, "stops": stops, "glass": glass, "shape": shape, "label": label, "taste": taste}
    return {**made, "fizz": True} if fizz else made


BAR = [
    bottle("gin", "Harrow & Vine Gin", "#e4efe8", .04, "#6fa890", "square", 0, "gin", strong=1, dry=.8, herbal=.3),
    bottle("rye", "Old Ferry Rye", "#b4601c", .5, "#a4541a", "round", 1, "rye", strong=1, dry=.4, warm=.8),
    bottle("cognac", "Vauclair Cognac", "#b8641e", .48, "#9a4a16", "decanter", 2, "cognac", strong=1, warm=1, sweet=.15),
    bottle("sweet", "Porta Rossa Vermouth", "#7c1e14", .65, "#4c1410", "tall", 3, "sweet vermouth", sweet=.5, bitter=.3, herbal=.3, warm=.4),
    bottle("curacao", "Mandarette", "#eeb060", .25, "#c8742a", "squat", 4, "triple orange", sweet=.8, strong=.6, fruit=1),
    bottle("maraschino", "Lustra Maraschino", "#eef0e4", .06, "#c8d6c4", "flask", 5, "maraschino", sweet=.8, strong=.5, fruit=.7),
    bottle("green", "Saint-Orme Green", "#a8c43c", .35, "#7f9a2c", "monk", 6, "Saint-Orme", strong=.9, herbal=2, sweet=.5),
    bottle("violette", "Petite Nuit", "#7a56c8", .55, "#5a3a96", "slim", 7, "violette", floral=3, sweet=.7, strong=.3),
    bottle("champagne", "Duval-Morin Champagne", "#f0dc98", .1, "#2c4430", "champagne", 8, "champagne", fizz=True, dry=.8, bubbly=1),
    bottle("lemon", "Lemon juice", "#efe49a", .5, "#dccf74", "carafe", 9, "lemon", sour=2),
    bottle("lime_juice", "Lime juice", "#d4e29a", .5, "#b4c66c", "carafe", 10, "lime", sour=2),
    bottle("cordial", "Old Fathom Lime Cordial", "#c0d468", .35, "#8fae4a", "slim", 11, "lime cordial", sour=1, sweet=1),
    bottle("honey", "Honey syrup", "#e4a432", .5, "#cf8a22", "jar", 12, "honey", sweet=1.6, warm=.4),
    bottle("sugar", "Sugar syrup", "#f4f0e2", .05, "#e6e2d2", "jar", 13, "sugar", sweet=1.8),
    bottle("bitters", "Dr. Wexcombe's Bitters", "#6a2410", 1.4, "#4a1c0e", "dasher", 14, "bitters", bitter=3, herbal=1),
    bottle("seltzer", "Seltzer", "#e6f2f4", .04, "#3f8f94", "siphon", -1, "seltzer", fizz=True, bubbly=1),
]
OWN = bottle("own", "Your own gin", "#e4efe8", .06, "#a9c8c0", "flask", 15, "your gin", strong=1, dry=.8, herbal=.5)

FOUNTAIN = [
    bottle("cherry_syrup", "Cherry syrup", "#b4122e", .8, "#a01028", "pump", 16, "cherry syrup", sweet=1.4, fruit=1),
    bottle("lemon_syrup", "Lemon syrup", "#ecd860", .5, "#dcc648", "pump", 22, "lemon syrup", sweet=1, sour=1),
    bottle("vanilla_syrup", "Vanilla syrup", "#dcae5c", .5, "#c8964a", "pump", 18, "vanilla syrup", sweet=1.5),
    bottle("chocolate_syrup", "Chocolate syrup", "#3e1e10", 2.2, "#341a0e", "pump", 17, "chocolate syrup", sweet=1.3, warm=.5),
    bottle("sarsaparilla", "Sarsaparilla syrup", "#4e2410", 1.4, "#3c1c0c", "pump", 19, "sarsaparilla", sweet=1.2, herbal=.8),
    bottle("phosphate", "Acid phosphate", "#e8f0ee", .05, "#4a78a0", "dasher", 20, "phosphate", sour=3),
    bottle("milk", "Fresh milk", "#f6f2e6", 1.6, "#f0ede2", "milk", 21, "milk", creamy=1),
    bottle("seltzer", "Seltzer", "#e6f2f4", .04, "#3f8f94", "siphon", -1, "seltzer", fizz=True, bubbly=1),
]

GLASSES = {"coupe": "coupe", "rocks": "rocks glass", "highball": "highball glass", "flute": "flute"}
FOUNTAIN_GLASSES = {"fountain": "soda glass", "dish": "sundae dish", "highball": "phosphate glass"}
GARNISHES = {"cherry": "cherry", "twist": "lemon twist", "lime": "wedge of lime", "orange": "slice of orange", "mint": "sprig of mint"}
TOPPINGS = {"scoop_vanilla": "scoop of vanilla", "scoop_chocolate": "scoop of chocolate", "scoop_strawberry": "scoop of strawberry", "whip": "whipped cream", "cherry": "cherry"}


def recipe(id, name, glass, method, parts, garnish, tint, stops, says, taste, ice=True):
    return {"id": id, "name": name, "glass": glass, "method": method, "ice": ice, "parts": parts, "garnish": garnish, "tint": tint, "stops": stops, "says": says, "taste": taste}


RECIPES = [
    recipe("manhattan", "Manhattan", "coupe", "stir", {"rye": 2, "sweet": 1, "bitters": .25}, {"cherry": 1}, "#a0401a", .6, "Stir it. It isn't angry.", "Rye, wine and a streetcar at the end of the block."),
    recipe("sidecar", "Sidecar", "coupe", "shake", {"cognac": 2, "curacao": .75, "lemon": .75}, {"twist": 1}, "#dc9a3c", .45, "Named for the seat, not the driver.", "Orange, then lemon, then a warm hand on the shoulder."),
    recipe("french_75", "French 75", "flute", "shake", {"gin": 1, "lemon": .5, "sugar": .5, "champagne": 3}, {"twist": 1}, "#efe0a0", .14, "Shake the first three. Champagne goes in last, in the glass.", "Bright as a brass section. You stand up straighter."),
    recipe("gimlet", "Gimlet", "coupe", "shake", {"gin": 2, "cordial": .75}, {"lime": 1}, "#d6e2a4", .35, "Two bottles. No excuses.", "Cold, green, and it bites back."),
    recipe("last_word", "Last Word", "coupe", "shake", {"gin": .75, "green": .75, "maraschino": .75, "lime_juice": .75}, {"cherry": 1}, "#cfdc8c", .42, "Four equal parts. Nobody gets the last one.", "Sixty herbs all talking, and then agreement."),
    recipe("bees_knees", "Bee's Knees", "coupe", "shake", {"gin": 2, "lemon": .75, "honey": .75}, {"twist": 1}, "#eccb6a", .42, "The honey hid the bathtub, once.", "Honey first. The gin comes in by the side door."),
    recipe("rickey", "Gin Rickey", "highball", "build", {"gin": 2, "lime_juice": .5, "seltzer": 4}, {"lime": 1}, "#eaf2dc", .1, "Straight into the glass, over ice. No sugar. Not even if they ask.", "Like opening a window in August."),
    recipe("old_fashioned", "Old Fashioned", "rocks", "stir", {"rye": 2, "sugar": .25, "bitters": .25}, {"orange": 1}, "#b45c1e", .5, "A dash of each. The rye does the talking.", "Slow. It has nowhere to be."),
    recipe("aviation", "Aviation", "coupe", "shake", {"gin": 2, "maraschino": .5, "violette": .25, "lemon": .75}, {"cherry": 1}, "#b4a6dc", .4, "Easy on the violet. It should look like four in the morning.", "Flowers, then height. Then nothing under you at all."),
    recipe("southside", "Southside", "coupe", "shake", {"gin": 2, "lemon": .75, "sugar": .75}, {"mint": 1}, "#dfe6b8", .36, "Clap the mint. Once.", "A garden, with the lights off."),
    recipe("lull", "The Lull", "coupe", "stir", {"cognac": 1.5, "sweet": .75, "maraschino": .25, "bitters": .25}, {"twist": 1}, "#a84a1c", .55, "The house drink. For between sets.", "Everything goes quiet for the length of one breath."),
]
FOUNTAIN_RECIPES = [
    recipe("cherry_phosphate", "Cherry Phosphate", "highball", "stir", {"cherry_syrup": 1, "phosphate": .25, "seltzer": 5}, {"cherry": 1}, "#e23a50", .35, "Respectable, and loud.", "Sharp, sweet and gone up your nose.", False),
    recipe("lemon_phosphate", "Lemon Phosphate", "highball", "stir", {"lemon_syrup": 1, "phosphate": .25, "seltzer": 5}, {}, "#f2e69a", .22, "For the serious reader.", "So sour it is almost a point of view.", False),
    recipe("egg_cream", "Egg Cream", "fountain", "stir", {"chocolate_syrup": 1, "milk": 2, "seltzer": 4}, {}, "#a8785a", 1.1, "No egg. No cream. Nobody knows.", "Chocolate, fizz and a corner store.", False),
    recipe("black_cow", "Black Cow", "fountain", "build", {"sarsaparilla": 1.5, "seltzer": 5}, {"scoop_vanilla": 1}, "#5a2c14", .9, "Float it. Don't stir.", "Two seasons in one glass.", False),
    recipe("reading_circle", "The Reading Circle", "fountain", "stir", {"vanilla_syrup": 1, "milk": 1, "seltzer": 4}, {"scoop_strawberry": 1, "whip": 1}, "#ecd8a8", .7, "The house soda. Two straws, two chapters.", "Pink at the top, and it ends well.", False),
    recipe("long_chapter", "The Long Chapter", "dish", "build", {"chocolate_syrup": 1}, {"scoop_vanilla": 2, "whip": 1, "cherry": 1}, "#3e1e10", 2.2, "Two scoops, then the syrup, then the rest.", "You lose your place, and don't mind.", False),
]

INVENTED = {
    "first": {
        "gin": ["Juniper", "Unlicensed", "Dry"], "own": ["Homemade", "Downstairs", "Unlicensed"], "rye": ["Straight-Faced", "Second Set", "Overcoat"], "cognac": ["Velvet", "Borrowed", "Lamplit"],
        "sweet": ["Widowed", "Upholstered", "Crimson"], "curacao": ["Overdressed", "Citrus", "Matinee"], "maraschino": ["Blushing", "Bow-Tied", "Pretty"], "green": ["Cloistered", "Emerald", "Whispering"],
        "violette": ["Lavender", "Four A.M.", "Swooning"], "champagne": ["Expensive", "Applauding", "Tuxedo"], "lemon": ["Puckered", "Frank", "Bitter Little"], "lime_juice": ["Squinting", "Seagoing", "Green"],
        "cordial": ["Seasick", "Well-Meaning", "Nautical"], "honey": ["Drowsy", "Golden", "Sticky"], "sugar": ["Hopeful", "Sentimental", "Candied"], "bitters": ["Medicinal", "Unforgiving", "Grave"], "seltzer": ["Weightless", "Nervous", "Barely There"],
        "cherry_syrup": ["Rosy", "Sunday", "Blushing"], "lemon_syrup": ["Prim", "Yellow", "Starched"], "vanilla_syrup": ["Polite", "Lace", "Quiet"], "chocolate_syrup": ["Midnight", "Hushed", "Plush"],
        "sarsaparilla": ["Rootbound", "Barefoot", "Porch"], "phosphate": ["Alarming", "Startled", "Electric"], "milk": ["Innocent", "Early", "Bedtime"]},
    "second": {
        "gin": ["Alibi", "Understudy", "Side Door"], "own": ["Secret", "Bathtub", "Cousin"], "rye": ["Handshake", "Trombone", "Uncle"], "cognac": ["Armchair", "Confession", "Encore"],
        "sweet": ["Curtain", "Valentine", "Encore"], "curacao": ["Boutonniere", "Sunrise", "Spotlight"], "maraschino": ["Garter", "Chorus Line", "Wink"], "green": ["Monk", "Hedge", "Rumor"],
        "violette": ["Letter", "Corsage", "Sigh"], "champagne": ["Mistake", "Ovation", "Toast"], "lemon": ["Opinion", "Landlady", "Review"], "lime_juice": ["Sailor", "Remark", "Parrot"],
        "cordial": ["Admiral", "Voyage", "Lagoon"], "honey": ["Lullaby", "Bee", "Slow Dance"], "sugar": ["Promise", "Cheek", "Postcard"], "bitters": ["Audit", "Verdict", "Aunt"], "seltzer": ["Echo", "Second Thought", "Hiccup"],
        "cherry_syrup": ["Cardigan", "Picnic", "Chapter"], "lemon_syrup": ["Librarian", "Glove", "Footnote"], "vanilla_syrup": ["Doily", "Index", "Pew"], "chocolate_syrup": ["Mystery", "Bookmark", "Velvet"],
        "sarsaparilla": ["Porch Swing", "Almanac", "Fiddle"], "phosphate": ["Exclamation", "Spark", "Surprise Ending"], "milk": ["Primer", "Nap", "Bonnet"]},
    "single": {"lemon": "A Glass of Lemon", "lime_juice": "A Glass of Lime", "sugar": "Syrup, Somehow", "honey": "Honey, in a Glass", "seltzer": "Bubbles, Nothing Else", "bitters": "A Mistake",
               "milk": "Milk", "phosphate": "A Chemistry Lesson"},
    "neat": "%s, Neat", "rocks": "%s, Over Ice", "everything": "The Whole Shelf", "ice": "Cold Water, Eventually", "bare": "Garnish, Alone",
    "extra": ["", "", "", " in B-flat", " No. 2", ", Reprise"],
}
# What an unknown mixture tastes of: the first line whose taste is at least this strong.
TASTES = [
    ["bitter", .5, ["That is not how much a dash is.", "It tastes like the end of a contract."]],
    ["sour", 1.0, ["Your face closes for the night.", "It could take the varnish off the piano."]],
    ["floral", .7, ["Like being kissed by somebody's aunt.", "Violets. All of them."]],
    ["sweet", .95, ["Somewhere a dentist sits up in bed.", "It sticks to the story."]],
    ["herbal", .8, ["A meadow, with opinions.", "Somebody boiled a hillside."]],
    ["strong", .85, ["Strong. The room leans in a little.", "It goes down like a dropped tray."]],
    ["creamy", .4, ["Soft all the way through.", "It wants a bib and a nap."]],
    ["bubbly", .5, ["Mostly air, and proud of it.", "It says a good deal and means very little."]],
    ["warm", .4, ["Warm in the middle, like a coat you sat on.", "Not on the card. It has manners, though."]],
    ["", 0, ["You have invented something. Don't tell Gus.", "Not on the card. It could be.", "It is wet, and it is cold.", "Sal would have wiped the bar and said nothing."]],
]


def order(id, says, drinks, near, right, tip=50):
    return {"id": id, "says": says, "drinks": drinks, "near": near, "right": right, "tip": tip}


# near: tastes that will do as well: [taste, at least, at most].
ORDERS = [
    order("bites", "Something cold that bites back.", ["gimlet", "last_word", "rickey"], [["sour", .35, 1.2], ["strong", .4, 1]], "It bit back. Good.", 75),
    order("window", "Whatever is most like opening a window.", ["rickey", "french_75"], [["bubbly", .4, .9]], "Much better. You can hear the street."),
    order("warm", "Brown, warm and not in a hurry.", ["old_fashioned", "manhattan", "lull"], [["warm", .45, 9], ["strong", .5, 1]], "I have missed my train and don't mind.", 75),
    order("celebrate", "We are celebrating. We forget what.", ["french_75"], [["bubbly", .4, 1]], "We remembered! Then we forgot again.", 100),
    order("flowers", "Flowers. But make it a drink.", ["aviation"], [["floral", .1, .7]], "I put the cherry behind my ear."),
    order("honey", "The one with the bees.", ["bees_knees"], [["sweet", .3, .9], ["sour", .3, 1.2]], "Bzz."),
    order("garden", "Something with a leaf in it.", ["southside"], [["herbal", .25, .9]], "I kept the leaf."),
    order("quarrel", "She wants the last word. So do I.", ["last_word"], [["herbal", .4, 1.2]], "We are not speaking. It's lovely.", 75),
    order("motor", "Named after part of a motorcycle.", ["sidecar"], [["fruit", .15, 1], ["warm", .3, 9]], "Vroom."),
    order("city", "The whole borough in a glass, with a cherry on it.", ["manhattan"], [["warm", .5, 9], ["bitter", .1, .9]], "Correct. I live there."),
    order("house", "What does the house drink when the house is tired?", ["lull"], [["warm", .4, 9]], "Oh. That's what the room sounds like.", 75),
    order("grandfather", "What my grandfather had. In the same glass.", ["old_fashioned"], [["warm", .6, 9], ["strong", .6, 1]], "He would have said it was too small.", 75),
    order("sailor", "Two things only, and one of them went to sea.", ["gimlet"], [["sour", .2, .9], ["strong", .5, 1]], "Aye."),
    order("sunrise", "Orange, and serious about it.", ["sidecar"], [["fruit", .2, 1]], "As serious as an orange can be."),
    order("awake", "I play third set. Keep me awake and out of trouble.", ["rickey"], [["bubbly", .5, 1]], "Awake. The other thing I can't promise."),
    order("photograph", "Something pretty. She is taking a picture of it.", ["aviation", "french_75", "southside"], [["floral", .1, .8], ["bubbly", .4, 1]], "It came out better than we did.", 75),
    order("lemon", "Lemon, honey, and whatever the doctor didn't say.", ["bees_knees"], [["sour", .3, 1.2], ["strong", .4, 1]], "My throat thanks you. I'm on in ten minutes."),
    order("stairs", "Strong enough for the stairs. There are forty-four floors of them.", ["old_fashioned", "manhattan", "last_word", "lull"], [["strong", .6, 1.1]], "I took the elevator."),
    order("beer", "A beer. I'm not difficult.", ["beer"], [["bubbly", .3, 1]], "See? Easy.", 25),
    order("critic", "Surprise me. I review for the late edition.", [], [["", 0, 9]], "\"The bar, at least, was awake.\"", 100),
    order("sour", "Not sweet. If it's sweet I'll know.", ["rickey", "gimlet", "manhattan"], [["sour", .25, 1.4], ["strong", .5, 1.1]], "It wasn't sweet. I'd have known.", 75),
    order("quiet", "Something to hold while I listen.", ["old_fashioned", "lull", "rickey"], [["", 0, 9]], "I never drank it. The solo was too good.", 75),
]
NINE = {
    "id": "nine", "says": ["The violet one, please.", "The same, please.", "The same.", "Same.", "You know."], "drinks": ["aviation"], "near": [["floral", .1, .8]], "tip": 100,
    "right": ["Thank you, Sal.", "Perfect, as ever. Is it Tuesday already?", "I'd know it in the dark.", "Tell them I'll sit in on the next one.", "Back in ten minutes."],
}
SERGEANT = {"id": "sergeant", "says": "The Sergeant wouldn't say no to a phosphate.", "drinks": [r["id"] for r in FOUNTAIN_RECIPES], "near": [["bubbly", .3, 1], ["creamy", .2, 9]],
            "right": "On duty. Very refreshing. Saw nothing. Sgt. M.", "tip": 10}
REMARKS = {
    "near": ["Not what I asked for. I'd have it again.", "Close. I closed my eyes and it was closer.", "Nearly. The band says that too.", "I'll allow it."],
    "wrong": ["This is somebody else's drink. I hope they got mine.", "I asked the wrong table, clearly.", "Bold.", "I watered the fern with it. The fern is fine.", "Interesting. Please don't explain.",
              "It was wet. I'll give it that.", "I have had worse, but not on purpose."],
    "empty": ["There was nothing in this. I drank it anyway."],
}


def amount(parts, id):
    n = parts[id]
    if n == .25:
        return "dash"
    whole, rest = int(n), {0: "", .25: "¼", .5: "½", .75: "¾"}[n % 1]
    return (str(whole) if whole else "") + rest + " oz"


HOW = {"stir": "Stir with ice.", "shake": "Shake with ice.", "build": "Build over ice, in the glass."}
DRY_HOW = {"stir": "Stir it in the glass.", "build": "Build it in the glass."}


def card(r, bottles, glasses, garnishes):
    names = {q["id"]: q["name"] for q in bottles}
    last = "champagne" if "champagne" in r["parts"] else None
    trim = ", ".join((("" if n == 1 else "two ") + (garnishes[g] if n == 1 else garnishes[g].replace("scoop", "scoops"))) for g, n in r["garnish"].items())
    how = (HOW if r["ice"] else DRY_HOW)[r["method"]]
    line = f"{how} {glasses[r['glass']].capitalize()}." + (f" {trim.capitalize()}." if trim else "")
    return [{"title": r["name"], "points": 84}, {"line": True}, {"gap": 4}, {"columns": [[amount(r["parts"], id), names[id]] for id in r["parts"]], "points": 50}, {"gap": 6}, {"text": line, "points": 44}, {"gap": 4}, {"hand": r["says"], "points": 56, "color": "8a3a28"}]


PAPER = {"style": "letter", "size": [.15, .2], "paper": "efe4c8", "ink": "18203f", "accent": "b4532f"}
DOCUMENTS = {
    "recipes": {**PAPER, "name": "recipe book", "pages": [card(r, BAR, GLASSES, GARNISHES) for r in RECIPES]},
    "fountain": {**PAPER, "name": "fountain cards", "pages": [card(r, FOUNTAIN, FOUNTAIN_GLASSES, TOPPINGS) for r in FOUNTAIN_RECIPES]},
    "menu": {"name": "drinks card", "style": "deco", "size": [.13, .21], "paper": "14203f", "ink": "e6dabd", "accent": "e08a68", "pages": [[
        {"title": "The Lull", "points": 120, "center": True}, {"line": True}, {"gap": 10},
        *[{"text": r["name"], "points": 50, "center": True} for r in RECIPES], {"gap": 10}, {"line": True},
        {"small": "Beer, by the glass. Seltzer, by the squirt. The kitchen is open when Mrs. Tibbs says so.", "points": 46, "center": True}]]},
    "sal": {"name": "note from Sal", "style": "note", "size": [.14, .18], "pages": [[
        {"hand": "New man, read this.", "points": 70, "color": "8a3a28"},
        {"hand": "1. Slips come up on the spike. Read what they say, not what they mean. Then the other way.", "points": 46},
        {"hand": "2. Table nine has the same thing. Always. Don't suggest.", "points": 46},
        {"hand": "3. If the buzzer goes, pull the coat hook. Stand back from the shelves. Don't try to save the cognac. I tried.", "points": 46},
        {"hand": "4. You are now a soda jerk. Smile.", "points": 46},
        {"hand": "Sal", "points": 64}]]},
    "breakage": {"name": "breakage list", "style": "typed", "size": [.16, .22], "paper": "e9dfc4", "pages": [[
        {"title": "BREAKAGE", "points": 58}, {"small": "Kept by A. Lull. Every bottle is somebody's supper."}, {"line": True},
        {"columns": [["Mar. 1929", "51 bottles", "Raid"], ["Nov. 1930", "58 bottles", "Raid"], ["Nov. 1930", "58 bottles", "Practice"], ["Feb. 1932", "1 bottle", "Teddy"], ["Dec. 1933", "60 bottles", "Repeal. Joy."],
                     ["July 1941", "44 bottles", "Hatch leaned"], ["Aug. 1945", "71 bottles", "Joy again"], ["Tonight", "", ""]], "points": 32},
        {"gap": 14}, {"hand": "The chute goes to the cellar. The rags at the bottom need changing. G.L.", "points": 44}]]},
    "house_rules": {"name": "rules of the bar", "style": "deco", "size": [.36, .46], "paper": "14203f", "ink": "e6dabd", "accent": "e08a68", "pages": [[
        {"title": "House rules", "points": 130, "center": True}, {"line": True}, {"gap": 26},
        {"text": "No requests during a ballad.", "points": 62, "center": True}, {"text": "No ballads by request.", "points": 62, "center": True}, {"text": "Credit is a kind of music. We don't play it.", "points": 62, "center": True},
        {"text": "If you must weep, there is a booth.", "points": 62, "center": True}, {"text": "The clock is right.", "points": 62, "center": True}, {"gap": 30}, {"small": "A. Lull, proprietor", "center": True}]]},
}


def main():
    data = {"bottles": BAR, "own": OWN, "fountain_bottles": FOUNTAIN, "glasses": GLASSES, "fountain_glasses": FOUNTAIN_GLASSES, "garnishes": GARNISHES, "toppings": TOPPINGS,
            "recipes": RECIPES, "fountain_recipes": FOUNTAIN_RECIPES, "invented": INVENTED, "tastes": TASTES, "orders": ORDERS, "nine": NINE, "sergeant": SERGEANT, "remarks": REMARKS}
    lines = []
    for key, value in data.items():
        if isinstance(value, list) or key in ("invented", "remarks"):
            pairs = [json.dumps(q, ensure_ascii=False) for q in value] if isinstance(value, list) else [f"{json.dumps(k)}: {json.dumps(q, ensure_ascii=False)}" for k, q in value.items()]
            a, z = "[]" if isinstance(value, list) else "{}"
            lines.append(f"  {json.dumps(key)}: {a}\n    " + ",\n    ".join(pairs) + f"\n  {z}")
        else:
            lines.append(f"  {json.dumps(key)}: {json.dumps(value, ensure_ascii=False)}")
    (ROOT / "data/jazz_club").mkdir(exist_ok=True)
    (ROOT / "data/jazz_club/bar.json").write_text("{\n" + ",\n".join(lines) + "\n}\n")
    pages = [f"  {json.dumps(k)}: {json.dumps(v, ensure_ascii=False)}" for k, v in DOCUMENTS.items()]
    (ROOT / "data/documents/jazz_bar.json").write_text("{\n" + ",\n".join(pages) + "\n}\n")
    json.loads((ROOT / "data/jazz_club/bar.json").read_text())


main()
