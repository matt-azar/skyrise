class_name DinerCounterRecipes
## What a glass from the fountain turned out to be. A "log" says what went in:
## {"glass", "syrup": {id: pumps}, "soda", "milk", "ice", "scoops": [], "sauce", "cream", "cherry",
##  "nuts", "banana", "straw", "mixed": seconds, "foam", "spilled"}. Soda and milk are shares of the glass.

const SYRUPS: Dictionary[String, Dictionary] = {
	"cola": {"title": "Cola", "color": "#3a1206"}, "cherry": {"title": "Cherry", "color": "#a01024"}, "root_beer": {"title": "Root beer", "color": "#40180a"},
	"chocolate": {"title": "Chocolate", "color": "#3a1a0c"}, "strawberry": {"title": "Strawberry", "color": "#d23a4c"}, "vanilla": {"title": "Vanilla", "color": "#c98f3c"},
}
const PUMP := 0.05 # The share of a glass one pump fills.
const SCOOP := 0.13 # And one dipper of ice cream, once it is mixed in.
const CARDS: Array[Array] = [
	["Comet Cola", "Bell glass, ice", "2 pumps cola", "Soda, not too fast"],
	["Cherry Comet", "As a cola, and", "1 pump cherry", "Cherry on top"],
	["Root beer float", "Tall glass", "2 pumps root beer", "Soda, vanilla dipper", "Straw"],
	["Any shake", "Mixing can: milk,", "2 pumps, 2 dippers", "Spin 5 seconds", "Pour it tall. Cream, cherry"],
	["Banana split", "Boat, banana", "One of each dipper", "2 syrups, cream", "Cherries, nuts"],
	["Hot fudge sundae", "Sundae dish", "2 or 3 vanilla", "Fudge, cream", "Nuts, cherry"],
]


static func empty_log(glass: String) -> Dictionary:
	return {"glass": glass, "syrup": {}, "soda": 0.0, "milk": 0.0, "ice": 0, "scoops": [], "sauce": "", "cream": false, "cherry": 0, "nuts": false, "banana": false, "straw": false, "mixed": 0.0, "foam": 0.0, "spilled": false}


static func is_empty(log_: Dictionary) -> bool:
	return _pumps(log_) == 0 and log_.soda + log_.milk < 0.02 and (log_.scoops as Array).is_empty() and not log_.cream and not log_.banana and not log_.nuts and int(log_.cherry) + int(log_.ice) == 0 and String(log_.sauce).is_empty()


static func _pumps(log_: Dictionary) -> int:
	var sum := 0
	for id: String in log_.syrup:
		sum += int(log_.syrup[id])
	return sum


## The share of the glass that is full, without the foam.
static func filled(log_: Dictionary) -> float:
	return log_.soda + log_.milk + _pumps(log_) * PUMP + (log_.scoops as Array).size() * (SCOOP if log_.mixed > 0.0 or log_.glass == "can" else 0.05)


## How a log looks, in DinerCounterGlass's words.
static func look(log_: Dictionary) -> Dictionary:
	var made := {"glass": log_.glass, "ice": log_.ice, "scoops": (log_.scoops as Array).duplicate(), "sauce": log_.sauce, "cream": log_.cream, "cherry": log_.cherry, "nuts": log_.nuts, "straw": log_.straw, "banana": log_.banana, "foam": log_.foam}
	var pumps := _pumps(log_)
	var wet: float = log_.soda + log_.milk
	var syrup := Color.BLACK
	for id: String in log_.syrup:
		syrup += Color(String(SYRUPS[id].color)) * (float(log_.syrup[id]) / pumps)
	syrup.a = 1.0
	if log_.mixed > 0.0: # All one color, thick, and with bubbles whipped into it.
		var color := Color("f7efdc")
		var weight := 1.0
		for flavor: String in log_.scoops:
			color += Color(DinerCounterGlass.FLAVORS[flavor])
			weight += 1.0
		color = color * (1.0 / weight)
		if pumps > 0:
			color = color.lerp(_bright(syrup), minf(pumps * 0.17, 0.6))
		color.a = 1.0
		made.scoops = []
		made.layers = [["#" + color.to_html(false), minf(filled(log_), 1.0), 1.0]]
		return made
	var layers: Array = []
	var thick: float = log_.milk / wet if wet > 0.0 else 0.0
	if pumps > 0:
		var sunk := pumps * PUMP * (1.0 if wet < 0.02 else 0.45)
		layers.append(["#" + syrup.to_html(false), sunk, 0.15])
	if wet > 0.02:
		var base := Color("b9ccca").lerp(Color("f7efdc"), sqrt(thick))
		var strong := clampf(pumps * PUMP / wet * 6.0, 0.0, 0.93)
		var tint := base.lerp(_bright(syrup) if thick > 0.2 else syrup, strong * (0.62 if thick > 0.2 else 1.0))
		layers.append(["#" + tint.to_html(false), wet + pumps * PUMP * (0.55 if pumps > 0 else 0.0), sqrt(thick)])
	var scoops := (log_.scoops as Array).size()
	if scoops > 0 and log_.glass in ["tulip", "boat"]: # A little always melts.
		layers.append(["#f0dfb9", scoops * 0.06, 1.0])
	elif scoops > 0 and wet > 0.1:
		layers.append(["#a87b52" if pumps > 0 else "#efe2c4", 0.05, 0.7])
	made.layers = layers
	made.fizz = 1.0 if log_.soda > 0.05 else 0.0
	return made


