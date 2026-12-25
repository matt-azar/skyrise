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
    recipe("manhattan", "Manhattan", "coupe", "stir", {"rye": 2, "sweet": 1, "bitters": .25}, {"cherry": 1}, "#a0401a", .6, "", "Rye and vermouth, a little bitter."),
    recipe("sidecar", "Sidecar", "coupe", "shake", {"cognac": 2, "curacao": .75, "lemon": .75}, {"twist": 1}, "#dc9a3c", .45, "", "Orange and lemon, with cognac."),
    recipe("french_75", "French 75", "flute", "shake", {"gin": 1, "lemon": .5, "sugar": .5, "champagne": 3}, {"twist": 1}, "#efe0a0", .14, "Shake the first three. Add the champagne in the glass.", "Bright, dry and full of bubbles."),
    recipe("gimlet", "Gimlet", "coupe", "shake", {"gin": 2, "cordial": .75}, {"lime": 1}, "#d6e2a4", .35, "", "Cold, sharp and limey."),
    recipe("last_word", "Last Word", "coupe", "shake", {"gin": .75, "green": .75, "maraschino": .75, "lime_juice": .75}, {"cherry": 1}, "#cfdc8c", .42, "Use equal parts.", "Sour, strong and full of herbs."),
    recipe("bees_knees", "Bee's Knees", "coupe", "shake", {"gin": 2, "lemon": .75, "honey": .75}, {"twist": 1}, "#eccb6a", .42, "", "Honey first, then lemon and gin."),
    recipe("rickey", "Gin Rickey", "highball", "build", {"gin": 2, "lime_juice": .5, "seltzer": 4}, {"lime": 1}, "#eaf2dc", .1, "No sugar.", "Light and sour, with plenty of fizz."),
    recipe("old_fashioned", "Old Fashioned", "rocks", "stir", {"rye": 2, "sugar": .25, "bitters": .25}, {"orange": 1}, "#b45c1e", .5, "", "Rye, with a little sugar and orange."),
    recipe("aviation", "Aviation", "coupe", "shake", {"gin": 2, "maraschino": .5, "violette": .25, "lemon": .75}, {"cherry": 1}, "#b4a6dc", .4, "Use only a dash of the Petite Nuit.", "Violet, cherry and lemon."),
    recipe("southside", "Southside", "coupe", "shake", {"gin": 2, "lemon": .75, "sugar": .75}, {"mint": 1}, "#dfe6b8", .36, "Clap the mint before it goes in.", "Lemon and fresh mint."),
    recipe("lull", "The Lull", "coupe", "stir", {"cognac": 1.5, "sweet": .75, "maraschino": .25, "bitters": .25}, {"twist": 1}, "#a84a1c", .55, "The house drink.", "Smooth and warm, with a little cherry."),
]
FOUNTAIN_RECIPES = [
    recipe("cherry_phosphate", "Cherry Phosphate", "highball", "stir", {"cherry_syrup": 1, "phosphate": .25, "seltzer": 5}, {"cherry": 1}, "#e23a50", .35, "", "Sharp and sweet.", False),
    recipe("lemon_phosphate", "Lemon Phosphate", "highball", "stir", {"lemon_syrup": 1, "phosphate": .25, "seltzer": 5}, {}, "#f2e69a", .22, "", "Very sour.", False),
    recipe("egg_cream", "Egg Cream", "fountain", "stir", {"chocolate_syrup": 1, "milk": 2, "seltzer": 4}, {}, "#a8785a", 1.1, "There is no egg or cream in it.", "Chocolate and fizz.", False),
    recipe("black_cow", "Black Cow", "fountain", "build", {"sarsaparilla": 1.5, "seltzer": 5}, {"scoop_vanilla": 1}, "#5a2c14", .9, "Don't stir.", "Sarsaparilla and melting vanilla.", False),
    recipe("reading_circle", "The Reading Circle", "fountain", "stir", {"vanilla_syrup": 1, "milk": 1, "seltzer": 4}, {"scoop_strawberry": 1, "whip": 1}, "#ecd8a8", .7, "The house soda.", "Vanilla, with strawberry on top.", False),
    recipe("long_chapter", "The Long Chapter", "dish", "build", {"chocolate_syrup": 1}, {"scoop_vanilla": 2, "whip": 1, "cherry": 1}, "#3e1e10", 2.2, "Ice cream first, then the syrup, then the rest.", "Cold, thick and very sweet.", False),
]

