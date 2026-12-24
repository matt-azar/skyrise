extends Prop
## The warden's decanter. It holds cold tea, which is nobody's business.

const AT := Vector3(0.06, 0.924, 0.0)
const FULL := 6

var left := FULL

var _bottle: Node3D
var _tea: MeshInstance3D
var _glass_tea: MeshInstance3D
var _handle: Interactable
var _is_poured := false


func _ready() -> void:
	remember()
	_bottle = pivot(AT)
	_tea = lathe([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.058, 0.12), Vector2(0, 0.12)], Vector3(0, 0.006, 0), "#8a4a1a r0.1 a0.75", _bottle)
	lathe([Vector2(0, 0), Vector2(0.064, 0), Vector2(0.066, 0.13), Vector2(0.024, 0.17), Vector2(0.02, 0.215), Vector2(0.03, 0.225)], Vector3.ZERO, "#dfeaea r0.04 a0.28", _bottle)
	ball(0.026, Vector3(0, 0.245, 0), "#dfeaea r0.04 a0.45", _bottle)
	tube([Vector3(-0.05, 0.165, 0.045), Vector3(0, 0.12, 0.071), Vector3(0.05, 0.165, 0.045)], 0.0018, "hotel_brass", _bottle)
	box(Vector3(0.05, 0.026, 0.003), Vector3(0, 0.108, 0.072), "hotel_brass", _bottle)
	words("TEA", 0.02, Vector3(0, 0.108, 0.0745), Color("1c1408"), "serif_bold", _bottle)
	_glass_tea = cylinder(0.031, 0.04, Vector3(0.36, 0.948, 0), "#8a4a1a r0.1 a0.75")
	_handle = handle("", Vector3(0.6, 0.32, 0.3), Vector3(0.2, 1.05, 0.03), func(_player: Player) -> void: _use())
	_show()


func _use() -> void:
	if _is_poured:
		_is_poured = false
		sound("penthouse_sip", AT, -8.0)
		Captions.say(self, ["Cold tea. Very good cold tea.", "Tea. The good glass makes it an occasion.", "It tastes of the end of a shift."].pick_random())
	elif left > 0:
		left -= 1
		_is_poured = true
		sound("hotel_pour", AT, -10.0)
		var tip := create_tween().set_trans(Tween.TRANS_SINE)
		tip.tween_property(_bottle, "position", AT + Vector3(0.12, 0.14, 0), 0.35)
		tip.parallel().tween_property(_bottle, "rotation:z", -1.2, 0.35)
		tip.tween_interval(0.7)
		tip.tween_property(_bottle, "position", AT, 0.35)
		tip.parallel().tween_property(_bottle, "rotation:z", 0.0, 0.35)
	else:
		left = FULL
		sound("office80_glug", AT, -10.0)
		Captions.say(self, "There is a full pot behind it, still warm.")
	_show()


func _show() -> void:
	_handle.prompt = "Drink" if _is_poured else ("Pour a glass" if left > 0 else "Fill the decanter")
	_tea.scale.y = maxf(left / float(FULL), 0.02)
	_glass_tea.visible = _is_poured


func capture() -> int:
	return left


func restore(state: Variant) -> void:
	left = clampi(int(state), 0, FULL)
	_show()
