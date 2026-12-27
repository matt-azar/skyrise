class_name FinaleClod
## A lump of earth, about 1 from its middle to its edge. The points' red is how open each place is.


static func make(around: int, high: int) -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = around
	ball.rings = high
	var surface := Shapes.arrays_of(ball)
	var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var lumps := FastNoiseLite.new()
	lumps.frequency = 0.7
	lumps.fractal_octaves = 2
	var rough := FastNoiseLite.new()
	rough.seed = 3
	rough.frequency = 2.4
	rough.fractal_octaves = 4
	rough.fractal_gain = 0.6
	var crumbs := FastNoiseLite.new()
	crumbs.noise_type = FastNoiseLite.TYPE_CELLULAR
	crumbs.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	crumbs.frequency = 1.7
	crumbs.fractal_type = FastNoiseLite.FRACTAL_NONE
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for at: Vector3 in points:
		var broad := lumps.get_noise_3dv(at)
		var fine := rough.get_noise_3dv(at)
		var bent := at + Vector3(fine, broad, -fine) * 0.25
		var crack := 1.0 - smoothstep(0.0, 0.16, crumbs.get_noise_3dv(bent) + 1.0) # Where one crumb meets the next.
		var open := clampf(0.78 + fine * 0.75 - crack * 0.45, 0.12, 1.0)
		tool.set_color(Color(open, open, open))
		tool.add_vertex(at * (1.0 + broad * 0.45 + fine * 0.17 - crack * 0.06))
	for i: int in surface[Mesh.ARRAY_INDEX] as PackedInt32Array:
		tool.add_index(i)
	tool.generate_normals()
	return tool.commit()
