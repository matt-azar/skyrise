class_name ArmShapes
## The mesh for soft_arm.gdshader: arms laid out straight, for it to bend.

const JOINTS := 9
const LONG := 0.95
const RINGS := 26
const SIDES := 9
const CUPS := 26


static func radius(along: float) -> float:
	return 0.046 * pow(1.0 - along, 1.2) + 0.0035


static func build(arms: int, web: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for arm: int in arms:
		_skin(tool, arm)
		_cups(tool, arm)
		if web:
			_web(tool, arm)
	return tool.commit()


static func _skin(tool: SurfaceTool, arm: int) -> void:
	for i: int in RINGS:
		for side: int in SIDES:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var along := float(i + step.y) / RINGS
				var turn := TAU * (side + step.x) / SIDES
				var out := Vector3(sin(turn), cos(turn), 0)
				var at := out * (radius(along) if along < 1.0 else 0.0)
				at.y = maxf(at.y, -radius(along) * 0.72) # Flat where the suckers are.
				_add(tool, at, out, Vector2(arm + 0.5, along), Vector2(0, 0))


## Two rows of suckers, smaller toward the tip.
static func _cups(tool: SurfaceTool, arm: int) -> void:
	for i: int in CUPS:
		var along := 1.0 - pow(1.0 - (i + 0.5) / CUPS * 0.93, 1.25)
		var thick := radius(along)
		var wide := thick * 0.36
		for row: float in [-1.0, 1.0]:
			var middle := Vector3(row * thick * 0.44, -thick * 0.68, row * wide * 0.5)
			for side: int in 6:
				var a := TAU * side / 6.0
				var b := TAU * (side + 1) / 6.0
				var way_a := Vector3(sin(a), 0, cos(a))
				var way_b := Vector3(sin(b), 0, cos(b))
				var drop := Vector3(0, -wide * 0.75, 0)
				var uv := Vector2(arm + 0.5, along)
				var low_a := middle + way_a * wide * 0.7
				var low_b := middle + way_b * wide * 0.7
				var rim_a := middle + way_a * wide + drop
				var rim_b := middle + way_b * wide + drop
				for corner: Array in [[low_a, way_a, 0.9], [low_b, way_b, 0.9], [rim_b, way_b, 1.0], [low_a, way_a, 0.9], [rim_b, way_b, 1.0], [rim_a, way_a, 1.0]]:
					_add(tool, corner[0], corner[1], uv, Vector2(corner[2], 1))
				for corner: Array in [[rim_a, Vector3.DOWN, 1.0], [rim_b, Vector3.DOWN, 1.0], [middle + drop * 0.35, Vector3.DOWN, 0.0]]:
					_add(tool, corner[0], corner[1], uv, Vector2(corner[2], 1))


static func _web(tool: SurfaceTool, arm: int) -> void:
	const ACROSS := 6
	const OUT := 7
	for i: int in OUT:
		for side: int in ACROSS:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				_add(tool, Vector3.ZERO, Vector3.UP, Vector2(arm + 0.5, 0.42 * (i + step.y) / OUT), Vector2(float(side + step.x) / ACROSS, 2))


static func _add(tool: SurfaceTool, at: Vector3, normal: Vector3, uv: Vector2, uv2: Vector2) -> void:
	tool.set_normal(normal)
	tool.set_uv(uv)
	tool.set_uv2(uv2)
	tool.add_vertex(at)
