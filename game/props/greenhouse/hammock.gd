extends "res://game/props/greenhouse/swing.gd"
## A striped hammock between two iron posts. It rocks from side to side.

const HALF := 1.28 # From the middle to a hook.
const CLOTH := 0.92 # From the middle to where the cloth ends.
const DIP := 0.62


func _ready() -> void:
	hook = Vector3(0, 1.08, 0)
	full_swing = deg_to_rad(5.0)
	super()


func _build() -> void:
	part(_cloth(), Vector3.ZERO, _hung)
	var ropes: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		for i: int in 7:
			var across := (i / 6.0 - 0.5) * 2.0
			ropes.append([Ironwork.rod(Vector3(side * HALF, 0, 0), _point(side, across), 0.004, "#cfc4a0 r0.95", 5), Vector3.ZERO])
		ropes.append([Ironwork.rod(_point(side, -1.0), _point(side, 1.0), 0.013, "#7b5637 r0.6"), Vector3.ZERO])
	ropes.append([Ironwork.box(Vector3(0.24, 0.1, 0.42), 0.045, "#3f6b5c r0.95"), Transform3D(Basis(Vector3.BACK, -0.62), _point(-0.76, 0.0) + Vector3(0.02, 0.07, 0))])
	part(Ironwork.join(ropes, "hammock"), Vector3.ZERO, _hung)


## A point on the cloth. Both values run from -1 to 1.
static func _point(along: float, across: float) -> Vector3:
	var sag := DIP * (1.0 - 0.72 * along * along)
	var cup := 0.16 * across * across * (1.0 - 0.75 * absf(along))
	return Vector3(along * CLOTH, -sag + cup, across * lerpf(0.42, 0.36, absf(along)))


static func _cloth() -> ArrayMesh:
	const ALONG := 16
	const ACROSS := 14
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.95
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paint)
	for j: int in ACROSS:
		tool.set_smooth_group(0)
		tool.set_color(Color("d9d2b9") if j % 2 == 0 else (Color("3f6b5c") if j % 4 == 1 else Color("a9583a")))
		for i: int in ALONG:
			var corners: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				corners.append(_point((i + step.x) * 2.0 / ALONG - 1.0, (j + step.y) * 2.0 / ACROSS - 1.0))
			for corner: Vector3 in corners:
				tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()