static func _bright(syrup: Color) -> Color:
	return syrup.lightened(0.12)


static func _only(log_: Dictionary, ids: Array) -> bool:
	if (log_.syrup as Dictionary).size() != ids.size():
		return false
	return ids.all(func(id: String) -> bool: return log_.syrup.has(id))


static func _full(log_: Dictionary) -> float:
	return 1.0 - clampf(absf(filled(log_) - 0.78) - 0.14, 0.0, 0.4) / 0.4


## What it is, how good it is and what to say about it: {"item", "title", "quality", "remark"}.
static func judge(log_: Dictionary) -> Dictionary:
	var scoops: Array = log_.scoops
	var syrup: Dictionary = log_.syrup
	var clean := 0.0 if log_.spilled else 1.0
	var is_soda: bool = log_.soda > 0.25 and log_.milk < 0.03 and log_.mixed <= 0.0 and not log_.banana
	var tall: bool = log_.glass == "tall"
	var garnish := (0.5 if log_.cream else 0.0) + (0.3 if int(log_.cherry) > 0 else 0.0) + (0.2 if log_.straw else 0.0)
	if is_soda and scoops.is_empty() and _only(log_, ["cola"]) and log_.glass in ["bell", "tall"]:
		return _found("cola", 0.3 * _strength(int(syrup.cola)) + 0.25 * _full(log_) + 0.2 * minf(int(log_.ice) / 2.0, 1.0) + 0.15 * clean + (0.1 if log_.glass == "bell" else 0.0))
	if is_soda and scoops.is_empty() and _only(log_, ["cola", "cherry"]) and log_.glass in ["bell", "tall"]:
		return _found("cherry_cola", 0.3 * _strength(int(syrup.cola)) + 0.25 * _full(log_) + 0.15 * minf(int(log_.ice) / 2.0, 1.0) + 0.15 * clean + (0.15 if int(log_.cherry) > 0 else 0.0))
	if is_soda and _only(log_, ["root_beer"]) and not scoops.is_empty() and scoops.count("vanilla") == scoops.size():
		return _found("root_beer_float", 0.3 * _strength(int(syrup.root_beer)) + 0.25 * _full(log_) + 0.15 * clean + (0.15 if tall else 0.0) + (0.1 if log_.straw else 0.0) + 0.05)
	if log_.mixed > 0.0 and log_.milk > 0.05 and not scoops.is_empty() and log_.soda < 0.05:
		var spin := 1.0 - clampf(maxf(4.0 - log_.mixed, log_.mixed - 9.0) / 5.0, 0.0, 1.0)
		var body := 0.3 * spin + 0.2 * (1.0 - clampf(absf(log_.milk - 0.33) - 0.15, 0.0, 0.3) / 0.3) + 0.2 * minf(scoops.size() / 2.0, 1.0) + 0.2 * garnish + (0.1 if tall else 0.0)
		for flavor: String in ["chocolate", "strawberry", "vanilla"]:
			var is_plain: bool = syrup.is_empty() and scoops.count(flavor) == scoops.size()
			if is_plain or _only(log_, [flavor]) and scoops.all(func(id: String) -> bool: return id in ["vanilla", flavor]):
				return _found(flavor + "_shake", body)
	if log_.glass == "boat" and log_.banana and scoops.size() >= 3 and log_.mixed <= 0.0:
		var kinds := 0
		for flavor: String in DinerCounterGlass.FLAVORS:
			kinds += int(flavor in scoops)
		return _found("banana_split", 0.35 + 0.08 * kinds + (0.16 if not String(log_.sauce).is_empty() else 0.0) + 0.15 * float(log_.cream) + 0.05 * minf(int(log_.cherry), 1.0) + 0.05 * float(log_.nuts))
	if log_.glass == "tulip" and not scoops.is_empty() and log_.sauce == "chocolate" and log_.mixed <= 0.0 and not log_.banana:
		return _found("sundae", 0.45 + 0.1 * minf(scoops.size(), 2.0) + 0.17 * float(log_.cream) + 0.09 * minf(int(log_.cherry), 1.0) + 0.09 * float(log_.nuts))
	return _odd(log_)


