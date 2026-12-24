class_name LullBarDrinks
## What the Lull's bar can pour, what it makes, and what anybody would honestly say of it.
## The words are written by tools/jazz_club/bar_words.py.

const PATH := "res://data/jazz_club/bar.json"
const NEAR := 0.45 # Ounces off that still count.

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
	return _data


static func bottle(id: String) -> Dictionary:
	if id == "own":
		return data().own
	for list: String in ["bottles", "fountain_bottles"]:
		for entry: Dictionary in data()[list]:
			if entry.id == id:
				return entry
	return {}


static func recipe(id: String) -> Dictionary:
	for list: String in ["recipes", "fountain_recipes"]:
		for entry: Dictionary in data()[list]:
			if entry.id == id:
				return entry
	return {}


## Gin made in the cellar counts as gin.
static func plain_parts(parts: Dictionary) -> Dictionary:
	var made: Dictionary = {}
	for id: String in parts:
		var as_id := "gin" if id == "own" else id
		made[as_id] = float(made.get(as_id, 0.0)) + float(parts[id])
	return made


## How much of each taste there is in a drink, an ounce at a time. "cold" is 1 for a cold one.
static func tastes(mix: Dictionary) -> Dictionary:
	var sum: Dictionary = {}
	var ounces := 0.0
	for id: String in mix.parts:
		var amount := float(mix.parts[id])
		ounces += amount
		var brings: Dictionary = bottle(id).get("taste", {})
		for kind: String in brings:
			sum[kind] = float(sum.get(kind, 0.0)) + float(brings[kind]) * amount
	for kind: String in sum:
		sum[kind] = float(sum[kind]) / maxf(ounces, 0.01)
	if int((mix.garnish as Dictionary).get("mint", 0)) > 0:
		sum["herbal"] = float(sum.get("herbal", 0.0)) + 0.2
	sum["cold"] = 1.0 if bool(mix.ice) else 0.0
	sum["ounces"] = ounces
	return sum


## What a finished glass is: id (if it is on the card), name, taste, and note, which says what is off.
static func judge(mix: Dictionary, fountain := false) -> Dictionary:
	var parts := plain_parts(mix.parts)
	var best: Dictionary = {}
	var fewest: Array = []
	for entry: Dictionary in data()["fountain_recipes" if fountain else "recipes"]:
		var off := _faults(entry, parts, mix, fountain)
		if best.is_empty() or off.size() < fewest.size():
			best = entry
			fewest = off
	if fewest.is_empty():
		var taste: String = best.taste
		if (mix.parts as Dictionary).has("own"):
			taste += " And it was made downstairs."
		return {"id": best.id, "name": best.name, "taste": taste, "note": ""}
	if fewest.size() == 1 and parts.size() > 1:
		return {"id": "", "near": best.id, "name": "Almost " + _with_article(best.name), "taste": "Close. " + String(fewest[0]), "note": "Almost. " + String(fewest[0])}
	return {"id": "", "name": _invent(mix, parts), "taste": _describe(mix), "note": ""}


## Everything that keeps this from being that drink, worst first.
static func _faults(entry: Dictionary, parts: Dictionary, mix: Dictionary, fountain: bool) -> Array:
	var off: Array = []
	var wanted: Dictionary = entry.parts
	for id: String in wanted:
		var has := float(parts.get(id, 0.0))
		var plain: String = bottle(id).plain
		if has < 0.1:
			off.append("There is no %s in it." % plain)
		elif has < float(wanted[id]) - (NEAR if float(wanted[id]) >= 1.0 else 0.3):
			off.append("It wants more %s." % plain)
		elif has > float(wanted[id]) + (NEAR if float(wanted[id]) >= 1.0 else 0.35):
			off.append("Too much %s." % plain)
	for id: String in parts:
		if not wanted.has(id) and float(parts[id]) > 0.15:
			off.append("The %s has no business in there." % String(bottle(id).plain))
	if off.size() > 1: # A different drink. The rest hardly matters.
		return off
	if bool(entry.ice) and not bool(mix.ice):
		off.append("It is as warm as the room.")
	elif String(entry.method) != String(mix.method):
		off.append({"stir": "It should be stirred.", "shake": "It should be shaken.", "build": "It should be left alone in its glass."}[entry.method])
	elif String(entry.glass) != String(mix.glass):
		off.append("It belongs in a %s." % String(data()["fountain_glasses" if fountain else "glasses"][entry.glass]))
	var names: Dictionary = data()["toppings" if fountain else "garnishes"]
	for what: String in names:
		var need := int((entry.garnish as Dictionary).get(what, 0))
		var there := int((mix.garnish as Dictionary).get(what, 0))
		if need > there:
			off.append("All it wants is a %s." % String(names[what]) if what != "whip" else "All it wants is whipped cream.")
		elif there > need:
			off.append("The %s is a bit much." % String(names[what]))
	return off


