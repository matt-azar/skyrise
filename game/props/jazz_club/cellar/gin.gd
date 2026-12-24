class_name LullCellarGin
## What gin tastes of. The words come from what went into the pot and how it was run.
##
## A batch is {"botanicals": one id for each scoop, "heads" and "tails": how much of each
## went into the demijohn (0 to 1), "hearts": how much of the good part was caught,
## "scorch": 0 to 1, "proof"}.

## id: [title, color, when it leads, when it follows]. The first five are in drawers.
const BOTANICALS: Dictionary[String, Array] = {
	"juniper": ["Juniper", "#28304a r0.6", "Juniper, straight ahead", "juniper"],
	"coriander": ["Coriander", "#b08a4c r0.8", "Coriander first, which is bold", "coriander"],
	"angelica": ["Angelica root", "#8d7a58 r0.9", "Mostly angelica: dry, like a church in August", "dry angelica"],
	"cardamom": ["Cardamom", "#8fa36a r0.8", "Cardamom, in ahead of everybody", "cardamom"],
	"cassia": ["Cassia bark", "#7a3d22 r0.85", "Cassia. It could be December", "warm cassia"],
	"orange": ["Orange peel", "#d9772c r0.7", "Orange peel all the way down", "orange peel"],
	"lemon": ["Lemon peel", "#e6c945 r0.7", "Lemon, very awake", "lemon"],
	"cucumber": ["Cucumber", "#6f9a4e r0.5", "Cucumber: a cool shoulder", "cucumber, politely"],
	"lavender": ["Lavender", "#7d6aa8 r0.8", "Lavender. Somebody’s aunt’s best drawer", "lavender"],
	"unlabeled": ["The unlabeled jar", "#c9ccd2 r0.3", "Something nobody can name. Rain, possibly", "something nobody can name"],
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
		return "It tastes of nothing, at length."
	var order := kinds(scoops)
	if order.size() == BOTANICALS.size():
		return "Everybody was invited, and everybody came."
	var said := String(BOTANICALS[order[0]][2])
	var others: Array[String] = []
	for id: String in order.slice(1, 4):
		others.append(String(BOTANICALS[id][3]))
	if not others.is_empty():
		said += ", with " + listed(others)
	said += "."
	if order.size() > 4:
		said += " The rest are in there somewhere."
	if not order.has("juniper"):
		said += " Without juniper it isn’t gin. It doesn’t seem to mind."
	elif scoops.count(order[0]) >= 5:
		said += " There is a lot of it."
	elif order.has("cucumber") and order.has("lavender"):
		said += " It belongs on a lawn."
	elif order.has("cassia") and order.has("orange"):
		said += " It wants a fire and a dog."
	elif scoops.size() < 3:
		said += " You have to lean in."
	return said


static func _run(batch: Dictionary) -> String:
	var heads := float(batch.get("heads", 0.0))
	var tails := float(batch.get("tails", 0.0))
	if heads > 0.4 and tails > 0.4:
		return "It opens with nail polish and closes with wet cardboard."
	if heads > 0.4:
		return "The first of it is nail polish."
	if tails > 0.4:
		return "It ends in wet cardboard."
	if float(batch.get("scorch", 0.0)) > 0.35:
		return "It was hurried, and says so."
	if float(batch.get("hearts", 1.0)) < 0.45:
		return "What there is of it is very good."
	return "Clean from end to end."


static func _strength(proof: float) -> String:
	if proof > 118.0:
		return "Nobody could say more than one word after it."
	if proof > 100.0:
		return "It has a firm handshake."
	if proof < 60.0:
		return "It is mostly water, and pleasant about it."
	if proof < 80.0:
		return "It has been told to keep its voice down."
	return ""
