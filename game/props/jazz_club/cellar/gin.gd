class_name LullCellarGin
## What gin tastes of. The words come from what went into the pot and how it was run.
##
## A batch is {"botanicals": one id for each scoop, "heads" and "tails": how much of each
## went into the demijohn (0 to 1), "hearts": how much of the good part was caught,
## "scorch": 0 to 1, "proof"}.

## id: [title, color, when it leads, when it follows]. The first five are in drawers.
const BOTANICALS: Dictionary[String, Array] = {
	"juniper": ["Juniper", "#28304a r0.6", "juniper, sharp and piney", "juniper"],
	"coriander": ["Coriander", "#b08a4c r0.8", "coriander seed, warm and nutty", "coriander"],
	"angelica": ["Angelica root", "#8d7a58 r0.9", "angelica root, dry and earthy", "dry angelica"],
	"cardamom": ["Cardamom", "#8fa36a r0.8", "cardamom, sweet and sharp", "cardamom"],
	"cassia": ["Cassia bark", "#7a3d22 r0.85", "cassia bark, hot like cinnamon", "warm cassia"],
	"orange": ["Orange peel", "#d9772c r0.7", "orange peel, sweet and bitter", "orange peel"],
	"lemon": ["Lemon peel", "#e6c945 r0.7", "lemon peel, bright and sour", "lemon"],
	"cucumber": ["Cucumber", "#6f9a4e r0.5", "cucumber, cool and green", "cucumber"],
	"lavender": ["Lavender", "#7d6aa8 r0.8", "lavender, soft and flowery", "lavender"],
	"unlabeled": ["The unlabeled jar", "#c9ccd2 r0.3", "something like rain", "something like rain"],
}
const FULL_PAN := 10
const GIN_PROOF := 90


static func title(id: String) -> String:
	return String(BOTANICALS[id][0])


## The kinds in a list of scoops, most first.
static func kinds(scoops: Array) -> Array[String]:
	var made: Array[String] = []
	for one: String in scoops:
		if not made.has(one):
			made.append(one)
	var order := made.duplicate()
	made.sort_custom(func(a: String, b: String) -> bool:
		var first := scoops.count(a)
		var second := scoops.count(b)
		return first > second if first != second else order.find(a) < order.find(b))
	return made


## "juniper, lemon and coriander"
static func listed(what: Array) -> String:
	if what.size() < 2:
		return "" if what.is_empty() else String(what[0])
	return ", ".join(PackedStringArray(what.slice(0, -1))) + " and " + String(what[-1])


static func describe(batch: Dictionary) -> String:
	var lines := PackedStringArray([_flavor(batch.get("botanicals", []) as Array)])
	var run := _run(batch)
	if not run.is_empty():
		lines.append(run)
	var strength := _strength(float(batch.get("proof", GIN_PROOF)))
	if not strength.is_empty():
		lines.append(strength)
	return " ".join(lines)


static func _flavor(scoops: Array) -> String:
	if scoops.is_empty():
		return "It has almost no taste."
	var order := kinds(scoops)
	if order.size() == BOTANICALS.size():
		return "It has a little of everything in it, and no flavor comes first."
	var said := "It tastes mostly of %s." % BOTANICALS[order[0]][2]
	var others: Array[String] = []
	for id: String in order.slice(1, 4):
		others.append(String(BOTANICALS[id][3]))
	if not others.is_empty():
		said += " There is also %s." % listed(others)
	if order.size() > 4:
		said += " The other flavors are hard to pick out."
	if not order.has("juniper"):
		said += " It has no juniper, so it is not gin."
	elif scoops.count(order[0]) >= 5:
		said += " The flavor is very strong."
	elif scoops.size() < 3:
		said += " The flavor is faint."
	return said


static func _run(batch: Dictionary) -> String:
	var heads := float(batch.get("heads", 0.0))
	var tails := float(batch.get("tails", 0.0))
	if heads > 0.4 and tails > 0.4:
		return "It starts with nail polish and ends with wet cardboard."
	if heads > 0.4:
		return "The first taste is nail polish."
	if tails > 0.4:
		return "It ends with a taste of wet cardboard."
	if float(batch.get("scorch", 0.0)) > 0.35:
		return "It tastes scorched, because it ran too fast."
	if float(batch.get("hearts", 1.0)) < 0.45:
		return "The taste is clean, but there is not much of it."
	return "The taste is clean from start to finish."


static func _strength(proof: float) -> String:
	if proof > 118.0:
		return "It is much too strong to drink without water."
	if proof > 100.0:
		return "It is strong."
	if proof < 60.0:
		return "It is mostly water."
	if proof < 80.0:
		return "It is a little weak."
	return ""
