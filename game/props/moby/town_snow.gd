class_name MobyTownSnow
extends Prop
## The snow on the wharf and in the lane: one uneven sheet that rises in the corners and dips under
## the planks where people have walked it away. Tracks are pressed into it, and flakes fall in the lane.
##
## After Elijah has been spoken to, somebody's tracks lead from the pump round the corner. They come
## only while nobody looks.

const CELL := 0.13
const DOG: Array[Vector2] = [Vector2(8.7, 2.45), Vector2(6.6, 2.75), Vector2(4.4, 2.6), Vector2(2.7, 3.0), Vector2(1.1, 3.2)]
const COW: Array[Vector2] = [Vector2(9.7, -14.2), Vector2(10.3, -12.0), Vector2(10.75, -10.2), Vector2(10.95, -7.6)]
const ELIJAH: Array[Vector2] = [Vector2(6.5, 2.2), Vector2(7.7, 2.35), Vector2(9.4, 2.5), Vector2(10.7, 1.7), Vector2(11.1, 0.2), Vector2(11.05, -1.9), Vector2(11.0, -4.4)]
const DOORS: Array[Vector3] = [Vector3(0, 1.3, 1.25), Vector3(-10.6, 1.3, 0.9), Vector3(-8.2, 4.3, 1.1), Vector3(12, -8, 0.85), Vector3(12, -0.8, 0.85), Vector3(8, -8.8, 0.95)]
const PRINT := "#7e8d9c r0.95"

var followed := false

var _rough := FastNoiseLite.new()
var _fine := FastNoiseLite.new()
var _tracks: MeshInstance3D


func _ready() -> void:
	_rough.seed = 5
	_rough.frequency = 0.55
	_fine.seed = 9
	_fine.frequency = 2.1
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("moby_snow"))
	_lay(tool, Rect2(-19.85, 1.36, 39.7, 3.0))
	_lay(tool, Rect2(10.2, -4.9, 1.74, 6.26))
	_lay(tool, Rect2(8.06, -14.88, 3.88, 9.98))
	part(tool.commit(), Vector3.ZERO).name = "Snow"
	var marks := BowlingAssembly.new()
	_walk(DOG, 0.24, func(at: Vector2, way: float, left: bool, i: int) -> void:
		var side := Vector2.from_angle(way + PI / 2.0) * (0.055 if left else -0.055)
		_paw(marks, at + side + Vector2.from_angle(way) * (0.05 if i % 4 < 2 else 0.0), way))
	_walk(COW, 0.42, func(at: Vector2, way: float, left: bool, _i: int) -> void:
		_cod(marks, at + Vector2.from_angle(way + PI / 2.0) * (0.16 if left else -0.16), way))
	part(marks.build(), Vector3.ZERO).visibility_range_end = 14.0
	var boots := BowlingAssembly.new()
	_walk(ELIJAH, 0.55, func(at: Vector2, way: float, left: bool, _i: int) -> void:
		_boot(boots, at + Vector2.from_angle(way + PI / 2.0) * (0.1 if left else -0.1), way))
	_tracks = part(boots.build(), Vector3.ZERO)
	_tracks.name = "Tracks"
	_tracks.visibility_range_end = 14.0
	_tracks.visible = false
	_flakes()
	Blocks.light_from_probes(self)
	remember()
	var timer := Timer.new()
	timer.wait_time = 1.5
	timer.autostart = true
	timer.timeout.connect(_follow)
	add_child(timer)


## How deep the snow is at a place in the plan. Below zero it is gone.
func deep(at: Vector2) -> float:
	var n := _rough.get_noise_2dv(at) * 0.5 + 0.5
	var f := _fine.get_noise_2dv(at)
	var wall := 9.0
	var open := 1.0
	if at.y > 1.3:
		wall = at.y - 1.38 if at.x < 8.0 or at.x > 12.0 else 9.0
		var edge := minf(minf(absf(at.x + 19.9), absf(19.9 - at.x)), (4.4 - at.y) * 1.5)
		wall = minf(wall, edge)
	else:
		wall = minf(11.95 - at.x, at.y + 14.9)
		if at.y < -4.9:
			wall = minf(wall, at.x - 8.05)
	for door: Vector3 in DOORS:
		open = minf(open, smoothstep(door.z * 0.55, door.z * 1.25, at.distance_to(Vector2(door.x, door.y))))
	var height := 0.2 * exp(-maxf(wall, 0.0) / 0.24) * (0.35 + n) * open
	height += (n - 0.62 + f * 0.16) * 0.045 - 0.006
	for path: Array[Vector2] in [DOG, COW]:
		var near := smoothstep(0.62, 0.2, _from(path, at) + f * 0.1)
		height = maxf(height, lerpf(height, 0.012 + n * 0.006, near))
	return height


