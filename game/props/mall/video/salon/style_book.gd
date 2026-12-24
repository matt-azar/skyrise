extends "res://game/props/mall/video/shop.gd"
## The style book: ten haircuts on heavy pages. Pages turn both ways.

const PAGE := Vector2(0.2, 0.3)
const COUNT := 10

var spread := 0

var _station: PropStation
var _left: MeshInstance3D
var _right: MeshInstance3D
var _leaf: Node3D
var _faces: Array[MeshInstance3D] = []
var _busy := false


func _ready() -> void:
	rounded(Vector3(0.43, 0.012, 0.32), 0.004, Vector3(0, 0.006, 0), "#4a2246 r0.5")
	boxes([[Vector3(0.2, 0.012, 0.3), Vector3(-0.102, 0.018, 0), "#f4ecd8 r0.8"], [Vector3(0.2, 0.012, 0.3), Vector3(0.102, 0.018, 0), "#f4ecd8 r0.8"]])
	_left = _page(0, Vector3(-0.102, 0.0246, 0), self)
	_right = _page(1, Vector3(0.102, 0.0246, 0), self)
	_leaf = pivot(Vector3(0, 0.0255, 0))
	_leaf.hide()
	_station = station("Page through the style book", "[A] [D]  Turn pages", Vector3(0.44, 0.06, 0.32), Vector3(0, 0.03, 0), Vector3(0, 0.42, 0.17), Vector3(0, 0.02, 0.0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right") or event.is_action_pressed(&"fire"):
			turn(1)
		elif event.is_action_pressed(&"left"):
			turn(-1))


func _page(number: int, at: Vector3, parent: Node3D, under := false) -> MeshInstance3D:
	var node := part(null, at, parent)
	node.mesh = _print(number, under)
	return node


func _print(number: int, under := false) -> ArrayMesh:
	var flat := Basis(Vector3.RIGHT, -PI / 2.0)
	if under:
		flat = Basis(Vector3.BACK, PI) * flat
	return cards([[Art.cell(number, 5, 2), PAGE, Transform3D(flat, Vector3.ZERO)]], paper("salon_styles", 0.16, 0.3))


func turn(step: int) -> void:
	var next := spread + step
	if _busy or next < 0 or next * 2 >= COUNT:
		return
	_busy = true
	sound("page", Vector3(0, 0.05, 0), -8.0, 0.85)
	for face: MeshInstance3D in _faces:
		face.queue_free()
	var front := (spread if step > 0 else next) * 2 + 1
	_faces = [_page(front, Vector3(0.102, 0.0004, 0), _leaf), _page(front + 1, Vector3(0.102, -0.0004, 0), _leaf, true)]
	_leaf.rotation.z = 0.0 if step > 0 else PI
	_leaf.show()
	if step > 0:
		_right.mesh = _print(next * 2 + 1)
	else:
		_left.mesh = _print(next * 2)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_leaf, "rotation:z", PI if step > 0 else 0.0, 0.5)
	await tween.finished
	spread = next
	_left.mesh = _print(next * 2)
	_right.mesh = _print(next * 2 + 1)
	_leaf.hide()
	_busy = false
