class_name RestPastryShelf
extends Prop
## Two glass shelves for finished sugar. Whatever is set here stays, night after night.
## The swan was here first.

const SPOTS := 8

## What stands at each spot. An empty one is {}.
var pieces: Array = []

var _drawn: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in SPOTS:
		pieces.append({})
		_drawn.append(null)
		var at := _spot(i)
		_handles.append(handle("", Vector3(0.36, 0.26, 0.22), at + Vector3(0, 0.13, 0), _use.bind(i)))
	pieces[2] = {"kind": "swan", "parts": [1.0, 0.7, 0.75, 0.9, 0.95, 1.1, 1.1], "shine": 1.0}
	await FloorManager.breathe(self)
	pieces[1] = {"kind": "rose", "parts": [0.9, 1.0, 0.8, 1.0, 1.1, 0.9, 1.2, 1.0, 1.0], "shine": 1.0} # SAMPLE
	pieces[5] = {"kind": "bubble", "parts": [1.0], "shine": 1.0} # SAMPLE
	_show()


func _spot(i: int) -> Vector3:
	return Vector3(-0.63 + 0.42 * (i % 4), 1.633 if i < 4 else 1.313, -0.15)


func capture() -> Variant:
	return pieces


func restore(state: Variant) -> void:
	var was := state as Array
	for i: int in SPOTS:
		pieces[i] = (was[i] as Dictionary).duplicate(true) if i < was.size() and was[i] is Dictionary else {}
	_show()


func _use(player: Player, i: int) -> void:
	var hands := Hands.of(player)
	var there: Dictionary = pieces[i]
	var carried := hands.item
	if there.is_empty():
		if carried == null or carried.id != &"sugar_piece":
			Captions.say(self, "Room for something made of sugar.")
			return
		pieces[i] = carried.data.duplicate(true)
		hands.discard()
		sound("hotel_clink", _spot(i), -14.0)
	else:
		if carried != null and carried.id == &"sugar_piece": # One for the other.
			pieces[i] = carried.data.duplicate(true)
			hands.discard()
		else:
			pieces[i] = {}
		hands.take(RestPastryShowpiece.held(there))
		sound("hotel_clink", _spot(i), -18.0, 1.2)
	_show()


func _show() -> void:
	for i: int in SPOTS:
		if _drawn[i] != null:
			_drawn[i].queue_free()
			_drawn[i] = null
		var there: Dictionary = pieces[i]
		_handles[i].prompt = "Glass shelf" if there.is_empty() else "Take the " + String(RestPastryShowpiece.NAMES[there.kind]).to_lower()
		if not there.is_empty():
			_drawn[i] = RestPastryShowpiece.draw(self, there)
			_drawn[i].position = _spot(i)
			_drawn[i].scale = Vector3.ONE * 1.4
			_drawn[i].rotation.y = -0.4 + 0.2 * (i % 4)
