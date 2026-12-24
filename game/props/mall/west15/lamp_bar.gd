extends Prop
## Three table lamps, all for sale and all plugged in.

const SHADES: Array[String] = ["#eaa888", "#58b0b0", "#d86c9c"]

var lit: Array = [true, false, true]

var _shades: Array[MeshInstance3D] = []
var _lamps: Array[OmniLight3D] = []


func _ready() -> void:
	remember()
	for i: int in 3:
		var at := Vector3((i - 1) * 0.58, 0.76, 0)
		match i:
			0:
				lathe([Vector2(0.08, 0), Vector2(0.08, 0.015), Vector2(0.03, 0.03), Vector2(0.075, 0.12), Vector2(0.02, 0.24), Vector2(0.01, 0.3), Vector2(0, 0.3)], at, "#1f8a86 r0.15")
			1:
				for j: int in 3:
					box(Vector3(0.15 - j * 0.04, 0.09, 0.15 - j * 0.04), at + Vector3(0, 0.045 + j * 0.09, 0), ["#f0b040 r0.4", "#4a2246 r0.4", "#d86c9c r0.4"][j])
				cylinder(0.01, 0.06, at + Vector3(0, 0.29, 0), "chrome")
			2:
				ball(0.075, at + Vector3(0, 0.07, 0), "#4a2246 r0.12")
				ball(0.055, at + Vector3(0, 0.18, 0), "#f0b040 r0.12")
				ball(0.035, at + Vector3(0, 0.26, 0), "#58e0d8 r0.12")
		_shades.append(lathe([Vector2(0.15, 0), Vector2(0.09, 0.19), Vector2(0.088, 0.19), Vector2(0.148, 0)], at + Vector3(0, 0.27, 0), SHADES[i]))
		_lamps.append(lamp(at + Vector3(0, 0.36, 0.05), Color("ffd2a0").lerp(Color(SHADES[i]), 0.3), 0.7, 2.6))
		handle("", Vector3(0.3, 0.5, 0.3), at + Vector3(0, 0.24, 0), _toggle.bind(i))
	_show()


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = state as Array
	_show()


func _toggle(_player: Player, i: int) -> void:
	lit[i] = not lit[i]
	sound("switch", _lamps[i].position, -10.0, 1.3)
	_show()


func _show() -> void:
	var handles := find_children("*", "Interactable", true, false)
	for i: int in 3:
		_lamps[i].visible = lit[i]
		_shades[i].material_override = Blocks.material(SHADES[i] + (" r0.8 g0.9" if lit[i] else " r0.8"))
		(handles[i] as Interactable).prompt = "Turn off the lamp" if lit[i] else "Turn on the lamp"
