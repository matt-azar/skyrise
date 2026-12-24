extends Prop
## The knob by the door for the control room's ceiling lights.

var level := 1

var _knob: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_knob = pivot(Vector3(0, 0, 0.012))
	cylinder(0.026, 0.022, Vector3(0, 0, 0.011), "#c9652a r0.35", _knob).rotation.x = PI / 2.0
	box(Vector3(0.004, 0.02, 0.003), Vector3(0, 0.014, 0.0225), "#e2d8c2 r0.4", _knob)
	_handle = handle("", Vector3(0.13, 0.18, 0.08), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		level = (level + 1) % TvControlCeiling.NAMES.size()
		sound("click", Vector3.ZERO, -8.0)
		_show())
	FloorManager.when_complete(_show)


func capture() -> Variant:
	return level


func restore(state: Variant) -> void:
	level = clampi(int(state), 0, TvControlCeiling.NAMES.size() - 1)
	_show()


func _show() -> void:
	_knob.rotation.z = 2.1 - level * 1.4
	_handle.prompt = "Room lights: " + TvControlCeiling.NAMES[level]
	get_tree().call_group(TvControlCeiling.GROUP, &"set_level", level)
