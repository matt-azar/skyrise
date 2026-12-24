class_name JellyShapes
## Meshes for soft_jelly.gdshader. A bell is 1 wide from its middle.
## UV is around and along; UV2 is the part and a number for each strand.

const SIDES := 32


static func build(kind: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		0:
			_bell(tool, func(a: float) -> Vector2: return Vector2(sin(a), 0.62 * cos(a) - 0.08), 1.72, 9)
			for i: int in 4:
				_arm(tool, i, 4, 0.16, 1.35, 0.2, 20)
			for i: int in 40:
				_strand(tool, i, 40, 0.97, 0.42, 0.008, 5)
		1:
			_bell(tool, func(a: float) -> Vector2: return Vector2(sin(a), 0.9 * cos(a) - 0.1), 1.7, 10)
			for i: int in 4:
				_arm(tool, i, 4, 0.13, 4.6, 0.24, 30)
			for i: int in 20:
				_strand(tool, i, 20, 0.95, 5.0, 0.018, 12)
		_:
			# An egg with two lobes.
			_bell(tool, func(a: float) -> Vector2: return Vector2(0.72 * sin(a) * (1.0 + 0.25 * sin(a * 0.5)), 1.05 * cos(a)), 2.75, 14)
			for i: int in 2:
				_arm(tool, i, 2, 0.45, 0.75, 0.3, 8)
	return tool.commit()


static func _bell(tool: SurfaceTool, outline: Callable, last: float, rings: int) -> void:
	var points: Array[Vector2] = []
	for i: int in rings + 1:
		points.append(outline.call(last * i / rings))
	for i: int in rings:
		for side: int in SIDES:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var ring := i + step.y
				var turn := TAU * (side + step.x) / SIDES
				var along := points[mini(ring + 1, rings)] - points[maxi(ring - 1, 0)]
				var out := Vector2(-along.y, along.x).normalized()
				tool.set_normal(Vector3(cos(turn) * out.x, out.y, sin(turn) * out.x) if ring > 0 else Vector3.UP)
				tool.set_uv(Vector2(float(side + step.x) / SIDES, float(ring) / rings))
				tool.set_uv2(Vector2.ZERO)
				tool.add_vertex(Vector3(cos(turn) * points[ring].x, points[ring].y, sin(turn) * points[ring].x))


## A frilled ribbon from under the bell.
static func _arm(tool: SurfaceTool, number: int, of: int, out: float, long: float, wide: float, steps: int) -> void:
	var turn := TAU * (number + 0.5) / of
	var way := Vector3(cos(turn), 0, sin(turn))
	var across := Vector3(-way.z, 0, way.x)
	for i: int in steps:
		for half: int in 2:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var v := float(i + step.y) / steps
				var u := (half + step.x) / 2.0
				var width := wide * (1.0 - v * 0.75) * minf(0.4 + v * 5.0, 1.0)
				tool.set_normal(way)
				tool.set_uv(Vector2(u, v))
				tool.set_uv2(Vector2(1, float(number) / of))
				tool.add_vertex(way * out * (1.0 + v * 0.6) + across * (u - 0.5) * width * 2.0 + Vector3.UP * (0.12 - v * long))


static func _strand(tool: SurfaceTool, number: int, of: int, out: float, long: float, wide: float, steps: int) -> void:
	var turn := TAU * (number + 0.25) / of
	var way := Vector3(cos(turn), 0, sin(turn))
	var across := Vector3(-way.z, 0, way.x).rotated(Vector3.UP, number * 1.1)
	var reach := long * (0.75 + 0.25 * sin(number * 2.4))
	for i: int in steps:
		for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var v := float(i + step.y) / steps
			tool.set_normal(way)
			tool.set_uv(Vector2(step.x, v))
			tool.set_uv2(Vector2(2, fmod(number * 0.618, 1.0)))
			tool.add_vertex(way * out + across * (step.x - 0.5) * wide * 2.0 * (1.0 - v * 0.5) + Vector3.UP * (-0.14 - v * reach))
