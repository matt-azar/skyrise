class_name LullCameraBlackout
extends Prop
## A black oilcloth blind over a darkroom window. It rolls up, and the evening comes in.
## The origin is on the wall at floor level under the window's middle, facing into the room.

@export var width := 1.9
@export var top := 3.4
@export var low := 0.3

var raised := 0.0
var is_up := false

var _cloth: MeshInstance3D
var _bar: Node3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	cylinder(0.035, width + 0.06, Vector3(0, top, 0.06), "#1b1a1d r0.45").rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.05, top - low + 0.05, 0.05), Vector3(side * (width / 2.0 + 0.02), (top + low) / 2.0, 0.045), "#1b1a1d r0.6")
	_cloth = part(Blocks.box_mesh(Vector3(width, 1.0, 0.006), "#0d0c10 r0.72"), Vector3.ZERO)
	_bar = pivot(Vector3.ZERO)
	rounded(Vector3(width, 0.035, 0.022), 0.006, Vector3.ZERO, "#5e2f1e r0.38", _bar)
	tube([Vector3(0, -0.01, 0.01), Vector3(0, -0.09, 0.014)], 0.003, "#cfc6b0 r0.9", _bar)
	ball(0.014, Vector3(0, -0.1, 0.014), "#cfc6b0 r0.6", _bar)
	_handle = handle("Raise the blind", Vector3(0.9, 1.1, 0.12), Vector3(0, 1.35, 0.1), func(_by: Player) -> void: pull(not is_up))
	_lay(0.0)


func pull(up: bool, instant := false) -> void:
	is_up = up
	_handle.prompt = "Lower the blind" if up else "Raise the blind"
	if _tween != null:
		_tween.kill()
	if instant:
		_lay(1.0 if up else 0.0)
	else:
		sound("tv_attic_backdrop_roll", Vector3(0, 1.6, 0.1), -12.0, 1.2)
		_tween = create_tween()
		_tween.tween_method(_lay, raised, 1.0 if up else 0.0, 1.1).set_trans(Tween.TRANS_SINE)
	var any := up
	for other: Node in get_parent().get_children():
		if other is LullCameraBlackout and (other as LullCameraBlackout).is_up:
			any = true
	var lights := LullCameraLights.of(self)
	if lights != null:
		lights.set_blind(any, instant)


func capture() -> Variant:
	return is_up


func restore(state: Variant) -> void:
	pull(bool(state), true)


func _lay(amount: float) -> void:
	raised = amount
	var bottom := lerpf(low, top - 0.12, amount)
	_cloth.scale.y = maxf(top - bottom, 0.02)
	_cloth.position = Vector3(0, (top + bottom) / 2.0, 0.045)
	_bar.position = Vector3(0, bottom, 0.052)
