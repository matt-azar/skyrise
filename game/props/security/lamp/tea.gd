extends Prop
## The lamp watch's flask and its two cups. The second cup is always full.

var is_poured := false

var _flask: Node3D
var _tea: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_flask = pivot(Vector3(0.18, 0.46, -0.06))
	lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.2), Vector2(0.03, 0.235), Vector2(0.03, 0.27), Vector2(0, 0.27)], Vector3.ZERO, "#8a3a2a r0.4 m0.2", _flask)
	for y: float in [0.0, 0.19]:
		cylinder(0.046, 0.014, Vector3(0, y + 0.007, 0), "chrome", _flask)
	for i: int in 2:
		var at := Vector3(0.1 + 0.1 * i, 0.46, 0.1)
		lathe([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.032, 0.06), Vector2(0.029, 0.06), Vector2(0.026, 0.005), Vector2(0, 0.005)], at, "#d8d2c0 r0.4", self)
		var tea := cylinder(0.028, 0.002, at + Vector3.UP * 0.048, "#6a3614 r0.1")
		if i == 0:
			_tea = tea
	_handle = handle("", Vector3(0.3, 0.32, 0.3), Vector3(0.17, 0.58, 0.02), func(_player: Player) -> void: _use())
	_show()


func _use() -> void:
	is_poured = not is_poured
	if is_poured:
		sound("hotel_pour", _flask.position, -12.0)
		var tip := create_tween().set_trans(Tween.TRANS_SINE)
		tip.tween_property(_flask, "rotation:x", 0.9, 0.3)
		tip.tween_interval(0.6)
		tip.tween_property(_flask, "rotation:x", 0.0, 0.3)
	else:
		sound("penthouse_sip", _flask.position, -10.0)
		Captions.say(self, "Cold. The other cup is still steaming.")
	_show()


func _show() -> void:
	_tea.visible = is_poured
	_handle.prompt = "Drink the tea" if is_poured else "Pour some tea"


func capture() -> bool:
	return is_poured


func restore(state: Variant) -> void:
	is_poured = bool(state)
	_show()
