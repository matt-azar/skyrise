extends "res://game/props/mall/video/shop.gd"
## A plaster hand to try nail polish on. It holds still.

const TIPS: Array[Vector3] = [Vector3(-0.071, 0.047, 0.042), Vector3(-0.033, 0.047, 0.118), Vector3(-0.004, 0.047, 0.13), Vector3(0.025, 0.047, 0.12), Vector3(0.051, 0.045, 0.092)]
const ROOTS: Array[Vector3] = [Vector3(-0.036, 0.034, -0.022), Vector3(-0.028, 0.036, 0.03), Vector3(-0.006, 0.037, 0.034), Vector3(0.016, 0.036, 0.03), Vector3(0.035, 0.034, 0.02)]

var nails: Array = ["", "", "", "", ""]

var _nails: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	var plaster := "#f4eee2 r0.7"
	rounded(Vector3(0.2, 0.02, 0.34), 0.008, Vector3(0, 0.01, 0.02), "#4a2246 r0.8")
	part(Shapes.sphere(Vector3(0.09, 0.04, 0.12), Blocks.material(plaster)), Vector3(0, 0.036, -0.012))
	tube([Vector3(0, 0.034, -0.14), Vector3(0, 0.036, -0.05)], 0.027, plaster)
	for i: int in 5:
		tube([ROOTS[i], ROOTS[i].lerp(TIPS[i], 0.5) + Vector3(0, 0.012, 0), TIPS[i] - Vector3(0, 0.008, 0)], 0.0098 if i else 0.0115, plaster)
		ball(0.0098 if i else 0.0115, TIPS[i] - Vector3(0, 0.008, 0), plaster)
		var nail := part(Shapes.sphere(Vector3(0.013, 0.004, 0.018), Blocks.material("#e8d8c8 r0.4")), TIPS[i] + Vector3(0, 0.0015, -0.001))
		nail.rotation.y = atan2(TIPS[i].x - ROOTS[i].x, TIPS[i].z - ROOTS[i].z)
		_nails.append(nail)
		handle("Paint this nail", Vector3(0.024, 0.04, 0.05), TIPS[i], func(_player: Player) -> void: _paint(i))


func capture() -> Variant:
	return nails


func restore(state: Variant) -> void:
	if state is Array and (state as Array).size() == 5:
		for i: int in 5:
			nails[i] = String(state[i])
			_show(i)


func _show(i: int) -> void:
	(_nails[i].mesh as ArrayMesh).surface_set_material(0, Blocks.material((String(nails[i]) + " r0.08") if not String(nails[i]).is_empty() else "#e8d8c8 r0.4"))


func _paint(i: int) -> void:
	var held := Hands.carried(self)
	if held == null or not String(held.id).begins_with("polish:"):
		Captions.say(self, "It is waiting for a color. They are on the wall.")
		return
	nails[i] = String(held.data.color)
	_show(i)
	sound("mall_v_brush", TIPS[i], -12.0, randf_range(0.9, 1.1))
	var left := nails.filter(func(one: String) -> bool: return one.is_empty()).size()
	if left == 0:
		var used := {}
		for one: String in nails:
			used[one] = true
		Captions.say(self, "All five the same. Classic." if used.size() == 1 else ("Five colors. The hand looks ready to go out." if used.size() == 5 else "Done. It is holding still so that it dries."))
