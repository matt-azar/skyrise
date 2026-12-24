class_name DinerSignsStall
extends Prop
## A toilet stall whose door latches from inside. One of them is taken when you first
## come in. Knock, and somebody knocks back. The origin is the middle of its floor,
## and its door faces +Z.

const WIDE := 1.4
const DEEP := 1.7
const DOOR := Vector3(0.66, 1.62, 0.028)
const LATCH := Vector3(0.24, 1.02, DEEP / 2.0 - 0.05)
const ANSWERS: Array[String] = ["Two knocks, from inside.", "Two knocks. Patient ones.", "Whoever it is hums a little."]

## Somebody is in there, until nobody looks.
@export var taken := false

var is_open := false
var locked := false
var knocks := 0

var _hinge: Node3D
var _bolt: Node3D
var _flag: MeshInstance3D
var _door_handle: Interactable
var _latch: Interactable


func _ready() -> void:
	remember()
	_hinge = pivot(Vector3(-DOOR.x / 2.0, 0.2 + DOOR.y / 2.0, DEEP / 2.0))
	rounded(DOOR, 0.008, Vector3(DOOR.x / 2.0, 0, 0), "#2f9f98 r0.35", _hinge)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.02, 0.12, 0.025), 0.008, Vector3(DOOR.x - 0.06, 0, side * 0.026), "#c3c8cb r0.28 m0.9", _hinge)
	_door_handle = handle("", DOOR + Vector3(0, 0, 0.02), Vector3(DOOR.x / 2.0, 0, 0), _use_door, _hinge)
	var body := StaticBody3D.new()
	body.position.x = DOOR.x / 2.0
	Blocks.add_shape(body, "Shape", DOOR, Vector3.ZERO)
	_hinge.add_child(body)
	_bolt = pivot(LATCH)
	rounded(Vector3(0.1, 0.022, 0.018), 0.007, Vector3(0.02, 0, 0), "#c3c8cb r0.28 m0.9", _bolt)
	ball(0.012, Vector3(-0.02, 0, -0.016), "#c3c8cb r0.28 m0.9", _bolt)
	_latch = handle("", Vector3(0.18, 0.12, 0.05), LATCH + Vector3(0, 0, -0.045), func(_player: Player) -> void: _lock(not locked))
	_flag = part(Shapes.prism(PackedVector2Array([Vector2(-0.05, -0.016), Vector2(0.05, -0.016), Vector2(0.05, 0.016), Vector2(-0.05, 0.016)]), 0.003, Blocks.material("#f4f1e8 r0.5")), Vector3(0.25, 1.14, 0.03) + Vector3(0, 0, DEEP / 2.0 - 0.014))
	if taken:
		locked = true
	_show()
	_place_door()


func _use_door(player: Player) -> void:
	if locked:
		if to_local(player.global_position).z < DEEP / 2.0: # From inside
			_lock(false)
			_swing(true)
			return
		knocks += 1
		sound("diner_signs_knock", Vector3(0, 1.3, DEEP / 2.0), -6.0)
		await get_tree().create_timer(1.3, false).timeout
		if taken and is_inside_tree():
			sound("diner_signs_knock", Vector3(0, 1.0, 0), -14.0, 0.8)
			Captions.say(self, ANSWERS[(knocks - 1) % ANSWERS.size()])
			Diner.when_unseen(self, Vector3(0, 1.2, DEEP / 2.0), _vacate)
		return
	_swing(not is_open)


## They leave behind your back, and leave the door open.
func _vacate() -> void:
	if not taken:
		return
	taken = false
	locked = false
	sound("flush", Vector3(0, 0.4, 0), -12.0)
	_show()
	_swing(true, true)


func _swing(now: bool, at_once := false) -> void:
	is_open = now
	_show()
	if at_once:
		_place_door()
		return
	sound("diner_signs_stall", Vector3(0, 1, DEEP / 2.0), -12.0, 1.0 if now else 1.15)
	create_tween().tween_property(_hinge, "rotation:y", _angle(), 0.45).set_trans(Tween.TRANS_SINE)


func _angle() -> float:
	return -1.75 if is_open else 0.0


func _place_door() -> void:
	_hinge.rotation.y = _angle()


func _lock(now: bool) -> void:
	if is_open:
		return
	locked = now
	sound("diner_signs_latch", LATCH, -8.0)
	_show()


func _show() -> void:
	_bolt.position.x = LATCH.x + (0.05 if locked else 0.0)
	_flag.material_override = Blocks.material("#c4202b r0.4" if locked else "#f4f1e8 r0.5")
	_door_handle.prompt = "Knock" if locked else ("Close the door" if is_open else "Open the door")
	_latch.enabled = not is_open and not taken
	_latch.collision_layer = _door_handle.collision_layer if _latch.enabled else 0
	_latch.prompt = "Slide the latch back" if locked else "Slide the latch"


func capture() -> Dictionary:
	return {"open": is_open, "locked": locked, "taken": taken}


func restore(state: Dictionary) -> void:
	is_open = bool(state.get("open", false))
	locked = bool(state.get("locked", false))
	taken = bool(state.get("taken", taken))
	_show()
	_place_door()
