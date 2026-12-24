class_name HauntedStudyGasolier
extends HauntedProp
## The library's hanging gas lamp, with a chain to turn it down. Its arms come from data.

const REACH := 0.42
const DROP := 0.83

var is_lit := true

var _flames: Array[HauntedFlame] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	for i: int in 4:
		var way := Vector3.BACK.rotated(Vector3.UP, i * TAU / 4.0 + PI / 4.0)
		_flames.append(HauntedFlame.add_to(self, way * REACH + Vector3(0, -DROP + 0.12, 0), 1.7))
	_flames.append(HauntedFlame.add_to(self, Vector3(0, -DROP - 0.16, 0), 0.01, 1.25, 6.0)) # The light of all four.
	tube([Vector3(0, -DROP - 0.1, 0), Vector3(0, -DROP - 0.62, 0)], 0.003, "haunted_brass")
	ball(0.018, Vector3(0, -DROP - 0.64, 0), "haunted_brass")
	_handle = handle("", Vector3(0.18, 0.5, 0.18), Vector3(0, -DROP - 0.5, 0), func(_player: Player) -> void:
		is_lit = not is_lit
		sound("haunted_gas_on" if is_lit else "haunted_gas_off", Vector3(0, -DROP, 0), -4.0)
		_show())
	_show()


func capture() -> Variant:
	return is_lit


func restore(state: Variant) -> void:
	is_lit = bool(state)
	_show()


func _show() -> void:
	_handle.prompt = "Turn down the gas" if is_lit else "Turn up the gas"
	for flame: HauntedFlame in _flames:
		flame.lit = is_lit
