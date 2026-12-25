class_name LullBackCloth
## Cloth that hangs in folds: gowns, jackets, curtains and towels.


## An outline of [radius, height], spun like a vase but with folds that deepen toward the hem.
## `folds` go round it, as deep as `depth` of its radius at the bottom.
static func skirt(outline: Array[Vector2], stretch: Vector2, folds: int, depth: float, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := maxi(folds * 5, 20)
	var top := outline[outline.size() - 1].y
	var low := outline[0].y
	for i: int in outline.size():
		var down := (top - outline[i].y) / (top - low)
		for j: int in sides + 1:
			var angle := TAU * j / sides
			var wide := outline[i].x * (1.0 + depth * down * down * cos(angle * folds + sin(angle * 2.0) * 0.8))
			tool.set_smooth_group(0)
			tool.add_vertex(Vector3(sin(angle) * wide * stretch.x, outline[i].y, cos(angle) * wide * stretch.y))
	return _finish(tool, outline.size(), sides + 1, material, true)


## A curtain 1 m wide to be scaled across, hanging down from y 0, centered on x 0 and z 0.
static func drape(drop: float, folds: int, depth: float, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := folds * 8
	for i: int in 5:
		for j: int in sides + 1:
			var x := float(j) / sides
			var deep := cos(x * TAU * folds) * depth * (0.55 + 0.12 * i) + sin(x * 9.0 + i) * depth * 0.18
			tool.set_smooth_group(0)
			tool.add_vertex(Vector3(x - 0.5, -drop * i / 4.0, deep))
	return _finish(tool, 5, sides + 1, material, false)


static func _finish(tool: SurfaceTool, rows: int, across: int, material: Material, up: bool) -> ArrayMesh:
	for i: int in rows - 1:
		for j: int in across - 1:
			var a := i * across + j
			var b := a + across
			for corner: int in ([a, b, a + 1, a + 1, b, b + 1] if up else [a, a + 1, b, a + 1, b + 1, b]):
				tool.add_index(corner)
	tool.generate_normals()
	var soft := material.duplicate() as BaseMaterial3D
	soft.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(soft)
	return tool.commit()