static func _strength(pumps: int) -> float:
	return [0.0, 0.55, 1.0, 0.75, 0.4][mini(pumps, 4)]


static func _found(item: String, quality: float) -> Dictionary:
	quality = clampf(quality, 0.1, 1.0)
	var title := String(Diner.item(item).title)
	var remark := "Dot could not do better." if quality > 0.93 else "That will bring them back." if quality > 0.75 else "It will do. Barely." if quality > 0.5 else "Nobody sends it back. Nobody finishes it."
	return {"item": item, "title": title, "quality": quality, "remark": "%s. %s" % [title, remark]}


## Whatever else can go in a glass has a name too.
static func _odd(log_: Dictionary) -> Dictionary:
	var syrup: Dictionary = log_.syrup
	var pumps := _pumps(log_)
	var scoops: Array = log_.scoops
	var wet: float = log_.soda + log_.milk
	var name := "House mix"
	var remark := "It has no name. Now it does."
	var quality := 0.5
	if syrup.size() >= 4:
		name = "Graveyard"
		remark = "Every pump on the rail. Kids order it on a dare."
	elif pumps >= 6:
		name = "Toothache"
		remark = "Dentists drive in from two counties for this."
	elif wet < 0.03 and pumps > 0 and scoops.is_empty():
		name = "Straight syrup"
		remark = "Ruthie's order. Don't tell Mel."
	elif log_.soda > 0.2 and log_.milk < 0.03 and pumps == 0 and scoops.is_empty():
		name = "Two cents plain"
		remark = "Just soda. An old friend."
		quality = 0.8
	elif log_.milk > 0.2 and log_.soda < 0.03 and pumps == 0 and scoops.is_empty():
		name = "Glass of milk"
		remark = "Moo juice. The cow would be proud."
		quality = 0.8
	elif _only(log_, ["chocolate"]) and log_.milk > 0.05 and log_.soda > 0.1 and scoops.is_empty():
		name = "Egg cream"
		remark = "No egg. No cream. Nobody knows why."
		quality = 0.95
	elif syrup.has("cola") and log_.milk > 0.05 and scoops.is_empty():
		name = "Muddy Comet"
		remark = "Cola and milk. Someone's grandfather swore by it."
	elif log_.milk > 0.1 and pumps > 0 and scoops.is_empty() and log_.soda < 0.05:
		name = String(SYRUPS[syrup.keys()[0]].title) + " milk"
		remark = "Good for the bones. Bad for lunch."
		quality = 0.8
	elif syrup.has("cola") and not scoops.is_empty() and log_.soda > 0.2:
		name = "Black cow from out of town"
		remark = "Cola instead of root beer. The cow doesn't mind."
		quality = 0.8
	elif log_.mixed > 0.0 and scoops.is_empty():
		name = "Fuss over nothing"
		remark = "Spun very hard, and still a drink."
	elif log_.mixed > 0.0:
		name = "Neapolitan shake"
		remark = "It couldn't make up its mind. It's better for it."
		quality = 0.75
	elif log_.banana and scoops.is_empty():
		name = "Lonely banana"
		remark = "A houseboat with nobody home."
	elif not scoops.is_empty() and wet < 0.05:
		name = "Dish of ice cream"
		remark = "Simple. Hard to argue with."
		quality = 0.75
	elif log_.cream and pumps == 0 and wet < 0.05 and scoops.is_empty():
		name = "Glass of cloud"
		remark = "Nothing but whipped cream. Nobody has to know."
	elif int(log_.ice) > 0 and pumps == 0 and wet < 0.05:
		name = "On the rocks"
		remark = "Only the rocks."
	elif log_.soda > 0.2 and pumps > 0:
		name = " and ".join(PackedStringArray(syrup.keys().map(func(id: String) -> String: return String(SYRUPS[id].title).to_lower()))).capitalize().replace("And", "and") + " soda"
		remark = "Not on the menu. It could be."
		quality = 0.75
	return {"item": "house_mix", "title": name, "quality": quality, "remark": "%s. %s" % [name, remark]}
