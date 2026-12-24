class_name LullFrontStreetDoor
extends Prop
## The shop's front door, with its sign and its blind. The street behind it is painted on brick.
## The origin is on the floor, on the wall, and the shop is toward +Z.

const WIDE := 0.92
const TALL := 2.06

var is_open := false
var says_open := false
var blind_up := false

var _leaf: Node3D
var _sign: Node3D
var _blind: MeshInstance3D
var _hem: Node3D
var _door: Interactable
var _pull: Interactable
var _solid: AnimatableBody3D


func _ready() -> void:
	remember()
	var still := pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.11, TALL + 0.1, 0.14), Vector3(side * (WIDE / 2.0 + 0.055), (TALL + 0.1) / 2.0, 0.07), LullFront.WOOD, still)
	box(Vector3(WIDE + 0.3, 0.13, 0.17), Vector3(0, TALL + 0.115, 0.085), LullFront.WOOD, still)
	box(Vector3(WIDE + 0.36, 0.03, 0.2), Vector3(0, TALL + 0.195, 0.1), LullFront.WOOD, still)
	LullFront.merge(still)
	part(LullFront.sheet("street", Vector2(WIDE, TALL)), Vector3(0, TALL / 2.0, 0.012))
	_leaf = pivot(Vector3(-WIDE / 2.0, 0, 0.11))
	_solid = AnimatableBody3D.new()
	_solid.sync_to_physics = false
	_leaf.add_child(_solid)
	Blocks.add_shape(_solid, "Shape", Vector3(WIDE, TALL, 0.045), Vector3(WIDE / 2.0, TALL / 2.0, 0))
	var made := pivot(Vector3(WIDE / 2.0, 0, 0), _leaf)
	var paint := "#1d3a35 r0.4"
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.12, TALL - 0.01, 0.042), Vector3(side * (WIDE / 2.0 - 0.062), TALL / 2.0, 0), paint, made)
	for bar: Array in [[0.13, 0.26], [0.92, 0.14], [TALL - 0.075, 0.13]]:
		box(Vector3(WIDE - 0.24, bar[1], 0.042), Vector3(0, bar[0], 0), paint, made)
	box(Vector3(WIDE - 0.24, 0.6, 0.02), Vector3(0, 0.56, 0), paint, made)
	rounded(Vector3(0.44, 0.4, 0.034), 0.01, Vector3(0, 0.56, 0), paint, made)
	for face: float in [-1.0, 1.0]:
		ball(0.028, Vector3(WIDE / 2.0 - 0.06, 0.98, face * 0.06), LullFront.BRASS, made)
		cylinder(0.026, 0.008, Vector3(WIDE / 2.0 - 0.06, 0.98, face * 0.025), LullFront.BRASS, made).rotation.x = PI / 2.0
	box(Vector3(0.2, 0.06, 0.006), Vector3(0, 0.92, 0.024), LullFront.BRASS, made)
	box(Vector3(0.15, 0.022, 0.003), Vector3(0, 0.92, 0.028), LullFront.BLACK, made)
	LullFront.merge(made)
	box(Vector3(WIDE - 0.24, 0.94, 0.006), Vector3(WIDE / 2.0, 1.46, 0), "glass", _leaf)
	_blind = box(Vector3(WIDE - 0.26, 1.0, 0.004), Vector3.ZERO, "#8c7f5c r0.95", _leaf)
	_hem = pivot(Vector3.ZERO, _leaf)
	cylinder(0.008, WIDE - 0.26, Vector3.ZERO, LullFront.WOOD, _hem).rotation.z = PI / 2.0
	tube([Vector3.ZERO, Vector3(0, -0.07, 0.004)], 0.0015, "#e2d6b4 r0.9", _hem)
	ball(0.009, Vector3(0, -0.076, 0.004), LullFront.IVORY, _hem)
	_sign = pivot(Vector3(WIDE / 2.0, 1.42, 0.05), _leaf)
	tube([Vector3(-0.12, 0.06, 0), Vector3(0, 0.2, 0), Vector3(0.12, 0.06, 0)], 0.0015, "#d8cba8 r0.9", _sign)
	for side: int in 2:
		var face := pivot(Vector3.ZERO, _sign)
		face.rotation.y = side * PI
		box(Vector3(0.32, 0.13, 0.004), Vector3(0, 0, 0.002), LullFront.NAVY, face)
		box(Vector3(0.3, 0.11, 0.001), Vector3(0, 0, 0.0045), "#e8dfc6 r0.8", face)
		words("OPEN" if side == 0 else "CLOSED", 0.07, Vector3(0, 0, 0.0056), Color("18203f") if side == 0 else Color("a8483a"), "deco", face)
	handle("Turn the sign", Vector3(0.34, 0.24, 0.05), Vector3(0, 0.03, 0.02), func(_player: Player) -> void:
		says_open = not says_open
		sound("page", Vector3(0, 1.4, 0.1), -8.0, 1.3)
		create_tween().tween_property(_sign, "rotation:y", 0.0 if says_open else PI, 0.45).set_trans(Tween.TRANS_BACK)
		Captions.say(self, "Open. Nothing happens at once." if says_open else "Closed. Business continues."), _sign)
	_pull = handle("Raise the blind", Vector3(0.1, 0.12, 0.06), Vector3(0.24, -0.02, 0.03), func(_player: Player) -> void:
		sound("curtain", Vector3(0, 1.6, 0.1), -10.0, 1.6)
		_show_blind(not blind_up, false), _hem)
	_door = handle("Open the door", Vector3(0.36, 0.5, 0.12), Vector3(WIDE - 0.18, 0.98, 0), func(_player: Player) -> void: _swing(not is_open), _leaf)
	_sign.rotation.y = PI
	_show_blind(false, true)


func _show_blind(up: bool, instant: bool) -> void:
	blind_up = up
	_pull.prompt = "Lower the blind" if up else "Raise the blind"
	var to := 0.1 if up else 0.9
	if instant:
		_roll(to)
	else:
		create_tween().tween_method(_roll, 0.9 if up else 0.1, to, 0.5).set_trans(Tween.TRANS_QUAD)


func _roll(down: float) -> void:
	_blind.scale.y = down
	_blind.position = Vector3(WIDE / 2.0, 1.92 - down / 2.0, 0.012)
	_hem.position = Vector3(WIDE / 2.0, 1.92 - down, 0.016)


func _swing(opening: bool, instant := false) -> void:
	is_open = opening
	_door.prompt = "Close the door" if opening else "Open the door"
	_solid.collision_layer = 0
	var angle := deg_to_rad(-100.0) if opening else 0.0
	if instant:
		_leaf.rotation.y = angle
		_solid.collision_layer = 0 if opening else 1
		return
	sound("door_open" if opening else "door_close", Vector3(0, 1, 0.1), -9.0)
	sound("desk_bell", Vector3(0, 2.0, 0.1), -14.0, 1.5)
	var tween := create_tween()
	tween.tween_property(_leaf, "rotation:y", angle, 0.7).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(func() -> void:
		_solid.collision_layer = 0 if is_open else 1
		if is_open:
			Captions.say(self, "The street is out. It has been out since 1928."))


func capture() -> Dictionary:
	return {"open": is_open, "sign": says_open, "blind": blind_up}


func restore(state: Dictionary) -> void:
	says_open = bool(state.get("sign", false))
	_sign.rotation.y = 0.0 if says_open else PI
	_show_blind(bool(state.get("blind", false)), true)
	_swing(bool(state.get("open", false)), true)