func capture() -> Variant:
	return followed


func restore(state: Variant) -> void:
	followed = bool(state)
	_tracks.visible = followed


func _follow() -> void:
	var ship := Pequod.of(self)
	if followed or ship == null or not ship.memory.has("town_elijah"):
		return
	for at: Vector2 in ELIJAH:
		if ship.is_watched(to_global(Vector3(at.x, 0.05, at.y))):
			return
	followed = true
	_tracks.visible = true


func _lay(tool: SurfaceTool, on: Rect2) -> void:
	var count := Vector2i((on.size / CELL).ceil())
	var step := on.size / Vector2(count)
	var heights := PackedFloat32Array()
	for j: int in count.y + 1:
		for i: int in count.x + 1:
			heights.append(deep(on.position + step * Vector2(i, j)))
	var row := count.x + 1
	for j: int in count.y:
		for i: int in count.x:
			var a := j * row + i
			if maxf(maxf(heights[a], heights[a + 1]), maxf(heights[a + row], heights[a + row + 1])) < 0.0:
				continue
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var x := i + corner.x
				var z := j + corner.y
				var at := z * row + x
				var slope := Vector2(heights[z * row + mini(x + 1, count.x)] - heights[z * row + maxi(x - 1, 0)], heights[mini(z + 1, count.y) * row + x] - heights[maxi(z - 1, 0) * row + x]) / (step * 2.0)
				tool.set_normal(Vector3(-slope.x, 1, -slope.y).normalized())
				tool.add_vertex(Vector3(on.position.x + step.x * x, maxf(heights[at], -0.03), on.position.y + step.y * z))


func _from(path: Array[Vector2], at: Vector2) -> float:
	var best := 99.0
	for i: int in path.size() - 1:
		best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, path[i], path[i + 1])))
	return best


## Calls `step` with the place, the way in radians and which foot, all along a path.
func _walk(path: Array[Vector2], stride: float, step: Callable) -> void:
	var line := Curve2D.new()
	for i: int in path.size():
		var bend := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]) * 0.17
		line.add_point(path[i], -bend, bend)
	var count := int(line.get_baked_length() / stride)
	for i: int in count + 1:
		var at := line.sample_baked(i * stride)
		var way := (line.sample_baked(i * stride + 0.05) - line.sample_baked(maxf(i * stride - 0.05, 0.0))).angle()
		step.call(at, way, i % 2 == 0, i)


func _mark(to: BowlingAssembly, at: Vector2, size: Vector2, way: float) -> void:
	var high := maxf(deep(at), 0.0) + 0.004
	var made := Shapes.lathe(PackedVector2Array([Vector2(0.5, 0), Vector2(0.0, 0.05)]), Blocks.material(PRINT), 10, size)
	to.whole(made, Transform3D(Basis(Vector3.UP, -way), Vector3(at.x, high, at.y)))


func _paw(to: BowlingAssembly, at: Vector2, way: float) -> void:
	_mark(to, at, Vector2(0.036, 0.042), way)
	for i: int in 4:
		var angle := way + (i - 1.5) * 0.5
		_mark(to, at + Vector2.from_angle(angle) * 0.038, Vector2(0.02, 0.014), angle)


func _boot(to: BowlingAssembly, at: Vector2, way: float) -> void:
	_mark(to, at + Vector2.from_angle(way) * 0.05, Vector2(0.17, 0.1), way)
	_mark(to, at - Vector2.from_angle(way) * 0.09, Vector2(0.085, 0.075), way)


## A cow's foot, shod in a cod's head.
func _cod(to: BowlingAssembly, at: Vector2, way: float) -> void:
	_mark(to, at, Vector2(0.24, 0.17), way)
	_mark(to, at + Vector2.from_angle(way) * 0.12, Vector2(0.14, 0.11), way)
	for side: float in [-1.0, 1.0]:
		_mark(to, at + Vector2.from_angle(way) * 0.17 + Vector2.from_angle(way + PI / 2.0) * side * 0.03, Vector2(0.09, 0.035), way + side * 0.35)


func _flakes() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.013
	var look := ShaderMaterial.new()
	look.shader = preload("res://game/props/moby/town_flake.gdshader")
	quad.material = look
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = 260
	for i: int in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	many.custom_aabb = AABB(Vector3.ZERO, Vector3(4, 3.8, 10))
	var node := MultiMeshInstance3D.new()
	node.name = "Flakes"
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Vector3(8, 0, -15)
	node.visibility_range_end = 26.0
	add_child(node)
