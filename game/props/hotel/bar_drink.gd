class_name HotelDrink
extends RefCounted
## What is in a glass, or on its way into one, at The Long Hour. The bottles,
## glasses and house drinks are in data/hotel_bar.json. Amounts are in ounces.

const PATH := "res://data/hotel_bar.json"
const DASH := 0.05

static var _data: Dictionary = {}
static var _liquids: Dictionary[String, Dictionary] = {}

var parts: Dictionary[String, float] = {}
## "shaken", "stirred" or neither.
var method := ""
var chilled := false
var glass := ""
var ice := 0
var garnish: Array[String] = []


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
		for bottle: Dictionary in _data.bottles:
			_liquids[bottle.id] = bottle
		_liquids["soda"] = _data.soda
	return _data


static func liquid(id: String) -> Dictionary:
	data()
	return _liquids[id]


## An amount the way a bar writes it: "1 3/4".
static func measure(id: String, ounces: float) -> String:
	if liquid(id).kind == "dash":
		var dashes := maxi(1, roundi(ounces / DASH))
		return "%d dash%s" % [dashes, "" if dashes == 1 else "es"]
	var quarters := roundi(ounces * 4.0)
	if quarters == 0:
		return "a drop"
	var whole := quarters / 4
	var rest: String = ["", "1/4", "1/2", "3/4"][quarters % 4]
	return ("%d %s" % [whole, rest] if whole > 0 else rest).strip_edges()


func add(id: String, ounces: float) -> void:
	parts[id] = parts.get(id, 0.0) + ounces


func volume() -> float:
	var total := 0.0
	for id: String in parts:
		total += parts[id]
	return total


## Moves everything from here into another drink, as straining does.
func pour_into(other: HotelDrink) -> void:
	for id: String in parts:
		other.add(id, parts[id])
	if not method.is_empty():
		other.method = method
	other.chilled = other.chilled or chilled
	clear()


func clear() -> void:
	parts.clear()
	method = ""
	chilled = false
	ice = 0
	garnish.clear()


func color() -> Color:
	var mixed := Color(0, 0, 0)
	var weight := 0.0
	var cloud := 0.0
	for id: String in parts:
		var facts := liquid(id)
		var part: float = parts[id] * float(facts.tint)
		mixed += Color(String(facts.color)) * part
		weight += part
		if facts.get("cloudy", false):
			cloud += parts[id]
	if weight <= 0.0:
		return Color(0.93, 0.95, 0.95)
	mixed = mixed / weight
	mixed.a = 1.0
	# Water and clear spirits thin a color, and shaken juice turns it milky.
	mixed = mixed.lerp(Color(0.95, 0.93, 0.86), clampf(0.5 - weight / maxf(volume(), 0.1), 0.0, 0.4))
	if method == "shaken":
		mixed = mixed.lerp(Color(0.98, 0.94, 0.84), clampf(cloud / volume(), 0.0, 0.5) * 0.7)
	return mixed


func has_fizz() -> bool:
	for id: String in parts:
		if liquid(id).get("fizz", false) and parts[id] > 0.4:
			return true
	return false


## The house drink this is meant to be, or an empty dictionary.
func recipe() -> Dictionary:
	for candidate: Dictionary in data().recipes:
		var wanted: Dictionary = candidate.parts
		var fits := true
		for id: String in wanted:
			var slack := 0.07 if liquid(id).kind == "dash" else maxf(0.3, float(wanted[id]) * 0.25)
			fits = fits and absf(parts.get(id, 0.0) - float(wanted[id])) <= slack
		for id: String in parts:
			fits = fits and (wanted.has(id) or parts[id] < 0.12)
		if fits:
			return candidate
	return {}


## What to call it, and what there is to say about it.
func verdict() -> Dictionary:
	var found := recipe()
	if not found.is_empty():
		return {"name": found.name, "line": _remark(found), "house": true}
	return {"name": _plain_name(), "line": _dry_line(), "house": false}


func _remark(found: Dictionary) -> String:
	var name: String = found.name
	if found.glass != glass:
		return "%s, in the wrong glass. It doesn't mind." % name
	if found.method != method and not String(found.method).is_empty():
		if method.is_empty():
			return "%s, but it should have been %s. It tastes of parts." % [name, found.method]
		return "%s, %s when it should have been %s. Somebody would have noticed." % [name, method, found.method]
	if not String(found.method).is_empty() and not chilled:
		return "%s, at the temperature of the room." % name
	if bool(found.ice) != (ice > 0):
		return "%s, %s. Close." % [name, "and the ice is missing" if found.ice else "with ice it didn't ask for"]
	if not String(found.garnish).is_empty() and not garnish.has(String(found.garnish)):
		return "%s. All it wants is the %s." % [name, String(data().garnishes[found.garnish]).to_lower()]
	return found.line


func _plain_name() -> String:
	var most := ""
	for id: String in parts:
		if most.is_empty() or parts[id] > parts[most]:
			most = id
	if most.is_empty():
		return "Glass of ice" if ice > 0 else "Empty glass"
	var name: String = liquid(most).name
	if most == "unlabeled":
		name = "Something dark"
	return name if parts.size() == 1 else name + ", and company"


func _dry_line() -> String:
	var kinds: Dictionary[String, float] = {}
	for id: String in parts:
		var kind: String = liquid(id).kind
		kinds[kind] = kinds.get(kind, 0.0) + parts[id]
	var total := volume()
	var share := func(kind: String) -> float: return kinds.get(kind, 0.0) / maxf(total, 0.01)
	if parts.size() >= 7:
		return "This is most of the shelf."
	if kinds.has("odd"):
		return "The dark one is stronger than the rest. It always is." if parts.size() > 1 else "You remember this, but there was more of it."
	if kinds.get("dash", 0.0) > 0.5:
		return "That is not how much a dash is."
	if share.call("sour") > 0.6:
		return "Your face has closed."
	if share.call("sugar") > 0.5:
		return "A dentist somewhere sits up in bed."
	if share.call("soft") > 0.95:
		return "Water, with ambitions."
	if parts.size() == 1 and kinds.has("spirit"):
		return "Neat. No one is here to be impressed." if total < 3.0 else "That is a great deal of one thing."
	if parts.size() == 1:
		return "Simple. The menu had suggestions."
	if share.call("spirit") > 0.85:
		return "Strong. The room leans in a little."
	if share.call("bitter") > 0.4:
		return "Bitter. You feel older and better read."
	if parts.has("violane") and parts.has("verdane"):
		return "The color is a warning, and a fair one."
	if share.call("wine") > 0.6:
		return "Mostly wine. It has manners."
	if share.call("sour") > 0.0 and share.call("sugar") + share.call("sweet") > 0.0 and share.call("spirit") > 0.3:
		return "Not on the menu. It could be."
	return "You have invented something. Please don't write it down."
