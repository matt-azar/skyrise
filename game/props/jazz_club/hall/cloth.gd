class_name LullHallCloth
## Hanging velvet for the hall's drapes and the stage curtain: one sheet in folds, a meter
## wide, to be stretched along x. Sheets of the same height share a mesh.


## A sheet from x = 0 to 1, hanging from y = 0 down to -drop, seen from +Z, with a copper fringe.
static func sheet(drop: float, folds: int, deep: float) -> Mesh:
	return BarMesh.shared("jazz_hall_cloth %.2f %d %.3f" % [drop, folds, deep], func() -> Mesh:
		var mesh := ArrayMesh.new()
		for band: Array in [["jazz_hall_velvet_loose", 0.0, drop - 0.12], ["#c77a55 r0.45 m0.6", drop - 0.12, drop - 0.08], ["jazz_hall_velvet_loose", drop - 0.08, drop - 0.03], ["#a86646 r0.7 m0.3", drop - 0.03, drop]]:
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tool.set_material(Blocks.material(band[0]))
			var steps := folds * 6
			for i: int in steps:
				var corners: Array[Array] = []
				for pair: Array in [[i, band[1]], [i + 1, band[1]], [i, band[2]], [i, band[2]], [i + 1, band[1]], [i + 1, band[2]]]:
					corners.append(pair)
				for pair: Array in corners:
					var along := float(pair[0]) / steps
					var angle := along * folds * TAU
					var flare := 0.75 + 0.25 * float(pair[1]) / drop
					tool.set_normal(Vector3(sin(angle) * deep * folds * 5.0, 0, 1).normalized())
					tool.set_uv(Vector2(along, float(pair[1])))
					tool.add_vertex(Vector3(along, -float(pair[1]), cos(angle) * deep * flare))
			tool.commit(mesh)
		return mesh)
