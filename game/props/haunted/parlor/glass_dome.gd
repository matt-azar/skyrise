extends HauntedProp
## Wax flowers under a glass dome, which lifts off and stands beside them.

var lifted := false

var _dome: Node3D
var _handle: Interactable


func _ready() -> void:
	_dome = pivot(Vector3(0, 0.035, 0))
	lathe([Vector2(0.105, 0), Vector2(0.108, 0.02), Vector2(0.108, 0.2), Vector2(0.1, 0.25), Vector2(0.075, 0.29), Vector2(0.035, 0.31), Vector2(0, 0.314)], Vector3.ZERO, "#e4f2f2 r0.03 a0.13", _dome)
	ball(0.011, Vector3(0, 0.322, 0), "#e4f2f2 r0.05 a0.5", _dome)
	_handle = handle("Lift the dome", Vector3(0.24, 0.36, 0.24), Vector3(0, 0.2, 0), func(_by: Player) -> void: lift())


func lift() -> void:
	lifted = not lifted
	_handle.prompt = "Put back the dome" if lifted else "Lift the dome"
	sound("clink", Vector3(0, 0.1, 0), -14.0, 0.7)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_dome, ^"position:y", 0.4, 0.5)
	if lifted:
		tween.tween_property(_dome, ^"position", Vector3(-0.24, 0.012, 0.0), 0.6)
		Captions.say(self, "Wax lilies. They smell of real ones.")
	else:
		tween.tween_property(_dome, ^"position", Vector3(0, 0.035, 0), 0.6)