INVENTED = {
    "first": {
        "gin": ["Juniper", "Dry", "London"], "own": ["Homemade", "Cellar", "House"], "rye": ["Rye", "Amber", "Uptown"], "cognac": ["Velvet", "French", "Brandy"],
        "sweet": ["Crimson", "Torino", "Ruby"], "curacao": ["Orange", "Citrus", "Matinee"], "maraschino": ["Cherry", "Pretty", "Blushing"], "green": ["Emerald", "Green", "Abbey"],
        "violette": ["Lavender", "Violet", "Evening"], "champagne": ["Sparkling", "Tuxedo", "Golden"], "lemon": ["Lemon", "Yellow", "Tart"], "lime_juice": ["Lime", "Seaside", "Tart"],
        "cordial": ["Nautical", "Lime", "Island"], "honey": ["Honey", "Golden", "Clover"], "sugar": ["Candied", "Sugar", "Sweet"], "bitters": ["Bitter", "Aromatic", "Copper"], "seltzer": ["Fizzy", "Silver", "Light"],
        "cherry_syrup": ["Cherry", "Sunday", "Rosy"], "lemon_syrup": ["Lemon", "Yellow", "Summer"], "vanilla_syrup": ["Vanilla", "Lace", "Quiet"], "chocolate_syrup": ["Chocolate", "Midnight", "Plush"],
        "sarsaparilla": ["Porch", "Prairie", "Country"], "phosphate": ["Electric", "Tingling", "Sharp"], "milk": ["Milk", "Early", "Creamy"]},
    "second": {
        "gin": ["Side Door", "Terrace", "Cooler"], "own": ["Cousin", "Special", "Batch"], "rye": ["Trombone", "Uncle", "Local"], "cognac": ["Armchair", "Encore", "Parlor"],
        "sweet": ["Curtain", "Valentine", "Encore"], "curacao": ["Boutonniere", "Sunrise", "Spotlight"], "maraschino": ["Garter", "Chorus Line", "Ribbon"], "green": ["Monk", "Hedge", "Garden"],
        "violette": ["Letter", "Corsage", "Hour"], "champagne": ["Toast", "Ovation", "Gala"], "lemon": ["Sour", "Review", "Drop"], "lime_juice": ["Sailor", "Harbor", "Parrot"],
        "cordial": ["Admiral", "Voyage", "Lagoon"], "honey": ["Lullaby", "Bee", "Slow Dance"], "sugar": ["Cube", "Cheek", "Postcard"], "bitters": ["Tonic", "Stirrup", "Aunt"], "seltzer": ["Fizz", "Fountain", "Splash"],
        "cherry_syrup": ["Cardigan", "Picnic", "Smash"], "lemon_syrup": ["Glove", "Shake", "Fizz"], "vanilla_syrup": ["Doily", "Cloud", "Cream"], "chocolate_syrup": ["Velvet", "Bookmark", "Malt"],
        "sarsaparilla": ["Porch Swing", "Almanac", "Fiddle"], "phosphate": ["Spark", "Fizz", "Tonic"], "milk": ["Primer", "Shake", "Bonnet"]},
    "single": {"lemon": "Lemon Juice", "lime_juice": "Lime Juice", "sugar": "Sugar Syrup", "honey": "Honey Syrup", "seltzer": "Plain Seltzer", "bitters": "Bitters", "milk": "Milk", "phosphate": "Plain Phosphate"},
    "neat": "%s, Neat", "rocks": "%s, Over Ice", "everything": "Mixed Bottles", "ice": "Ice Water", "bare": "A Garnish",
    "extra": ["", "", "", " No. 2", " No. 3", " No. 4"],
}
# What an unknown mixture tastes of: the first line whose taste is at least this strong.
TASTES = [
    ["bitter", .5, ["It is very bitter."]],
    ["sour", 1.0, ["It is very sour."]],
    ["floral", .7, ["It tastes strongly of violets."]],
    ["sweet", .95, ["It is very sweet."]],
    ["herbal", .8, ["It tastes strongly of herbs."]],
    ["strong", .85, ["It is very strong."]],
    ["creamy", .4, ["It is mild and creamy."]],
    ["bubbly", .5, ["It is mostly bubbles."]],
    ["warm", .4, ["It is warming, and not bad."]],
    ["", 0, ["It is not on the card, but it is drinkable."]],
]


