extends Prop
## An electric fire for the guard's feet.

var is_on := false

var _bars: Array[MeshInstance3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	for y: float in [0.16, 0.32]:
		var bar := cylinder(0.012, 0.44, Vector3(0, y, 0.0), "#6a6258 r0.8")
		bar.rotation.z = PI / 2.0
		_bars.append(bar)
	_handle = handle("", Vector3(0.52, 0.5, 0.24), Vector3(0, 0.26, 0), func(_player: Player) -> void:
		is_on = not is_on
		sound("security_gate_switch", Vector3(0, 0.4, 0), -12.0)
		_show())
	_show()


func _show() -> void:
	_handle.prompt = "Switch the heater off" if is_on else "Switch the heater on"
	for bar: MeshInstance3D in _bars:
		bar.material_override = Blocks.material("#ff5a20 r0.8 g2.5") if is_on else null


func capture() -> bool:
	return is_on


func restore(state: Variant) -> void:
	is_on = bool(state)
	_show()
