class_name VaultTeller
extends Prop
## The shutter behind a teller's grille. The window's cage is the prop's boxes. A
## shutter rolls by hand, or all of them at once when the alarm goes.

const DROP := 0.92

@export var number := 1

var is_shut := false

var _shutter: MeshInstance3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	add_to_group(&"vault_shutters")
	_shutter = box(Vector3(0.86, DROP, 0.025), Vector3(0, 1.62, -0.07), "#7d7a6e r0.4 m0.6")
	for i: int in 9:
		box(Vector3(0.86, 0.02, 0.012), Vector3(0, -DROP / 2.0 + 0.05 + i * 0.1, 0.014), "#5d5a50 r0.4 m0.6", _shutter)
	words(str(number), 0.16, Vector3(0, 2.34, 0.075), Color("f0dcae"), "serif_bold")
	_handle = handle("", Vector3(0.86, 0.9, 0.05), Vector3(0, 1.6, 0.06), func(_player: Player) -> void: roll(not is_shut))
	handle("Ring for the teller", Vector3(0.12, 0.09, 0.12), Vector3(0.3, 1.14, 0.17), func(_player: Player) -> void:
		sound("desk_bell", Vector3(0.3, 1.14, 0.17), -8.0, 1.0 + number * 0.01)
		Captions.say(self, "Nobody comes. A stool turns a little." if number == 7 else ["Nobody comes.", "Next window, please.", "Nobody comes, politely."][number % 3], 2.0))
	_show(true)


func capture() -> Variant:
	return is_shut


func restore(state: Variant) -> void:
	is_shut = bool(state)
	_show(true)


func roll(shut: bool) -> void:
	if shut == is_shut:
		return
	is_shut = shut
	sound("vault_shutter", Vector3(0, 1.6, 0), -5.0, randf_range(0.95, 1.05))
	_show()


func _show(instant := false) -> void:
	_handle.prompt = "Raise the shutter" if is_shut else "Lower the shutter"
	var high := 1.0 if is_shut else 0.03
	if _tween != null:
		_tween.kill()
	if instant:
		_place(high)
	else:
		_tween = create_tween()
		_tween.tween_method(_place, _shutter.scale.y, high, 0.95).set_trans(Tween.TRANS_BOUNCE if is_shut else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _place(high: float) -> void:
	_shutter.scale.y = high
	_shutter.position.y = 2.08 - DROP * high / 2.0