def order(id, says, drinks, near, right, tip=50):
    return {"id": id, "says": says, "drinks": drinks, "near": near, "right": right, "tip": tip}


# near: tastes that will do as well: [taste, at least, at most].
ORDERS = [
    order("bites", "Something cold and sour, but strong.", ["gimlet", "last_word", "rickey"], [["sour", .35, 1.2], ["strong", .4, 1]], "Just right. Thank you.", 75),
    order("window", "Something light, with bubbles.", ["rickey", "french_75"], [["bubbly", .4, .9]], "Very refreshing. Thank you."),
    order("warm", "Something brown and warming. No fruit juice.", ["old_fashioned", "manhattan", "lull"], [["warm", .45, 9], ["strong", .5, 1]], "Very good.", 75),
    order("celebrate", "Something with champagne. It is our anniversary.", ["french_75"], [["bubbly", .4, 1]], "Thank you from both of us.", 100),
    order("flowers", "The one that tastes of violets.", ["aviation"], [["floral", .1, .7]], "Lovely. Thank you."),
    order("honey", "The gin drink with honey in it.", ["bees_knees"], [["sweet", .3, .9], ["sour", .3, 1.2]], "Very good."),
    order("garden", "The gin drink with mint.", ["southside"], [["herbal", .25, .9]], "Thank you."),
    order("quarrel", "Gin with the green cordial, please.", ["last_word"], [["herbal", .4, 1.2]], "That was the one.", 75),
    order("motor", "Cognac with orange and lemon.", ["sidecar"], [["fruit", .15, 1], ["warm", .3, 9]], "Thank you."),
    order("city", "Rye and vermouth, with a cherry.", ["manhattan"], [["warm", .5, 9], ["bitter", .1, .9]], "Very good."),
    order("house", "The house drink, please.", ["lull"], [["warm", .4, 9]], "I can see why. Thank you.", 75),
    order("grandfather", "Rye with sugar and bitters, in a short glass.", ["old_fashioned"], [["warm", .6, 9], ["strong", .6, 1]], "Just how I like it.", 75),
    order("sailor", "Gin and lime cordial. Nothing else.", ["gimlet"], [["sour", .2, .9], ["strong", .5, 1]], "Thank you."),
    order("sunrise", "Something with orange in it, not too sweet.", ["sidecar"], [["fruit", .2, 1]], "Very good."),
    order("awake", "A tall drink with plenty of seltzer.", ["rickey"], [["bubbly", .5, 1]], "Thank you."),
    order("photograph", "Something that will look good in a photograph.", ["aviation", "french_75", "southside"], [["floral", .1, .8], ["bubbly", .4, 1]], "It came out well. Thank you.", 75),
    order("lemon", "Gin with lemon and honey. I have a sore throat.", ["bees_knees"], [["sour", .3, 1.2], ["strong", .4, 1]], "That helped. Thank you."),
    order("stairs", "Something strong, please.", ["old_fashioned", "manhattan", "last_word", "lull"], [["strong", .6, 1.1]], "That was strong. Thank you."),
    order("beer", "A beer, please.", ["beer"], [["bubbly", .3, 1]], "Thank you.", 25),
    order("critic", "Whatever you like to make.", [], [["", 0, 9]], "I enjoyed it. Thank you.", 100),
    order("sour", "Something dry. Nothing sweet, please.", ["rickey", "gimlet", "manhattan"], [["sour", .25, 1.4], ["strong", .5, 1.1]], "Just right.", 75),
    order("quiet", "A drink I can take slowly.", ["old_fashioned", "lull", "rickey"], [["", 0, 9]], "Thank you.", 75),
]
NINE = {
    "id": "nine", "says": ["An Aviation, please.", "Another Aviation, please.", "The same, please."], "drinks": ["aviation"], "near": [["floral", .1, .8]], "tip": 100,
    "right": ["Thank you, Sal."],
}
SERGEANT = {"id": "sergeant", "says": "A phosphate for the Sergeant, please.", "drinks": [r["id"] for r in FOUNTAIN_RECIPES], "near": [["bubbly", .3, 1], ["creamy", .2, 9]],
            "right": "Thank you. Sgt. M.", "tip": 10}
