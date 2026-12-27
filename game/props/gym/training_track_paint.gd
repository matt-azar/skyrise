class_name GymTrackPaint
## The rubber of the banked corners and the paint on the running track, each one
## mesh that follows GymTrackPath.

const ABOVE := 0.006
const WHITE := Color("f1ece0")
const YELLOW := Color("f2b632")
const INK := Color("1c2b4a")

static var _places: Dictionary = {}


## All four corners, for looking at and for standing on.
static func banking() -> ArrayMesh:
	const STEPS := 14
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("gym_track"))
	for corner: Vector2 in GymTrackPath.CORNERS:
		var way := corner.sign()
		for i: int in STEPS:
			for j: int in STEPS:
				var cell := PackedVector3Array()
				for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var spot := corner + Vector2(i + step.x, j + step.y) * way * (1.655 / STEPS)
					cell.append(Vector3(spot.x, GymTrackPath.bank(spot), spot.y))
				if cell[0].y + cell[1].y + cell[2].y + cell[3].y < 0.002:
					continue
				for index: int in ([0, 1, 2, 0, 2, 3] if way.x * way.y > 0.0 else [0, 2, 1, 0, 3, 2]):
					tool.set_normal(_normal(cell[index]))
					tool.add_vertex(cell[index] + Vector3.UP * 0.001)
	return tool.commit()


static func paint() -> ArrayMesh:
	if _places.is_empty():
		_places = Building.read_json("res://data/gym/training.json").paint
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lap := GymTrackPath.LAP
	for out: float in [0.09, GymTrackPath.LANE, 1.56]: # The lanes.
		_stroke(tool, 0.0, lap, out - 0.025, out + 0.025, WHITE)
	for corner: float in GymTrackPath.STARTS: # Bright corners, with arrowheads pointing round them.
		_stroke(tool, corner - 0.9, corner + GymTrackPath.CORNER + 0.9, 0.0, 0.05, YELLOW)
		for i: int in 5:
			var along := corner - 1.3 + i * 0.8
			var mark := roundf(along / 10.0) * 10.0
			if along > mark - 0.5 and along < mark + 0.5: # Past a distance painted there, not over it.
				along = mark + 0.65
			_chevron(tool, along, YELLOW)
	for i: int in 2: # Two rows of squares across the start.
		for j: int in 10:
			var from := 0.115 + j * 0.142
			_stroke(tool, -0.15 + i * 0.15, i * 0.15, from, from + 0.142, WHITE if (i + j) % 2 == 0 else INK)
	_stencil(tool, "start", -0.95, 0.83, 1.25, WHITE)
	for lane: int in 2:
		for along: float in [0.75, GymTrackPath.STARTS[1] + GymTrackPath.CORNER + 1.2]:
			_stencil(tool, "lane_%d" % (lane + 1), along, 0.45 + lane * 0.75, 0.2, WHITE)
	for meters: int in range(10, 131, 10):
		_stroke(tool, meters - 0.025, meters + 0.025, GymTrackPath.LANE + 0.04, 1.54, YELLOW)
		_stencil(tool, str(meters), meters + 0.34, 1.19, 0.3 if meters < 100 else 0.42, YELLOW)
	for along: float in [27.0, 93.5]: # The long straights.
		_stencil(tool, "lapwing", along + 6.0, 0.45, 0.62, WHITE, 4.2)
		_stencil(tool, "bird", along + 9.2, 0.45, 0.6, WHITE)
		_stencil(tool, "club", along + 12.4, 0.45, 0.62, WHITE, 5.0)
	for along: float in [2.1, 47.0, 114.0]:
		_stencil(tool, "arrow", along, 0.45, 0.26, WHITE, 1.6)
	var skin := ShaderMaterial.new()
	skin.shader = load("res://game/props/gym/training_paint.gdshader") as Shader
	skin.set_shader_parameter(&"stencil", load("res://art/textures/gym_training/track_paint.png"))
	tool.set_material(skin)
	return tool.commit()


