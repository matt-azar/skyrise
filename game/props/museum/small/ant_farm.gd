extends Prop
## An ant colony between two panes of glass. The ants walk the tunnels painted
## behind them, and hurry when someone taps.

const SIZE := Vector2(1.3, 0.9)
const LOW := 0.82
const ANTS := 80
const CALM := 0.045
const NEAR := 7.0
const NODES: Array[Vector2] = [
	Vector2(0.18, 0.1), Vector2(0.52, 0.1), Vector2(0.82, 0.1), Vector2(0.2, 0.27), Vector2(0.12, 0.42), Vector2(0.33, 0.38),
	Vector2(0.5, 0.3), Vector2(0.62, 0.45), Vector2(0.82, 0.34), Vector2(0.9, 0.52), Vector2(0.24, 0.6), Vector2(0.42, 0.62),
	Vector2(0.1, 0.78), Vector2(0.32, 0.82), Vector2(0.56, 0.78), Vector2(0.72, 0.66), Vector2(0.88, 0.76), Vector2(0.7, 0.88),
]
const TUNNELS: Array[Vector2i] = [
	Vector2i(0, 3), Vector2i(3, 4), Vector2i(3, 5), Vector2i(5, 6), Vector2i(1, 6), Vector2i(6, 7), Vector2i(7, 8), Vector2i(2, 8),
	Vector2i(8, 9), Vector2i(5, 10), Vector2i(10, 12), Vector2i(10, 13), Vector2i(5, 11), Vector2i(11, 14), Vector2i(7, 15),
	Vector2i(15, 16), Vector2i(9, 16), Vector2i(14, 17), Vector2i(11, 13),
]

var fright := 0.0

var _tunnel := PackedInt32Array()
var _part := PackedFloat32Array()
var _way := PackedFloat32Array()
var _pace := PackedFloat32Array()
var _rest := PackedFloat32Array()
var _many := MultiMesh.new()
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.seed = 6
	var soil := QuadMesh.new()
	soil.size = SIZE
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/museum_small_ants.webp") as Texture2D
	paint.roughness = 0.95
	soil.material = paint
	part(soil, Vector3(0, LOW + SIZE.y / 2.0, 0.0))
	var tool := MuseumInsects.pen(MuseumInsects.body_material())
	var brown := Color("b8622c")
	MuseumInsects.add_blob(tool, Transform3D(Basis.IDENTITY, Vector3(0, -0.0052, 0)), Vector3(0.0052, 0.0074, 0.005), brown.darkened(0.25), 6, 4)
	MuseumInsects.add_blob(tool, Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), Vector3(0.0028, 0.006, 0.003), brown, 5, 4)
	MuseumInsects.add_blob(tool, Transform3D(Basis.IDENTITY, Vector3(0, 0.005, 0)), Vector3(0.0044, 0.0044, 0.004), brown, 6, 4)
	for side: float in [-1.0, 1.0]:
		MuseumInsects.add_line(tool, Vector3(side * 0.001, 0.007, 0), Vector3(side * 0.0035, 0.0115, 0), 0.0003, brown)
		for leg: int in 3:
			MuseumInsects.add_line(tool, Vector3(0, 0.0015 - leg * 0.0012, 0), Vector3(side * 0.006, 0.005 - leg * 0.0045, 0), 0.00035, brown)
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.mesh = tool.commit()
	_many.instance_count = ANTS
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = _many
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	shown.custom_aabb = AABB(Vector3(-0.7, LOW, -0.05), Vector3(1.4, SIZE.y, 0.1))
	add_child(shown)
	for i: int in ANTS:
		_tunnel.append(_random.randi() % TUNNELS.size())
		_part.append(_random.randf())
		_way.append(1.0 if _random.randf() < 0.5 else -1.0)
		_pace.append(_random.randf_range(0.6, 1.4))
		_rest.append(0.0)
	lamp(Vector3(0, LOW + SIZE.y - 0.03, 0.12), Color("ffe0b0"), 0.7, 1.5)
	handle("Tap the glass", Vector3(SIZE.x, SIZE.y, 0.06), Vector3(0, LOW + SIZE.y / 2.0, 0.05), _tap)
	_walk(0.0)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_squared_to(global_position) < NEAR * NEAR:
		_walk(minf(delta, 0.1))


func _tap(_player: Player) -> void:
	sound("museum_small_tap", Vector3(0, LOW + 0.5, 0.05), -4.0)
	fright = 1.0
	for i: int in ANTS:
		_rest[i] = _random.randf_range(0.15, 0.9) # They freeze, then run.
		if _random.randf() < 0.5:
			_way[i] = -_way[i]


func _walk(delta: float) -> void:
	fright = maxf(0.0, fright - delta * 0.12)
	for i: int in ANTS:
		var tunnel := TUNNELS[_tunnel[i]]
		var long := (_at(NODES[tunnel.x]) - _at(NODES[tunnel.y])).length()
		if _rest[i] > 0.0:
			_rest[i] -= delta
		else:
			_part[i] += _way[i] * _pace[i] * CALM * (1.0 + 3.5 * fright) * delta / long
			if _part[i] < 0.0 or _part[i] > 1.0:
				_turn_into_next(i, tunnel.y if _part[i] > 1.0 else tunnel.x)
			elif _random.randf() < 0.12 * delta:
				_rest[i] = _random.randf_range(0.5, 3.0)
		tunnel = TUNNELS[_tunnel[i]]
		var t := clampf(_part[i], 0.0, 1.0)
		var here := _along(_tunnel[i], t)
		var along := (_along(_tunnel[i], minf(t + 0.02, 1.0)) - _along(_tunnel[i], maxf(t - 0.02, 0.0))) * _way[i]
		var turn := atan2(along.y, along.x) - PI / 2.0 + 0.16 * sin(t * 90.0 + i)
		var side := Vector2(-along.y, along.x).normalized() * (float(i % 5) - 2.0) * 0.005
		_many.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, turn).scaled(Vector3.ONE * (2.3 if i % 9 == 0 else 1.75)),
				Vector3(here.x + side.x, here.y + side.y, 0.004)))


func _turn_into_next(i: int, corner: int) -> void:
	var ways: Array[int] = []
	for number: int in TUNNELS.size():
		if number != _tunnel[i] and (TUNNELS[number].x == corner or TUNNELS[number].y == corner):
			ways.append(number)
	if not ways.is_empty():
		_tunnel[i] = ways[_random.randi() % ways.size()]
	var starts := TUNNELS[_tunnel[i]].x == corner
	_part[i] = 0.0 if starts else 1.0
	_way[i] = 1.0 if starts else -1.0


## A place along a tunnel, bent the way the picture bends it.
func _along(number: int, t: float) -> Vector2:
	var a := NODES[TUNNELS[number].x]
	var b := NODES[TUNNELS[number].y]
	var bend := Vector2(-(b - a).y, (b - a).x) * (0.22 if number % 2 == 1 else -0.22)
	var middle := (a + b) / 2.0 + bend
	return _at(a.lerp(middle, t).lerp(middle.lerp(b, t), t))


func _at(spot: Vector2) -> Vector2:
	return Vector2((spot.x - 0.5) * SIZE.x, LOW + (1.0 - spot.y) * SIZE.y)
