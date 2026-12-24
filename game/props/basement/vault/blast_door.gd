class_name VaultBlastDoor
extends Prop
## The shelter's steel door, two levers and a rubber seal. It stands open, and can
## be shut and opened from either side. Origin: the threshold. It opens toward +Z.

const WIDE := 1.5
const HIGH := 2.15
const ANGLE := deg_to_rad(100.0)
const SECONDS := 2.6

@export var is_open := true

var _hinge: AnimatableBody3D
var _shape: CollisionShape3D
var _levers: Array[Node3D] = []
var _handle: Interactable
var _groan: AudioStreamPlayer3D
var _busy := false


func _ready() -> void:
	remember()
	_hinge = AnimatableBody3D.new()
	_hinge.sync_to_physics = false
	_hinge.position = Vector3(-WIDE / 2.0 - 0.06, 0, 0.14)
	add_child(_hinge)
	var middle := Vector3(WIDE / 2.0 + 0.06, HIGH / 2.0 + 0.02, 0.0)
	Blocks.add_shape(_hinge, "Shape", Vector3(WIDE + 0.12, HIGH, 0.14), middle)
	_shape = _hinge.get_node(^"Shape") as CollisionShape3D
	var leaf := pivot(middle, _hinge)
	rounded(Vector3(WIDE + 0.12, HIGH, 0.13), 0.02, Vector3.ZERO, "#6d7a6c r0.5 m0.2", leaf)
	for side: float in [-1.0, 1.0]:
		for x: float in [-0.5, 0.0, 0.5]:
			box(Vector3(0.06, HIGH - 0.2, 0.03), Vector3(x, 0, side * 0.075), "#5c685c r0.5 m0.2", leaf)
		for y: float in [-0.75, 0.0, 0.75]:
			box(Vector3(WIDE - 0.05, 0.06, 0.034), Vector3(0, y, side * 0.076), "#5c685c r0.5 m0.2", leaf)
		box(Vector3(0.75, 0.24, 0.006), Vector3(-0.05, 0.38, side * 0.096), "#e2b834 r0.6", leaf)
	for side: float in [-1.0, 1.0]:
		cylinder(0.05, 0.3, Vector3(-WIDE / 2.0 - 0.06, side * 0.7, 0), "#3a423a r0.5 m0.4", leaf)
	BarMesh.merge(leaf)
	for side: float in [-1.0, 1.0]:
		var label := words("KEEP DOGGED", 0.1, Vector3(-0.05, 0.38, side * 0.1), Color("1c1e1e"), "sign", leaf)
		label.rotation.y = 0.0 if side > 0.0 else PI
	for y: float in [-0.45, 0.45]:
		var lever := pivot(Vector3(0.62, y, 0), leaf)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.34, 0.045, 0.03), Vector3(-0.1, 0, side * 0.13), "#c23a2c r0.45", lever)
			cylinder(0.04, 0.08, Vector3(0, 0, side * 0.1), "#3a423a r0.5 m0.4", lever).rotation.x = PI / 2.0
		_levers.append(lever)
	_handle = handle("", Vector3(WIDE + 0.12, HIGH, 0.32), middle, _on_used, _hinge)
	_groan = loop("loop_vault_hinge", Vector3(0, 1, 0), -10.0, 25.0)
	_groan.pitch_scale = 1.6
	Blocks.light_from_probes(self)
	_place()


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	is_open = bool(state)
	_place()


func _on_used(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	is_open = not is_open
	_handle.enabled = false
	_shape.disabled = true
	_groan.play()
	var tween := create_tween()
	if is_open:
		tween.tween_method(_turn_levers, 0.0, 1.0, 0.4)
		tween.tween_callback(func() -> void: sound("vault_dog", Vector3(0, 1.2, 0), -4.0, 1.1))
	tween.tween_property(_hinge, "rotation:y", -ANGLE if is_open else 0.0, SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if not is_open:
		tween.tween_callback(func() -> void: sound("vault_dog", Vector3(0, 1.2, 0), 0.0, 0.9))
		tween.tween_method(_turn_levers, 1.0, 0.0, 0.4)
	tween.tween_callback(func() -> void:
		_groan.stop()
		_busy = false
		if not is_open:
			Captions.say(self, "Shut. It is quieter than quiet.", 2.5)
		_place(false))


func _turn_levers(part: float) -> void:
	for i: int in 2:
		_levers[i].rotation.z = (1.0 if i == 0 else -1.0) * part * PI / 2.2


func _place(now := true) -> void:
	_hinge.rotation.y = -ANGLE if is_open else 0.0
	_turn_levers(1.0 if is_open else 0.0)
	_handle.enabled = true
	_handle.prompt = "Shut the blast door" if is_open else "Open the blast door"
	while not now and is_inside_tree() and _blocked():
		await get_tree().create_timer(0.2, false, true).timeout
	if not _busy:
		_shape.disabled = false


func _blocked() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := _hinge.to_local(player.global_position)
	return absf(at.z) < 0.45 and at.x > -0.4 and at.x < WIDE + 0.5
