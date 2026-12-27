class_name CathedralTranseptConfessional
extends Prop
## A confessional: the priest's seat on one side, and a place to kneel on the other. Both
## are empty, and each has a curtain.

const PLACES: Array[float] = [-0.625, 0.625] ## x of the two sides.

var _curtains: Array[MeshInstance3D] = []
var _drawn: Array[bool] = [false, false]


func _ready() -> void:
	remember()
	for node: Node in get_children():
		if node is Seat:
			(node as Seat).prompt = "Sit" if (node as Seat).position.x < 0.0 else "Kneel"
	for i: int in 2:
		_build_curtain(i)


func _build_curtain(i: int) -> void:
	var points := PackedVector2Array()
	for k: int in 33: # Pleats, drawn out along x and seen from above.
		points.append(Vector2(k / 32.0, 0.022 * sin(k * PI / 3.2)))
	for k: int in range(32, -1, -1):
		points.append(Vector2(k / 32.0, 0.022 * sin(k * PI / 3.2) + 0.006))
	tube([Vector3(PLACES[i] - 0.55, 2.13, 0.86), Vector3(PLACES[i] + 0.55, 2.13, 0.86)], 0.008, CathedralTransept.BRASS)
	var cloth := part(Shapes.prism(points, 1.86, Blocks.material("#5d3f86 r0.95")), Vector3(PLACES[i] - 0.54, 1.19, 0.86))
	cloth.rotation.x = PI / 2.0
	_curtains.append(cloth)
	_hang(0.16, i)
	var pull := handle("Draw the curtain", Vector3(0.2, 1.7, 0.1), Vector3(PLACES[i] - 0.46, 1.1, 0.86), func(_player: Player) -> void: draw_curtain(i))
	pull.name = "Curtain%d" % i


func draw_curtain(i: int) -> void:
	_drawn[i] = not _drawn[i]
	sound("cathedral_transept_curtain", Vector3(PLACES[i], 1.4, 0.86), -6.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(_hang.bind(i), 0.92 if not _drawn[i] else 0.16, 0.92 if _drawn[i] else 0.16, 0.8)
	fact("cathedral_booth")


func _hang(share: float, i: int) -> void:
	_curtains[i].scale.x = share * 1.09
	_curtains[i].scale.y = lerpf(1.7, 1.0, share) # The folds are deeper when it is gathered.


func capture() -> Dictionary:
	return {"drawn": _drawn}


func restore(state: Dictionary) -> void:
	var drawn: Array = state.get("drawn", [false, false])
	for i: int in 2:
		_drawn[i] = bool(drawn[i])
		_hang(0.92 if _drawn[i] else 0.16, i)
