extends "res://game/props/tap.gd"
## The basin by the touch pool, with a towel on a ring.

var _towel: Node3D


func _init() -> void:
	spout = Vector3(0, 1.0, 0.06)
	fall = 0.24


func _ready() -> void:
	super()
	var arm := pivot(Vector3(0.47, 1.16, -0.2))
	var ring: Array[Vector3] = []
	for i: int in 25:
		ring.append(Vector3(sin(TAU * i / 24.0) * 0.085, cos(TAU * i / 24.0) * 0.085 - 0.085, 0.05))
	tube(ring, 0.006, "aq_brass", arm)
	tube([Vector3(0, 0.0, -0.04), Vector3(0, 0.0, 0.05)], 0.009, "aq_brass", arm)
	lathe([Vector2(0.03, 0), Vector2(0.03, 0.006), Vector2(0.012, 0.014)], Vector3(0, 0, -0.045), "aq_brass", arm).rotation.x = PI / 2.0
	_towel = pivot(Vector3(0, -0.165, 0.05), arm)
	part(_cloth(), Vector3.ZERO, _towel)
	handle("Dry your hands", Vector3(0.24, 0.5, 0.16), Vector3(0, -0.16, 0.05), func(_player: Player) -> void:
		sound("page", Vector3(0.47, 1.0, -0.1), -12.0, 0.55)
		var swing := create_tween().set_trans(Tween.TRANS_SINE)
		swing.tween_property(_towel, "rotation:z", 0.12, 0.18)
		swing.tween_property(_towel, "rotation:z", -0.08, 0.3)
		swing.tween_property(_towel, "rotation:z", 0.0, 0.4)
		for pool: Node in get_tree().root.find_children("*", "PoolTouch", true, false):
			(pool as PoolTouch).dry_off(), arm)


## A towel pulled through a ring: gathered at the top, folded below, front and back.
func _cloth() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.roughness = 0.95
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(cloth)
	const ACROSS := 28
	const DOWN := 14
	for side: float in [1.0, -1.0]:
		for j: int in DOWN + 1:
			for i: int in ACROSS + 1:
				var v := float(j) / DOWN
				var u := float(i) / ACROSS * 2.0 - 1.0
				var wide := lerpf(0.055, 0.105, smoothstep(0.0, 0.45, v))
				var fold := sin(u * 9.0 + side) * lerpf(0.011, 0.007, v) + sin(u * 17.0) * 0.003
				var y := -v * (0.36 if side > 0.0 else 0.31) + 0.008 * (1.0 - u * u)
				tool.set_uv(Vector2(u, v))
				var stripe := 1.0 if absf(v - 0.8) > 0.035 and absf(v - 0.9) > 0.012 else 0.0
				var shade := 0.82 + 0.18 * sin(u * 9.0 + side)
				tool.set_color((Color("e9e6da") if stripe > 0.5 else Color("2f7f72")) * shade)
				tool.add_vertex(Vector3(u * wide, y, side * lerpf(0.004, 0.02, minf(v * 4.0, 1.0)) + fold))
	for sheet: int in 2:
		var first := sheet * (DOWN + 1) * (ACROSS + 1)
		for j: int in DOWN:
			for i: int in ACROSS:
				var a := first + j * (ACROSS + 1) + i
				for k: int in [a, a + 1, a + ACROSS + 1, a + 1, a + ACROSS + 2, a + ACROSS + 1]:
					tool.add_index(k)
	tool.generate_normals()
	return tool.commit()
