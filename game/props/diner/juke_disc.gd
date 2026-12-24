class_name DinerJukeDisc
## The shape of a 45 facing +Z and -Z, with its big hole. Colors are in the points, so one material draws it.

const RADIUS := 0.0875
const HOLE := 0.018


## Without `fine`, it has a white label for a MultiMesh to tint. With it, rings of groove and no label.
static func mesh(paint: Material, sides: int, fine: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	if fine:
		for ring: Array in [[HOLE, 0.05, Color("1b1a1d")], [0.05, 0.061, Color("141316")], [0.061, 0.0625, Color("302e33")], [0.0625, 0.074, Color("141316")],
				[0.074, 0.0752, Color("302e33")], [0.0752, 0.084, Color("151417")], [0.084, RADIUS, Color("26242a")]]:
			_ring(tool, ring[0], ring[1], 0.001, ring[2], sides)
	else:
		_ring(tool, HOLE, 0.044, 0.0012, Color.WHITE, sides)
		_ring(tool, 0.044, RADIUS, 0.001, Color("17171a"), sides)
	tool.set_color(Color("17171a"))
	for i: int in sides: # The rim
		var a := Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / sides)
		var b := Vector3.RIGHT.rotated(Vector3.BACK, TAU * (i + 1) / sides)
		var deep := Vector3(0, 0, 0.001)
		for pair: Array in [[a, deep], [b, deep], [a, -deep], [b, deep], [b, -deep], [a, -deep]]:
			tool.set_normal(pair[0])
			tool.add_vertex((pair[0] as Vector3) * RADIUS + (pair[1] as Vector3))
	return tool.commit()


## The paper alone, `thick` above the middle on both sides.
static func label(radius: float, thick: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ring(tool, HOLE, radius, thick, Color.WHITE, 40)
	return tool.commit()


static func _ring(tool: SurfaceTool, inner: float, outer: float, thick: float, color: Color, sides: int) -> void:
	tool.set_color(color)
	for face: float in [-1.0, 1.0]:
		var lift := Vector3(0, 0, face * thick)
		tool.set_normal(Vector3(0, 0, face))
		for i: int in sides:
			var a := Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / sides)
			var b := Vector3.RIGHT.rotated(Vector3.BACK, TAU * (i + 1) / sides)
			var corners := [a * inner, a * outer, b * outer, a * inner, b * outer, b * inner]
			if face > 0.0:
				corners.reverse()
			for corner: Vector3 in corners:
				tool.add_vertex(corner + lift)
