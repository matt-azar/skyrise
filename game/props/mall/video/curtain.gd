extends "res://game/props/mall/video/shop.gd"
## A curtain across a doorway. Nobody is stopped by it, only discouraged.

@export var wide := 1.1
@export var tall := 2.1
@export var paint := "#7a1c2c r0.95"

var is_open := false

var _cloth: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var rod := cylinder(0.014, wide + 0.1, Vector3(0, tall + 0.03, 0), "brass")
	rod.rotation.z = PI / 2.0
	_cloth = pivot(Vector3(-wide / 2.0, 0, 0))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material(paint))
	var folds := 44
	for i: int in folds:
		var from := i / float(folds)
		var to := (i + 1) / float(folds)
		var a := Vector3(from * wide, 0, sin(from * TAU * 6.0) * 0.035)
		var b := Vector3(to * wide, 0, sin(to * TAU * 6.0) * 0.035)
		var up := Vector3(0, tall, 0)
		for side: float in [1.0, -1.0]:
			var normal := (b - a).cross(Vector3.UP).normalized() * -side
			var corners: Array[Vector3] = [a, b, b + up, a, b + up, a + up]
			if side > 0:
				corners.reverse()
			for corner: Vector3 in corners:
				tool.set_normal(-normal)
				tool.add_vertex(corner + Vector3(0, 0.02, 0))
	part(tool.commit(), Vector3.ZERO, _cloth)
	_handle = handle("Open the curtain", Vector3(wide, 1.6, 0.12), Vector3(0, 1.0, 0), func(_player: Player) -> void: _draw_it(not is_open))


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_draw_it(bool(state), true)


func _draw_it(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the curtain" if now else "Open the curtain"
	var shape := _handle.get_node(^"Shape") as CollisionShape3D
	(shape.shape as BoxShape3D).size.x = wide * (0.28 if now else 1.0)
	shape.position.x = -wide * 0.36 if now else 0.0
	if instant:
		_cloth.scale.x = 0.2 if now else 1.0
		return
	sound("curtain", Vector3(0, 1.4, 0), -8.0, 1.2)
	create_tween().tween_property(_cloth, "scale:x", 0.2 if now else 1.0, 0.7).set_trans(Tween.TRANS_SINE)
