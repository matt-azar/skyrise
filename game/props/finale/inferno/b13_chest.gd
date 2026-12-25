class_name B13Chest
extends Prop
## A stone chest whose lid still opens.

@export var full := false

var open := false

var _lid: Node3D
var _handle: Interactable
var _swing: Tween


func _ready() -> void:
	var hall := B13Hall.of(self)
	var stone := hall.stone(Color("#6b5a42"), 0.35, 0.45, 0.0, Vector2(0.8, 0))
	hall.put("chest_base", stone, Vector3.ZERO, self)
	_lid = pivot(Vector3(0, 0.5, -0.32))
	hall.put("chest_lid", stone, Vector3.ZERO, _lid)
	if full:
		hall.put("hoard", FinaleGround.of(self).material_of("b13"), Vector3.ZERO, self)
	Blocks.add_shape(self, "Shape", Vector3(1.12, 0.62, 0.68), Vector3(0, 0.3, 0))
	_handle = handle("Open the chest", Vector3(1.2, 0.8, 0.8), Vector3(0, 0.42, 0.05), func(_who: Player) -> void: _turn(not open))
	remember()


func capture() -> Dictionary:
	return {"open": open}


func restore(state: Dictionary) -> void:
	open = state.get("open", false)
	_show(1.0 if open else 0.0)


func _turn(to: bool) -> void:
	open = to
	sound("cathedral_crypt_stone", Vector3(0, 0.6, 0), -4.0, 1.25 if to else 1.1)
	if _swing != null:
		_swing.kill()
	_swing = create_tween()
	_swing.tween_method(_show, clampf(-_lid.rotation.x / deg_to_rad(105), 0.0, 1.0), 1.0 if to else 0.0, 1.5 if to else 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT if to else Tween.EASE_IN)
	if not to:
		_swing.tween_callback(sound.bind("cathedral_crypt_rock", Vector3(0, 0.6, 0), -8.0, 1.5))


func _show(share: float) -> void:
	_lid.rotation.x = -deg_to_rad(105) * share
	_handle.prompt = "Close the chest" if open else "Open the chest"
