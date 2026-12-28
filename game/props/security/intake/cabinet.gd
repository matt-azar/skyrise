class_name SecurityCabinet
extends Prop
## Anything with a hinged door and things inside: a locker, a cupboard, a
## refrigerator, a key cabinet. The still parts are the prop's boxes.

@export var door := Vector3(0.39, 1.7, 0.02)
@export var at := Vector3(0, 1.0, 0.24)
@export var material := "#5f7d70 r0.45 m0.2"
@export var right := false
@export var title := "locker"
## Painted or pasted on the door.
@export var label := ""
@export var vents := false
## A pane in the door to look through.
@export var pane := false
## Named "file/shelf", from data/security. Its "note" is what looking in tells.
@export var shelf := ""
@export var note_at := Vector3(0, 1.0, -0.1)
@export var noise := "security_lockers"

var is_open := false
var things: SecurityShelf

var _hinge: Node3D
var _handle: Interactable
var _look: Interactable
var _about: Dictionary = {}
var _changing := 0
var _odd: SecurityShelf


func _ready() -> void:
	remember()
	var side := 1.0 if right else -1.0
	_hinge = pivot(at + Vector3(side * door.x / 2.0, 0, 0))
	var middle := Vector3(-side * door.x / 2.0, 0, 0)
	var made := Office80Weld.new()
	if pane:
		for up: float in [-1.0, 1.0]:
			made.box(Vector3(door.x, 0.05, door.z), middle + Vector3(0, up * (door.y / 2.0 - 0.025), 0), material)
			made.box(Vector3(0.05, door.y - 0.1, door.z), middle + Vector3(up * (door.x / 2.0 - 0.025), 0, 0), material)
	else:
		made.box(door, middle, material, Vector3.ZERO, minf(door.z * 0.3, 0.008))
	var front := door.z / 2.0
	if not pane and not vents and label.is_empty() and door.x > 0.4: # A raised field.
		var inner := Vector2(door.x - 0.12, door.y - 0.12)
		for up: float in [-1.0, 1.0]:
			made.box(Vector3(inner.x, 0.028, 0.012), middle + Vector3(0, up * (inner.y / 2.0 - 0.014), front + 0.004), material, Vector3.ZERO, 0.004)
			made.box(Vector3(0.028, inner.y - 0.056, 0.012), middle + Vector3(up * (inner.x / 2.0 - 0.014), 0, front + 0.004), material, Vector3.ZERO, 0.004)
		made.box(Vector3(inner.x - 0.12, inner.y - 0.12, 0.008), middle + Vector3(0, 0, front + 0.002), material, Vector3.ZERO, 0.003)
	for up: float in [-1.0, 1.0]: # Hinges.
		made.box(Vector3(0.012, minf(door.y * 0.14, 0.07), 0.012), Vector3(0, up * door.y * 0.34, front), "chrome", Vector3.ZERO, 0.005)
	if vents:
		for i: int in 5:
			for up: float in [-1.0, 1.0]:
				made.box(Vector3(door.x * 0.5, 0.008, 0.003), middle + Vector3(0, up * (door.y / 2.0 - 0.1 - i * 0.026), front), "#1a211e r0.9")
	made.box(Vector3(0.02, minf(door.y * 0.3, 0.12), 0.022), middle + Vector3(-side * (door.x / 2.0 - 0.04), 0, front + 0.012), "chrome", Vector3.ZERO, 0.005)
	if not label.is_empty():
		var high := door.y / 2.0 - (0.3 if vents else 0.12)
		made.box(Vector3(minf(door.x * 0.62, 0.3), 0.05, 0.003), middle + Vector3(0, high, front), "#ded6bd r0.6")
		words(label, minf(0.03, door.x * 0.9 / label.length()), middle + Vector3(0, high, front + 0.003), Color("23282a"), "typed", _hinge).visibility_range_end = 9.0
	part(made.done(), Vector3.ZERO, _hinge)
	if pane:
		box(Vector3(door.x - 0.1, door.y - 0.1, 0.004), middle, "#c8dcd8 r0.05 a0.14", _hinge).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_handle = handle("", door + Vector3(0, 0, 0.04), middle, func(_player: Player) -> void: swing(not is_open), _hinge)
	_handle.name = "Door"
	if not shelf.is_empty():
		_about = SecurityThings.file(shelf.get_slice("/", 0)).shelves[shelf.get_slice("/", 1)]
		things = SecurityShelf.add(self, _about.get("things", []), false)
		if _about.has("note"):
			_look = handle("Look inside", Vector3(door.x * 0.8, door.y * 0.8, 0.02), note_at, func(_player: Player) -> void: Captions.say(self, _about.note))
			_look.name = "Look"
	swing(false, true)


func capture() -> Variant:
	return {"open": is_open, "here": things.here if things != null else [], "changing": _changing}


func restore(state: Variant) -> void:
	if _about.has("changing"):
		_changing = (int(state.get("changing", 0)) + 1) % (_about.changing as Array).size()
		if _odd != null:
			_odd.queue_free()
			_odd = null
	if things != null:
		things.put_state(state.get("here", []))
	swing(bool(state.get("open", false)), true)


func swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = ("Close the " if now else "Open the ") + title
	if now and _about.has("changing"):
		_fill()
	for each: SecurityShelf in [things, _odd]:
		if each != null:
			each.set_open(now)
	if _look != null:
		_look.collision_layer = Interactable.LAYER if now else 0
	var turn := deg_to_rad(108.0 if now else 0.0) * (1.0 if right else -1.0)
	if instant:
		_hinge.rotation.y = turn
		return
	sound(noise + ("_open" if now else "_close"), at, -8.0, randf_range(0.95, 1.05))
	create_tween().tween_property(_hinge, "rotation:y", turn, 0.45).set_trans(Tween.TRANS_SINE)


## One locker is in use, and has something else in it on each visit to the floor.
func _fill() -> void:
	if _odd == null:
		_odd = SecurityShelf.add(self, [_about.changing[_changing]], false)