## A stripe between two distances and two places across.
static func _stroke(tool: SurfaceTool, from: float, to: float, near: float, far: float, color: Color) -> void:
	var patch: Array = _places.solid
	_patch(tool, from, to, near, far, color, Rect2(patch[0] + patch[2] * 0.4, patch[1] + patch[3] * 0.4, 0.002, 0.002))


## One stencil, read by somebody running, `wide` across the lane. `stretch` makes it longer.
static func _stencil(tool: SurfaceTool, id: String, along: float, out: float, wide: float, color: Color, stretch := 1.0) -> void:
	var patch: Array = _places[id]
	var long: float = wide * patch[3] / patch[2] * stretch
	_patch(tool, along - long / 2.0, along + long / 2.0, out - wide / 2.0, out + wide / 2.0, color, Rect2(patch[0], patch[1], patch[2], patch[3]))


static func _patch(tool: SurfaceTool, from: float, to: float, near: float, far: float, color: Color, uv: Rect2) -> void:
	var stops: Array[float] = [from] # Long on the straights, short round the corners.
	var now := from
	while now < to - 0.001:
		var step := 6.0
		var here := fposmod(now, GymTrackPath.LAP)
		for corner: float in GymTrackPath.STARTS:
			if here >= corner - 0.001 and here < corner + GymTrackPath.CORNER - 0.001:
				step = GymTrackPath.CORNER / 9.0
			elif here < corner:
				step = minf(step, corner - here)
		now = minf(now + maxf(step, 0.01), to)
		stops.append(now)
	var rows := maxi(1, ceili((far - near) / 0.25))
	for i: int in stops.size() - 1:
		for j: int in rows:
			var corners: Array[Vector3] = []
			var places: Array[Vector2] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
				var out := lerpf(near, far, float(j + step.y) / rows)
				corners.append(GymTrackPath.at(stops[i + step.x], out) + Vector3.UP * ABOVE)
				# The runner's right is toward the wall.
				places.append(uv.position + uv.size * Vector2(inverse_lerp(near, far, out), 1.0 - inverse_lerp(from, to, stops[i + step.x])))
			for index: int in [0, 2, 1, 0, 3, 2]:
				tool.set_color(color)
				tool.set_uv(places[index])
				tool.set_normal(_normal(corners[index]))
				tool.add_vertex(corners[index])


## An arrowhead, cut small enough to follow the banking. In one piece it sinks into it.
static func _chevron(tool: SurfaceTool, along: float, color: Color) -> void:
	const PIECES := Vector2i(6, 3) # Along an arm, and across it.
	var patch: Array = _places.solid
	var paint_at := Vector2(patch[0] + patch[2] / 2.0, patch[1] + patch[3] / 2.0)
	for side: int in 2:
		var middle := 1.19
		var edge := middle + (0.27 if side == 1 else -0.27)
		for i: int in PIECES.x:
			for j: int in PIECES.y:
				var points: Array[Vector3] = []
				for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var share := float(i + step.x) / PIECES.x
					var ahead := along + 0.26 * share + 0.16 * (j + step.y) / PIECES.y
					points.append(GymTrackPath.at(ahead, lerpf(edge, middle, share)) + Vector3.UP * ABOVE)
				for index: int in ([0, 1, 2, 0, 2, 3] if side == 1 else [0, 2, 1, 0, 3, 2]):
					tool.set_color(color)
					tool.set_uv(paint_at)
					tool.set_normal(_normal(points[index]))
					tool.add_vertex(points[index])


static func _normal(at: Vector3) -> Vector3:
	var spot := Vector2(at.x, at.z)
	var x := GymTrackPath.bank(spot + Vector2(0.02, 0)) - GymTrackPath.bank(spot - Vector2(0.02, 0))
	var z := GymTrackPath.bank(spot + Vector2(0, 0.02)) - GymTrackPath.bank(spot - Vector2(0, 0.02))
	return Vector3(-x, 0.04, -z).normalized()
