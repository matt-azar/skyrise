extends Prop
## The darkroom's curtain, which slides on its rail. Nobody is stopped by it.

const PUSHED := 0.24 # How much of its width it takes when it is open.

var is_shut := false

var _cloth: Node3D
var _use: Interactable


func _ready() -> void:
	remember()
	_cloth = pivot(Vector3.ZERO)
	MoonControlParts.add(self, "cloth", Vector3.ZERO, _cloth, 1.0, "curtain")
	_use = handle("", Vector3(0.34, 1.7, 0.2), Vector3(0.14, 1.1, 0), func(_who: Player) -> void:
		is_shut = not is_shut
		sound("page", Vector3(0.5, 2.0, 0), -6.0, 0.6)
		_show(0.7))
	_use.name = "Curtain"
	_show(0.0)


func capture() -> Variant:
	return is_shut


func restore(state: Variant) -> void:
	is_shut = bool(state)
	_show(0.0)


func _show(seconds: float) -> void:
	_use.prompt = "Open the curtain" if is_shut else "Draw the curtain"
	var wide := 1.0 if is_shut else PUSHED
	if seconds <= 0.0:
		_cloth.scale.x = wide
	else:
		create_tween().tween_property(_cloth, "scale:x", wide, seconds).set_trans(Tween.TRANS_SINE)
