class_name SchoolPlane
## A folded sheet with its nose toward -Z.

const LONG := 0.13
const SPAN := 0.075

static var _made: ArrayMesh


static func mesh() -> ArrayMesh:
	if _made != null:
		return _made
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("f1ecdf")
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.roughness = 0.9
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paper)
	var nose := Vector3(0, 0, -LONG)
	var tail := Vector3(0, 0, LONG * 0.8)
	var keel := Vector3(0, -0.026, LONG * 0.8)
	for side: float in [-1.0, 1.0]:
		var tip := Vector3(side * SPAN, 0.014, LONG * 0.8)
		for face: Array in [[nose, tip, tail], [nose, tail, keel]]:
			var normal: Vector3 = ((face[1] as Vector3) - face[0]).cross((face[2] as Vector3) - face[0]).normalized()
			for corner: Vector3 in face:
				tool.set_normal(normal if normal.y > 0.0 or absf(normal.y) < 0.2 else -normal)
				tool.add_vertex(corner)
	_made = tool.commit()
	return _made
