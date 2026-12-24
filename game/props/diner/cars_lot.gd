extends Prop
## The ground of the drive-in: painted lines and numbers, ruts, oil, and the humps that
## tip each car up at the screen. The paint is one mesh. The origin is on the middle of
## the front row, in space 3.
##
## The humps have slopes that wheels and feet can climb.

const ACROSS := 3.2
const BACK := 9.1
const LANES: Array[float] = [-4.6, 4.6, 12.9] # z of the middle of each lane.
const HUMP := -1.47 # Under the front wheels.
const PAINT := Color(0.86, 0.84, 0.74, 0.80)
const OIL := Color(0.055, 0.05, 0.05, 0.0)
const WORN := Color(0.19, 0.185, 0.18, 0.0)
const SQUARE := 39
const SOFT := 41

var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	_dice.seed = 1957
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(GarageMarks.material())
	for lane: float in LANES:
		_ruts(tool, lane)
	for row: int in 2:
		var z := row * BACK
		for column: int in 6: # Between the spaces, where the speaker posts stand.
			_mark(tool, SQUARE, PAINT, Vector3((column - 2.5) * ACROSS, 0, z + 0.1), 0.05, 2.5)
		for column: int in 5:
			var x := (column - 2) * ACROSS
			_mark(tool, row * 5 + column + 1 if row * 5 + column < 9 else 1, PAINT, Vector3(x - (0.21 if row * 5 + column == 9 else 0.0), 0, z + 3.35), 0.36, 0.42)
			if row * 5 + column == 9:
				_mark(tool, 0, PAINT, Vector3(x + 0.21, 0, z + 3.35), 0.36, 0.42)
			for side: float in [-0.80, 0.80]: # Where wheels have stood every night for ten years.
				_mark(tool, SOFT, WORN, Vector3(x + side, 0, z + 1.2), 0.17, 1.5)
			_mark(tool, 42 + _dice.randi() % 2, OIL, Vector3(x + _dice.randf_range(-0.2, 0.2), 0, z + _dice.randf_range(-0.9, -0.3)), 0.42, 0.42, _dice.randf() * TAU)
			_mark(tool, 44 + _dice.randi() % 2, OIL, Vector3(x + _dice.randf_range(-0.4, 0.4), 0, z + _dice.randf_range(0.6, 2.0)), 0.5, 0.5, _dice.randf() * TAU)
			_hump(Vector3(x, 0, z + HUMP))
	for i: int in 9:
		_mark(tool, 44, WORN, Vector3(_dice.randf_range(-8.0, 8.0), 0, LANES[i % 3] + _dice.randf_range(-1.0, 1.0)), 1.1, 1.0, _dice.randf() * TAU)
	var paint := part(tool.commit(), Vector3.ZERO)
	paint.name = "Paint"
	paint.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


## Two tracks along a lane, in overlapping lengths that wander a little.
func _ruts(tool: SurfaceTool, z: float) -> void:
	for side: float in [-0.8, 0.8]:
		for i: int in 5:
			_mark(tool, SOFT, WORN, Vector3(-6.4 + i * 3.2, 0, z + side + _dice.randf_range(-0.1, 0.1)), 1.9, 0.19)


func _mark(tool: SurfaceTool, cell: int, color: Color, middle: Vector3, wide: float, long: float, turn := 0.0) -> void:
	var facing := Basis(Vector3.UP, turn)
	GarageMarks.quad(tool, cell, color, middle + Vector3.UP * (0.004 + 0.0006 * (cell % 5)), facing * Vector3(wide, 0, 0), facing * Vector3(0, 0, -long))


## A low mound the width of a car, fading into the ground on every side.
func _hump(at: Vector3) -> void:
	const LONG: Array[Vector2] = [Vector2(-0.85, -0.004), Vector2(-0.55, 0.045), Vector2(-0.26, 0.094), Vector2(-0.18, 0.1), Vector2(0.18, 0.1), Vector2(0.26, 0.094), Vector2(0.55, 0.045), Vector2(0.85, -0.004)]
	const WIDE: Array[Vector2] = [Vector2(-1.42, 0.0), Vector2(-1.2, 0.72), Vector2(-1.08, 1.0), Vector2(1.08, 1.0), Vector2(1.2, 0.72), Vector2(1.42, 0.0)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := PackedVector3Array()
	for i: int in WIDE.size():
		for k: int in LONG.size():
			var y := lerpf(-0.004, LONG[k].y, WIDE[i].y)
			points.append(Vector3(WIDE[i].x, y, LONG[k].x))
	for i: int in WIDE.size() - 1:
		for k: int in LONG.size() - 1:
			for spot: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var point := points[(i + spot.x) * LONG.size() + k + spot.y]
				tool.set_uv(Vector2(point.x + at.x, point.z + at.z))
				tool.add_vertex(point)
	tool.generate_normals()
	tool.generate_tangents()
	tool.set_material(Blocks.material("diner_gravel"))
	part(tool.commit(), at).visibility_range_end = 40.0
	var shape := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	shape.shape = hull
	shape.position = at
	add_child(shape)
