extends Prop
## A fringed umbrella with a crank on its pole.

@export var stripe := "#c8452f"

var open := true

var _top: Node3D
var _crank: Node3D


func _ready() -> void:
	_top = pivot(Vector3(0, 2.38, 0))
	var tools: Array[SurfaceTool] = []
	for paint: String in [stripe + " r0.85", "#ecdcb6 r0.85"]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var cloth := Blocks.paint(paint).duplicate() as StandardMaterial3D
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		tool.set_material(cloth)
		tools.append(tool)
	for i: int in 12:
		var tool := tools[i % 2]
		var a := Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0))
		var b := Vector3(cos(TAU * (i + 1) / 12.0), 0, sin(TAU * (i + 1) / 12.0))
		var low := Vector3.DOWN * 0.36
		var fringe := Vector3.DOWN * 0.13
		var middle := (a + b) / 2.0
		_face(tool, [Vector3.ZERO, a * 1.15 + low, b * 1.15 + low])
		_face(tool, [a * 1.15 + low, a * 1.16 + low + fringe * 0.6, b * 1.15 + low])
		_face(tool, [b * 1.15 + low, a * 1.16 + low + fringe * 0.6, b * 1.16 + low + fringe * 0.6])
		_face(tool, [a * 1.16 + low + fringe * 0.6, middle * 1.16 + low + fringe, b * 1.16 + low + fringe * 0.6])
	for tool: SurfaceTool in tools:
		part(tool.commit(), Vector3.ZERO, _top)
	ball(0.035, Vector3(0, 2.42, 0), "pent_brass")
	_crank = pivot(Vector3(0.03, 1.25, 0))
	rounded(Vector3(0.05, 0.08, 0.06), 0.01, Vector3(-0.01, 0, 0), "pent_brass", _crank)
	tube([Vector3(0.015, 0, 0), Vector3(0.05, 0, 0), Vector3(0.05, 0.08, 0), Vector3(0.1, 0.08, 0)] as Array[Vector3], 0.007, "chrome", _crank)
	handle("Turn the crank", Vector3(0.24, 0.3, 0.24), Vector3(0.0, 1.25, 0), _on_used)
	remember()


static func _face(tool: SurfaceTool, corners: Array[Vector3]) -> void:
	var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	for corner: Vector3 in corners:
		tool.set_normal(normal if normal.y >= -0.1 else -normal)
		tool.add_vertex(corner)


func _on_used(_player: Player) -> void:
	open = not open
	sound("casino_pool_ratchet", Vector3(0, 1.25, 0), -8.0)
	var tween := create_tween().set_parallel()
	tween.tween_property(_top, "scale", _size(), 1.1).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_crank, "rotation:x", _crank.rotation.x + TAU * 2.0, 1.1)


func _size() -> Vector3:
	return Vector3.ONE if open else Vector3(0.13, 2.6, 0.13)


func capture() -> Dictionary:
	return {"open": open}


func restore(state: Dictionary) -> void:
	open = bool(state.get("open", open))
	_top.scale = _size()
