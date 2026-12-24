class_name LullHallPrint
## The hall's small printed things, all on one sheet drawn by tools/jazz_club/hall.py.

const SHEET := 1024.0
const CELLS: Dictionary[String, Rect2] = {
	"dial": Rect2(768, 0, 256, 256), "matches": Rect2(0, 256, 256, 320), "dancing": Rect2(256, 256, 320, 480), "calisthenics": Rect2(576, 256, 320, 480),
	"wait": Rect2(0, 736, 512, 256), "lecture": Rect2(512, 736, 512, 256), "candy": Rect2(0, 576, 128, 128), "knob": Rect2(896, 256, 128, 128),
}


## Where a table's number, 1 to 12, or a print is on the sheet.
static func cell(id: String) -> Rect2:
	if id.is_valid_int():
		var i := id.to_int() - 1
		@warning_ignore("integer_division")
		return Rect2(i % 6 * 128, i / 6 * 128, 128, 128)
	return CELLS[id]


## A flat print facing +Z with its middle at the origin. `turned` places several in one mesh.
static func sheet(id: String, size: Vector2, turned: Array[Transform3D] = [Transform3D.IDENTITY], round_one := false) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("jazz_hall_print"))
	var where := Rect2(LullHallPrint.cell(id).position / SHEET, LullHallPrint.cell(id).size / SHEET)
	for turn: Transform3D in turned:
		var ring: Array[Vector2] = [Vector2(-0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, -0.5)]
		if round_one:
			ring.clear()
			for i: int in 20:
				ring.append(Vector2(-sin(TAU * i / 20.0), cos(TAU * i / 20.0)) * -0.49)
			ring.reverse()
		for i: int in range(1, ring.size() - 1):
			for point: Vector2 in [ring[0], ring[i], ring[i + 1]]:
				tool.set_normal(turn.basis.z.normalized())
				tool.set_uv(where.position + Vector2(point.x + 0.5, 0.5 - point.y) * where.size)
				tool.add_vertex(turn * Vector3(point.x * size.x, point.y * size.y, 0))
	return tool.commit()