REMARKS = {
    "near": ["This isn't quite what I asked for, but I like it.", "Close enough. Thank you."],
    "wrong": ["This isn't what I ordered.", "I think this was meant for another table.", "This is the wrong drink."],
    "empty": ["The glass was empty."],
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
    return [{"title": r["name"], "points": 84}, {"line": True}, {"gap": 4}, {"columns": [[amount(r["parts"], id), names[id]] for id in r["parts"]], "points": 50}, {"gap": 6}, {"text": line, "points": 44}] + ([{"gap": 4}, {"hand": r["says"], "points": 56, "color": "8a3a28"}] if r["says"] else [])


PAPER = {"style": "letter", "size": [.15, .2], "paper": "efe4c8", "ink": "18203f", "accent": "b4532f"}
DOCUMENTS = {
    "recipes": {**PAPER, "name": "recipe book", "pages": [card(r, BAR, GLASSES, GARNISHES) for r in RECIPES]},
    "fountain": {**PAPER, "name": "fountain cards", "pages": [card(r, FOUNTAIN, FOUNTAIN_GLASSES, TOPPINGS) for r in FOUNTAIN_RECIPES]},
    "menu": {"name": "drinks card", "style": "deco", "size": [.13, .21], "paper": "14203f", "ink": "e6dabd", "accent": "e08a68", "pages": [[
        {"title": "The Lull", "points": 120, "center": True}, {"line": True}, {"gap": 10},
        *[{"text": r["name"], "points": 50, "center": True} for r in RECIPES], {"gap": 10}, {"line": True},
        {"small": "Beer and seltzer by the glass. Supper is served at the tables.", "points": 46, "center": True}]]},
    "sal": {"name": "note from Sal", "style": "note", "size": [.14, .18], "pages": [[
        {"hand": "For the new man", "points": 70, "color": "8a3a28"},
        {"hand": "1. Orders come up on the spike. Make the drink and take it to the table on the slip.", "points": 46},
        {"hand": "2. Table nine always has an Aviation.", "points": 46},
        {"hand": "3. If the buzzer goes, pull the coat hook and stand back from the shelves.", "points": 46},
        {"hand": "4. While we are hidden, serve sodas. The recipes are on the fountain cards.", "points": 46},
        {"hand": "Sal", "points": 64}]]},
    "breakage": {"name": "breakage list", "style": "typed", "size": [.16, .22], "paper": "e9dfc4", "pages": [[
        {"title": "BREAKAGE", "points": 58}, {"small": "Kept by A. Lull."}, {"line": True},
        {"columns": [["Mar. 1929", "51 bottles", "Raid"], ["Nov. 1930", "58 bottles", "Raid"], ["Nov. 1930", "58 bottles", "Raid drill"], ["Feb. 1932", "1 bottle", "Dropped"], ["Dec. 1933", "60 bottles", "Repeal party"],
                     ["July 1941", "44 bottles", "Shelf fell"], ["Aug. 1945", "71 bottles", "V-J night"]], "points": 32},
        {"gap": 14}, {"hand": "The bottles go down the chute to the cellar. Please change the rags at the bottom. G.L.", "points": 44}]]},
    "house_rules": {"name": "rules of the bar", "style": "deco", "size": [.36, .46], "paper": "14203f", "ink": "e6dabd", "accent": "e08a68", "pages": [[
        {"title": "House rules", "points": 130, "center": True}, {"line": True}, {"gap": 6},
        {"text": "No requests during a ballad.", "points": 50, "center": True}, {"text": "Please pay when served.", "points": 50, "center": True}, {"text": "No credit.", "points": 50, "center": True},
        {"text": "The telephone is for short calls.", "points": 50, "center": True}, {"gap": 6}, {"small": "A. Lull, proprietor", "center": True}]]},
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
