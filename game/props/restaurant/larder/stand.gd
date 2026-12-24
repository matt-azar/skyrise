class_name RestLarderStand
extends Prop
## The zinc drip tray where finished carvings stand. They melt a little with every visit,
## and the oldest makes room for the newest.

const GROUP := &"rest_larder_stand"
const PLACES: Array[Vector3] = [Vector3(0, 0.855, 0.0), Vector3(-0.32, 0.8, 0.04), Vector3(0.32, 0.8, 0.04)]
const A_VISIT := 0.09

var pieces: Array = [] ## Of {"field", "melted"}, the newest first.

var _shown: Array[RestLarderIce] = []
var _handle: Interactable


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_handle = handle("Look at the ice", Vector3(0.95, 0.4, 0.4), Vector3(0, 1.0, 0.02), func(_player: Player) -> void:
		sound("restaurant_larder_drip", Vector3(0, 0.8, 0), -8.0)
		if pieces.is_empty():
			Captions.say(self, "A drip tray, and a drain. Carvings end up here, and then they end up there.")
		elif float(pieces.back().melted) > 0.6:
			Captions.say(self, "The old one has nearly gone back to being water.")
		else:
			Captions.say(self, "It is a little smaller than when you left it."))
	_show()


func receive(field: String) -> void:
	pieces.push_front({"field": field, "melted": 0.0})
	if pieces.size() > PLACES.size():
		pieces.pop_back()
	sound("restaurant_larder_ice", Vector3(0, 0.85, 0), -8.0, 0.7)
	_show()


func _show() -> void:
	for old: RestLarderIce in _shown:
		old.queue_free()
	_shown.clear()
	for i: int in pieces.size():
		var ice := RestLarderIce.new()
		ice.show_shape(RestLarderIce.unpack(String(pieces[i].field)))
		ice.set_hollow(1.0)
		ice.set_melted(float(pieces[i].melted))
		ice.position = PLACES[i]
		ice.rotation.y = -0.5 + i
		add_child(ice)
		_shown.append(ice)


func capture() -> Dictionary:
	return {"pieces": pieces.duplicate(true)}


func restore(state: Dictionary) -> void:
	pieces.clear()
	for one: Dictionary in state.get("pieces", []):
		var melted := float(one.get("melted", 0.0)) + A_VISIT
		if melted < 1.0:
			pieces.append({"field": String(one.get("field", "")), "melted": melted})
	_show()
