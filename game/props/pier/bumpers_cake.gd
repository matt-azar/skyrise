extends Prop
## A cake under glass that has been there since 1961. The cake is pier_bumpers_cake's still part.

var is_open := false

var _dome: Node3D
var _lid: Interactable
var _tastes := 0


func _ready() -> void:
	remember()
	_dome = pivot(Vector3(0, 0.975, 0))
	var glass := lathe([Vector2(0.196, 0), Vector2(0.2, 0.01), Vector2(0.196, 0.24), Vector2(0.18, 0.31), Vector2(0.13, 0.365), Vector2(0.06, 0.39), Vector2(0.0, 0.395)], Vector3.ZERO, "#cdd6c8 r0.08 a0.17", _dome)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lathe([Vector2(0.196, 0), Vector2(0.204, 0.004), Vector2(0.204, 0.012), Vector2(0.198, 0.016)], Vector3.ZERO, "#cdd6c8 r0.1 a0.4", _dome)
	lathe([Vector2(0.012, 0.392), Vector2(0.01, 0.405), Vector2(0.024, 0.42), Vector2(0.026, 0.435), Vector2(0.014, 0.45), Vector2(0, 0.452)], Vector3.ZERO, "#cdd6c8 r0.1 a0.5", _dome)
	_lid = handle("Lift the glass", Vector3(0.42, 0.46, 0.42), Vector3(0, 0.23, 0), _toggle, _dome)
	handle("Taste the icing", Vector3(0.3, 0.3, 0.3), Vector3(0, 1.12, 0), _taste)


func capture() -> Variant:
	return {"open": is_open, "tastes": _tastes}


func restore(state: Variant) -> void:
	_tastes = int(state.get("tastes", 0))
	is_open = bool(state.get("open", false))
	_dome.position = _place()
	_lid.prompt = "Put the glass back" if is_open else "Lift the glass"


func _place() -> Vector3:
	return Vector3(-0.46, 0.9, 0.0) if is_open else Vector3(0, 0.975, 0)


func _toggle(_player: Player) -> void:
	is_open = not is_open
	_lid.prompt = "Put the glass back" if is_open else "Lift the glass"
	sound("pier_bumpers_dome", Vector3(0, 1.1, 0), -10.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_dome, "position", Vector3(_dome.position.x, 1.42, 0), 0.45)
	tween.tween_property(_dome, "position", Vector3(_place().x, 1.42, 0), 0.4)
	tween.tween_property(_dome, "position", _place(), 0.45)
	tween.tween_callback(func() -> void: sound("pier_bumpers_clink", _place(), -14.0, 0.7))


func _taste(_player: Player) -> void:
	sound("crunch", Vector3(0, 1.1, 0), -14.0, 1.2)
	Captions.say(self, ["The icing is hard and sweet.", "It is mostly plaster.", "There is no cake in it."][_tastes % 3])
	_tastes += 1
