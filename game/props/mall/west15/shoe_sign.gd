extends Prop
## The shoe shop's sign: its name, and two neon shoes. Only one of them works.

const SIGN := &"mall_w15_sign"

## Both shoes lit. It takes some doing.
var paired := false

var _second: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	add_to_group(SIGN)
	for i: int in 2:
		var x := -0.78 + i * 0.32
		var y := 0.3 - i * 0.16
		var turn := Basis(Vector3.BACK, 0.5 - i * 0.5)
		var path: Array[Vector3] = []
		for point: Vector2 in [Vector2(-0.17, 0.12), Vector2(-0.16, 0.02), Vector2(-0.155, -0.1), Vector2(-0.125, -0.1), Vector2(-0.115, 0.0), Vector2(0.0, -0.075), Vector2(0.17, -0.1), Vector2(0.19, -0.085), Vector2(0.15, -0.045), Vector2(0.05, 0.0), Vector2(-0.03, 0.05), Vector2(-0.12, 0.06), Vector2(-0.17, 0.12)]:
			path.append(turn * Vector3(point.x * 0.85, point.y * 0.85, 0.05) + Vector3(x, y, 0))
		var shoe := tube(path, 0.011, "#ff8fc0 g2.2")
		if i == 1:
			_second.append(shoe)
	for line: Array in [["The Other", 0.19, 0.36, 0.4], ["Shoe", 0.32, 0.08, 0.4]]:
		var tint := Color("58e0d8")
		var label := words(String(line[0]), line[1], Vector3(line[3], line[2], 0.05), Color(tint.r * 1.3, tint.g * 1.3, tint.b * 1.3), "neon")
		label.double_sided = false
	_show()


func capture() -> Variant:
	return paired


func restore(state: Variant) -> void:
	paired = bool(state)
	_show()


## The other one has dropped.
func complete() -> void:
	paired = true
	for lit: bool in [true, false, true, false, true]:
		_light(lit)
		sound("switch", Vector3.ZERO, -14.0, 1.4)
		await get_tree().create_timer(0.11, false).timeout
		if not is_inside_tree():
			return
	_show()


func _show() -> void:
	_light(paired)


func _light(on: bool) -> void:
	for shoe: MeshInstance3D in _second:
		shoe.material_override = Blocks.material("#ff8fc0 g2.2" if on else "#5a3848 r0.3")
