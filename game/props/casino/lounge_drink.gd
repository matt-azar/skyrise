class_name CasinoLoungeDrink
extends RefCounted
## What is in the shaker or a glass at the Tail Light, and what the house thinks of it.
## Bottles and recipes are in data/casino/lounge_bar.json. Amounts are in ounces.

const PATH := "res://data/casino/lounge_bar.json"
const DASH := 0.05
const DEAD_ON := 0.13

static var _data: Dictionary = {}

var parts: Dictionary[String, float] = {}
var method := "" ## "shaken", "stirred" or neither.
var glass := ""
var ice := false
var garnish := ""


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
	return _data


static func liquid(id: String) -> Dictionary:
	for bottle: Dictionary in data().bottles:
		if bottle.id == id:
			return bottle
	return data().soda


static func recipe_called(id: String) -> Dictionary:
	for one: Dictionary in data().recipes:
		if one.id == id:
			return one
	return {}


## An amount the way a bar writes it: "1 3/4 dry gin".
static func measure(id: String, ounces: float) -> String:
	var name := String(liquid(id).name).to_lower() if id != "soda" else "soda"
	if liquid(id).get("dash", false):
		var dashes := maxi(1, roundi(ounces / DASH))
		return "%d dash%s %s" % [dashes, "" if dashes == 1 else "es", name]
	var quarters := roundi(ounces * 4.0)
	if quarters == 0:
		return "a drop of " + name
	var whole := quarters / 4
	var rest: String = ["", "¼", "½", "¾"][quarters % 4]
	return "%s%s %s" % [str(whole) if whole > 0 else "", rest, name]


static func written(what: Dictionary) -> String:
	var lines := PackedStringArray()
	for id: String in what:
		lines.append(measure(id, float(what[id])))
	return ", ".join(lines)


func volume() -> float:
	var total := 0.0
	for id: String in parts:
		total += parts[id]
	return total


func pour_into(other: CasinoLoungeDrink) -> void:
	for id: String in parts:
		other.parts[id] = other.parts.get(id, 0.0) + parts[id]
	other.method = method
	clear()


func clear() -> void:
	parts.clear()
	method = ""
	ice = false
	garnish = ""


func color() -> Color:
	var mixed := Color(0, 0, 0)
	var weight := 0.0
	var cloud := 0.0
	for id: String in parts:
		var facts := liquid(id)
		var share: float = parts[id] * float(facts.tint)
		mixed += Color(String(facts.color)) * share
		weight += share
		if facts.get("cloudy", false):
			cloud += parts[id]
	if weight <= 0.0:
		return Color(0.93, 0.95, 0.95)
	mixed /= weight
	mixed.a = 1.0
	mixed = mixed.lerp(Color(0.95, 0.93, 0.86), clampf(0.5 - weight / maxf(volume(), 0.1), 0.0, 0.4))
	if method == "shaken":
		mixed = mixed.lerp(Color(0.98, 0.94, 0.84), clampf(cloud / volume(), 0.0, 0.4) * 0.5)
	return mixed


## The recipe this is meant to be, or an empty dictionary.
func recipe() -> Dictionary:
	for candidate: Dictionary in data().recipes:
		if off_by(candidate) <= 1.0:
			return candidate
	return {}


## How far the pours are from a recipe: up to 1 still counts as that drink.
func off_by(wanted: Dictionary) -> float:
	var worst := 0.0
	var asked: Dictionary = wanted.parts
	for id: String in asked:
		var slack := 0.08 if liquid(id).get("dash", false) else maxf(0.32, float(asked[id]) * 0.25)
		worst = maxf(worst, absf(parts.get(id, 0.0) - float(asked[id])) / slack)
	for id: String in parts:
		if not asked.has(id):
			worst = maxf(worst, parts[id] / 0.12)
	return worst


func is_dead_on(wanted: Dictionary) -> bool:
	for id: String in wanted.parts:
		if not liquid(id).get("dash", false) and absf(parts.get(id, 0.0) - float(wanted.parts[id])) > DEAD_ON:
			return false
	return true


## Kindly: two comets for a drink the house knows, one each for true pours, a proper finish
## and a show. {"name", "line", "comets", "id"}.
func verdict(showy: bool) -> Dictionary:
	var found := recipe()
	if found.is_empty():
		return {"id": "", "name": _plain_name(), "line": _plain_line(), "comets": 1 + int(showy)}
	var comets := 2 + int(showy)
	var line: String = found.line
	if found.glass != glass:
		line = "In the wrong glass, but it knows who it is."
	elif found.method != method:
		line = "It wanted to be %s. It will get over it." % found.method
	elif bool(found.ice) != ice:
		line = "It misses its ice." if found.ice else "The ice wasn't invited, but it can stay."
	elif found.garnish != garnish:
		line = "All it wants is the %s." % ("flame" if found.garnish == "peel" else String(data().garnishes[found.garnish]).to_lower())
	else:
		comets += 1
	if is_dead_on(found):
		comets += 1
	return {"id": found.id, "name": found.name, "line": line, "comets": comets}


func is_a_perihelion() -> bool:
	return recipe().get("id", "") == "perihelion" and method == "shaken" and garnish == "peel"


func _plain_name() -> String:
	var most := ""
	for id: String in parts:
		if most.is_empty() or parts[id] > parts[most]:
			most = id
	if most.is_empty():
		return "Empty glass"
	var name: String = liquid(most).name if most != "soda" else "Soda"
	return name if parts.size() == 1 else name + " Surprise"


func _plain_line() -> String:
	if parts.size() >= 7:
		return "That is most of the rail. Somebody will be proud of you."
	if parts.size() == 1:
		return "Straight. Nobody could call it fussy."
	if parts.get("bitters", 0.0) > 0.5:
		return "A dash is smaller than that."
	if parts.has("blue") and parts.has("grenadine"):
		return "Purple. The house has never had a purple one."
	if parts.get("lemon", 0.0) + parts.get("lime", 0.0) > volume() * 0.55:
		return "That woke something up."
	return "Not in the book. The book has room."


func pack() -> Dictionary:
	return {"parts": parts.duplicate(), "method": method, "glass": glass, "ice": ice, "garnish": garnish}


static func unpack(from: Dictionary) -> CasinoLoungeDrink:
	var made := new()
	for id: String in from.get("parts", {}):
		made.parts[id] = float(from.parts[id])
	made.method = String(from.get("method", ""))
	made.glass = String(from.get("glass", "rocks"))
	made.ice = bool(from.get("ice", false))
	made.garnish = String(from.get("garnish", ""))
	return made


## How wide a label's words are, in meters. Its box is only right a frame after it is made.
static func width_of(label: Label3D) -> float:
	return label.font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.font_size).x * label.pixel_size
