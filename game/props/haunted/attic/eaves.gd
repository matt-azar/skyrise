class_name HauntedEaves
extends HauntedAtticProp
## A little door in the knee wall. Behind it is this attic, a foot high, with
## everything where it is now, and a little door in its knee wall, open.

var is_open := false

var _leaf: Node3D
var _latch: Interactable
var _bulb: OmniLight3D
var _model: Node3D
var _you: Node3D


func _ready() -> void:
	remember()
	_leaf = pivot(Vector3(-0.36, 0.1, 0.02))
	box(Vector3(0.72, 0.86, 0.025), Vector3(0.36, 0.43, 0), "haunted_boards", _leaf)
	for y: float in [0.14, 0.72]:
		box(Vector3(0.66, 0.09, 0.02), Vector3(0.36, y, 0.02), "haunted_wood", _leaf)
	var brace := box(Vector3(0.09, 0.76, 0.018), Vector3(0.36, 0.43, 0.02), "haunted_wood", _leaf)
	brace.rotation.z = 0.72
	ball(0.022, Vector3(0.66, 0.46, 0.04), "haunted_iron", _leaf)
	var hands := pivot(Vector3(0.36, 0.5, -0.016), _leaf)
	hands.rotation.y = PI
	for i: int in 3: # On the inside.
		_print(Vector3(-0.2 + i * 0.2, -0.12 + 0.13 * (i % 2), 0), 0.3 * (i - 1), hands)
	HauntedVeil.over(hands)
	_model = pivot(Vector3(0, 0.11, -0.27))
	_furnish()
	_bulb = lamp(Vector3(0, 0.42, -0.18), Color("ffb469"), 0.5, 1.1)
	_latch = handle("", Vector3(0.74, 0.86, 0.1), Vector3(0, 0.53, 0.04), func(_by: Player) -> void: set_open(not is_open))
	set_open(false, true)
	set_process(false)


## A hand, in five short strokes and a palm.
func _print(at: Vector3, lean: float, parent: Node3D) -> void:
	var hand := pivot(at, parent)
	hand.rotation.z = lean
	var pale := "#c8ffe0 r0.9 g0.5"
	cylinder(0.026, 0.002, Vector3.ZERO, pale, hand).rotation.x = PI / 2.0
	for i: int in 5:
		var angle := -0.75 + i * 0.32
		var finger := rounded(Vector3(0.011, 0.05, 0.002), 0.001, Vector3(sin(angle) * 0.055, cos(angle) * 0.055, 0), pale, hand)
		finger.rotation.z = -angle


## This attic at one to thirty-six. Its south wall is toward us.
func _furnish() -> void:
	const S := 1.0 / 36.0
	var m := pivot(Vector3(0, 0, 0), _model)
	m.scale = Vector3.ONE * S
	box(Vector3(24, 0.2, 8), Vector3(0, -0.1, 0), "haunted_boards", m)
	box(Vector3(24, 3.4, 0.2), Vector3(0, 1.7, -4), "haunted_boards", m)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.2, 3.4, 8), Vector3(side * 12, 1.7, 0), "haunted_boards", m)
	for x: int in 9:
		box(Vector3(0.25, 0.3, 8), Vector3(-11 + x * 2.75, 3.2, 0), "haunted_wood", m)
	box(Vector3(1.3, 2.2, 0.1), Vector3(0, 1.1, -3.86), "#ffe2b0 r0.5 g2.2", m) # The elevator, with its doors open.
	box(Vector3(1.3, 2.9, 0.9), Vector3(-3.4, 1.45, 2.4), "haunted_brick", m)
	for spot: Array in [[-9, 1.8, 1.6], [-7.4, 2.2, 1.1], [-10, 2.6, 2.2], [3, 1.8, 1.0], [6, 2.2, 1.6], [8.4, 1.4, 0.7], [5, -2.6, 0.9], [-4, -2.4, 0.8]]:
		rounded(Vector3(1.0, spot[2], 0.9), 0.2, Vector3(spot[0], float(spot[2]) / 2.0, spot[1]), "dust_sheet" if spot[0] > 2 and spot[1] > 1 else "haunted_wood", m)
	box(Vector3(0.74, 0.86, 0.05), Vector3(-5, 0.55, -3.88), "#ffd9a0 r0.5 g1.2", m)
	_you = pivot(Vector3(-5, 0, -3.0), m)
	lathe([Vector2(0.24, 0), Vector2(0.2, 0.5), Vector2(0.15, 0.95), Vector2(0.05, 1.05)], Vector3.ZERO, "#20222a r0.9", _you)
	ball(0.13, Vector3(0, 1.16, -0.05), "#3a2c22 r0.9", _you)


func set_open(now: bool, at_once := false) -> void:
	is_open = now
	_latch.prompt = "Close the little door" if now else "Open the little door"
	_model.visible = now
	_bulb.visible = now
	var there := -1.9 if now else 0.0
	allow(_latch, true)
	_latch.position = Vector3(-0.5, 0.53, 0.32) if now else Vector3(0, 0.53, 0.04)
	(_latch.get_child(0) as CollisionShape3D).shape.set(&"size", Vector3(0.34, 0.86, 0.7) if now else Vector3(0.74, 0.86, 0.1))
	if at_once:
		_leaf.rotation.y = there
		return
	sound("cupboard_open" if now else "cupboard_close", Vector3(0, 0.5, 0), -10.0, 0.9)
	create_tween().tween_property(_leaf, ^"rotation:y", there, 0.7).set_trans(Tween.TRANS_SINE)
	if now:
		Captions.say(self, "This attic, a foot high. Someone small is kneeling at a little door.")
		fact("haunted_attic_eaves")


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	set_open(bool(state), true)
