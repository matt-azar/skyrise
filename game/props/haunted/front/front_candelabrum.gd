class_name HauntedFrontCandelabrum
extends HauntedProp
## Seven candles, one for each spirit. Each lights by itself when its spirit is
## at rest. Once all seven burn, the player can hold the wake: it is told as
## &"wake" and remembered as memory["wake"].

## Where each candle stands, from the middle out. The arms are in front_hall.py.
const SPOTS: Array[Vector3] = [Vector3(-0.78, 1.5, 0), Vector3(-0.53, 1.68, 0), Vector3(-0.27, 1.82, 0), Vector3(0, 1.95, 0), Vector3(0.27, 1.82, 0), Vector3(0.53, 1.68, 0), Vector3(0.78, 1.5, 0)]
const LONG := 0.2

var _flames: Dictionary[String, HauntedFlame] = {}
var _light: OmniLight3D
var _use: Interactable


func _ready() -> void:
	var ids: Array = HauntedHouse.data().spirits.keys()
	for i: int in ids.size():
		var at := SPOTS[i]
		lathe([Vector2(0, 0), Vector2(0.016, 0), Vector2(0.015, LONG - 0.006), Vector2(0.01, LONG), Vector2(0, LONG - 0.004)], at, "haunted_wax")
		cylinder(0.0014, 0.014, at + Vector3(0, LONG + 0.005, 0), "#1c1612 r0.9")
		var flame := HauntedFlame.add_to(self, at + Vector3(0, LONG + 0.006, 0), 1.5)
		flame.lit = false
		_flames[ids[i]] = flame
		var plate := pivot(at + Vector3(0, -0.075, 0.05))
		rounded(Vector3(0.19, 0.036, 0.004), 0.002, Vector3.ZERO, "haunted_brass", plate)
		words(_short(ids[i]), 0.026, Vector3(0, 0, 0.0035), Color("17100a"), "serif_bold", plate).shaded = true
	_light = lamp(Vector3(0, 2.25, 0.35), HauntedFlame.WARM, 0.0, 6.5)
	_light.hide()
	_use = handle("Look at the candles", Vector3(1.7, 1.5, 0.5), Vector3(0, 1.45, 0), _on_used)
	var house := HauntedHouse.of(self)
	if house == null:
		return
	house.restored.connect(show_rested)
	house.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"rested":
			_kindle(about.spirit))


## How many candles burn.
func burning() -> int:
	return _flames.values().filter(func(flame: HauntedFlame) -> bool: return flame.lit).size()


func show_rested() -> void:
	var house := HauntedHouse.of(self)
	for id: String in _flames:
		_flames[id].lit = house.is_rested(id)
	_after()


## Holds the wake. The rest of the house does the rest.
func hold_wake() -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.is_at_peace() or house.rested_count() < _flames.size():
		return
	house.memory["wake"] = true
	fact("haunted_wake")
	Voice.add_to(self, Vector3(0, 1.6, 1.0)).speak("haunted_front/gather")
	house.tell(&"wake", {"at": global_position})
	_after()


func _kindle(id: String) -> void:
	if not _flames.has(id):
		return
	sound("hotel_match", SPOTS[_flames.keys().find(id)], -6.0)
	_flames[id].lit = true
	_after()


func _after() -> void:
	var lit := burning()
	_light.visible = lit > 0
	_light.light_energy = 0.3 + 0.14 * lit
	var house := HauntedHouse.of(self)
	_use.prompt = "Hold the wake" if lit == _flames.size() and not house.is_at_peace() else "Look at the candles"


func _on_used(_by: Player) -> void:
	var house := HauntedHouse.of(self)
	if house == null:
		return
	if house.is_at_peace():
		Captions.say(self, "All seven burn, and none of them gets any shorter.")
	elif house.rested_count() == _flames.size():
		hold_wake()
	else:
		var left := PackedStringArray()
		for id: String in _flames:
			if not house.is_rested(id):
				left.append(_short(id))
		if left.size() == _flames.size():
			Captions.say(self, "Seven candles, all cold. Each has a name on it. No match will light them.")
		else:
			Captions.say(self, "%d lit. Still waiting: %s." % [burning(), ", ".join(left)])


static func _short(id: String) -> String:
	return {"tansy": "Mrs. Tansy", "finch": "Mr. Finch", "ambrose": "Dr. Ambrose"}.get(id, id.capitalize())
