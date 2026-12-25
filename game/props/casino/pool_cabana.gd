extends Prop
## The curtains of a cabana. They draw across its open side, -Z.

var drawn := false

var _sides: Array[Node3D] = []


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var hung := pivot(Vector3(side * 1.4, 0, -1.02))
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in 28:
			var strip: Array[Vector3] = []
			for k: int in 2:
				var share := (i + k) / 28.0
				strip.append(Vector3(-side * share * 1.4, 0, sin(share * 44.0) * 0.035))
			var up := Vector3.UP * 2.0
			var normal := (strip[1] - strip[0]).cross(up).normalized()
			for corner: Vector3 in [strip[0], strip[1], strip[1] + up, strip[0], strip[1] + up, strip[0] + up]:
				tool.set_normal(normal)
				tool.add_vertex(corner)
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = Color("ecdcb6")
		cloth.roughness = 0.9
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		tool.set_material(cloth)
		part(tool.commit(), Vector3(0, 0.06, 0), hung)
		_sides.append(hung)
		handle("Draw the curtains", Vector3(0.36, 1.9, 0.3), Vector3(side * 1.28, 1.05, -1.02), _on_used)
	remember()
	_show()


func _show() -> void:
	for hung: Node3D in _sides:
		hung.scale.x = 1.0 if drawn else 0.15


func _on_used(_player: Player) -> void:
	drawn = not drawn
	sound("curtain", Vector3(0, 1.4, -1.0), -8.0)
	var tween := create_tween().set_parallel()
	for hung: Node3D in _sides:
		tween.tween_property(hung, "scale:x", 1.0 if drawn else 0.15, 0.9).set_trans(Tween.TRANS_SINE)


func capture() -> Dictionary:
	return {"drawn": drawn}


func restore(state: Dictionary) -> void:
	drawn = bool(state.get("drawn", drawn))
	_show()