static func _describe(mix: Dictionary) -> String:
	var found := tastes(mix)
	for line: Array in data().tastes:
		if String(line[0]).is_empty() or float(found.get(line[0], 0.0)) >= float(line[1]):
			return pick(line[2], _seed(mix.parts))
	return ""


static func _invent(mix: Dictionary, parts: Dictionary) -> String:
	var words: Dictionary = data().invented
	var ids := (mix.parts as Dictionary).keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return float(mix.parts[a]) > float(mix.parts[b]))
	if ids.is_empty():
		return words.ice if bool(mix.ice) else words.bare
	if ids.size() == 1:
		if (words.single as Dictionary).has(ids[0]):
			return words.single[ids[0]]
		return String(words.rocks if bool(mix.ice) else words.neat) % String(bottle(ids[0]).name)
	if ids.size() >= 7:
		return words.everything
	var number := _seed(parts) + String(mix.glass).length()
	return "The %s %s%s" % [pick(words.first[ids[0]], number), pick(words.second[ids[1]], number / 3), pick(words.extra, number / 2)]


## The same mixture always gets the same name.
static func _seed(parts: Dictionary) -> int:
	var number := 0
	for id: String in parts:
		number += roundi(float(parts[id]) * 2.0) * (id.unicode_at(0) + id.length())
	return number


static func pick(list: Array, number: int) -> String:
	return list[posmod(number, list.size())]


static func _with_article(title: String) -> String:
	if title.begins_with("The "):
		return "the " + title.substr(4)
	return ("an " if title[0] in "AEIOU" else "a ") + title


## How well a drink answers an order: 2 for what was meant, 1 for near enough, 0 for something else.
static func answers(order: Dictionary, id: String, taste: Dictionary) -> int:
	if id in order.drinks:
		return 2
	if float(taste.get("ounces", 0.0)) < 1.0:
		return 0
	for want: Array in order.near:
		if String(want[0]).is_empty():
			return 2
		var there := float(taste.get(want[0], 0.0))
		if there < float(want[1]) or there > float(want[2]):
			return 0
	return 1


## Gives the player a drink: on the tray they carry if there is room, or on a new one.
static func serve(player: Player, drink: Dictionary) -> void:
	var tray := Hands.of(player).item as LullBarTray
	if tray == null or tray.drinks.size() >= LullBarTray.MOST:
		tray = LullBarTray.new()
		Hands.of(player).take(tray)
	tray.put(drink)
	Hands.of(player).describe()


## The drinks the player is carrying, on a tray or without one.
static func carried(from: Node) -> Array[Dictionary]:
	var item := Hands.carried(from)
	if item is LullBarTray:
		return (item as LullBarTray).drinks
	var one: Array[Dictionary] = []
	if item != null and String(item.id).begins_with("drink:") and item.data.get("glass") is BarGlass:
		one.append({"glass": item.data.glass, "id": String(item.id).trim_prefix("drink:"), "name": item.title, "taste": item.data.get("taste", ""),
				"tastes": {"ounces": (item.data.glass as BarGlass).total()}, "sips": 0})
	return one


## What the bar keeps of its own in the club's memory: cents, served, made.
static func memory(from: Node) -> Dictionary:
	var club := Lull.of(from)
	return club.memory.get_or_add("bar", {}) as Dictionary if club != null else {}
