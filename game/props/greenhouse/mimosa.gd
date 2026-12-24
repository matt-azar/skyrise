extends GreenhouseLiving
## Sensitive plants for the top of a bed. They shut where they are touched, or
## where someone walks past, and open again when they feel safe.

const HEIGHT := 0.2
const SHADER := preload("res://game/props/greenhouse/mimosa.gdshader")
## How long a touch matters, until the last leaf is open again.
const SPELL := 33.0
const PASSING := 1.15

static var _mesh: ArrayMesh

## Touches so far, for tests.
var count := 0

var _paint: ShaderMaterial
var _touches: Array[Vector4] = [Vector4(0, 0, 0, -99), Vector4(0, 0, 0, -99), Vector4(0, 0, 0, -99), Vector4(0, 0, 0, -99)]
var _reaches := Vector4.ZERO
var _now := 0.0
var _until := 0.0
var _brushed := -9.0


## Grows what all copies share. See FloorManager._read.
func prepare() -> void:
	if _mesh == null:
		_mesh = _grow()


func _ready() -> void:
	prepare()
	_paint = ShaderMaterial.new()
	_paint.shader = SHADER
	part(_mesh, Vector3.ZERO).material_override = _paint
	handle("Touch", Vector3(0.84, 0.3, 0.84), Vector3(0, 0.15, 0), func(_player: Player) -> void:
		var at := pointed(HEIGHT)
		touch(Vector3(at.x, 0, at.z).limit_length(0.36) + Vector3.UP * HEIGHT, 0.75)
		fact("greenhouse_mimosa"))
	sign_words(Vector3(0.26, 0.0966, 0.4232), 20.0, [["Sensitive plant", 0.022, 0.011], ["Please touch. She gets over it.", 0.0135, -0.013]])
	every(0.2, _look_out)
	set_process(false)


## Shuts the leaves around a point, spreading out from it.
func touch(at: Vector3, reach: float) -> void:
	_touches[count % 4] = Vector4(at.x, at.y, at.z, _now)
	_reaches[count % 4] = reach
	count += 1
	_until = _now + SPELL
	_paint.set_shader_parameter(&"touches", _touches)
	_paint.set_shader_parameter(&"reaches", _reaches)
	sound("greenhouse_rustle", at, -14.0, randf_range(1.1, 1.35))
	set_process(true)


func is_awake() -> bool:
	return is_processing()


func _process(delta: float) -> void:
	_now += delta
	_paint.set_shader_parameter(&"now", _now)
	if _now > _until:
		set_process(false)


## Someone walking right past brushes the nearest leaves.
func _look_out() -> void:
	_brushed += 0.2
	if _brushed < 1.0 or away() > PASSING:
		return
	var player := visitor()
	if Vector2(player.velocity.x, player.velocity.z).length() < 0.6:
		return
	_brushed = 0.0
	var at := to_local(player.global_position)
	touch(Vector3(at.x, 0, at.z).limit_length(0.4) + Vector3.UP * HEIGHT, 0.3)


static func _grow() -> ArrayMesh:
	var kit := Weaver.new(58)
	var random := kit.random
	for branch: int in 17:
		var heading := branch * 2.4 + random.randf_range(-0.15, 0.15)
		var spread := 0.05 + 0.33 * sqrt((branch + 0.5) / 17.0)
		var rise := random.randf_range(0.24, 0.29) - spread * 0.38
		var path: Array[Vector3] = []
		for i: int in 6:
			var part := i / 5.0
			path.append(Vector3(sin(heading) * spread * part, rise * sin(part * 1.75) + 0.005, cos(heading) * spread * part))
		kit.branch(path)
		for i: int in (3 if spread < 0.2 else 4):
			var at := path[i + (3 if spread < 0.2 else 2)]
			var turn := heading + (1.0 if i % 2 else -1.0) * random.randf_range(0.7, 1.5) if i < (2 if spread < 0.2 else 3) else heading
			kit.compound(at, turn, random.randf_range(20.0, 48.0))
		if branch % 3 == 0:
			kit.pompom(path[4] + Vector3(random.randf_range(-0.03, 0.03), random.randf_range(0.07, 0.1), random.randf_range(-0.03, 0.03)), path[4])
	return kit.finish()


## Builds the plant and what the shader needs to fold it.
class Weaver extends Flora:
	var _folds: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]


	func branch(path: Array[Vector3]) -> void:
		var first := _points.size()
		stem(path, 0.0045, 0.002, Color("7a4a3c"), 5, 0.0, Color("7d8a4a"))
		_mark(first, path[0], 0.0, Vector3.UP, path[0], 0.0, false)


	## A leaf: a stalk with four fingers, each with leaflets down both sides.
	func compound(at: Vector3, heading: float, rise: float) -> void:
		var start := Flora.aim(at, rad_to_deg(heading) + 180.0, rise)
		var tip := start * Vector3(0, 0, -vary(0.045, 0.012))
		var first := _points.size()
		stem([at, tip], 0.0016, 0.0012, Color("8a5a48"), 3, 1.0)
		_mark(first, at, 0.0, Vector3.UP, at, heading)
		for finger: int in 4:
			var spread := (finger - 1.5) * 34.0
			var pose := Flora.aim(tip, rad_to_deg(heading) + 180.0 + spread, rise * 0.3 + vary(-4.0, 6.0))
			var length := vary(0.108, 0.012) * (1.0 if absf(spread) < 20.0 else 0.86)
			var along := -pose.basis.z
			first = _points.size()
			stem([tip, tip + along * length], 0.001, 0.0006, Color("8f7a4a"), 3, 1.0)
			_mark(first, at, 0.0, along, at, heading)
			var paint := shade(Color("4f8a45"), 0.1)
			for pair: int in 8:
				var part := (pair + 0.8) / 8.0
				var hinge := tip + along * length * part
				var size := 0.024 * (0.55 + 0.45 * sin(part * PI))
				for side: float in [-1.0, 1.0]:
					first = _points.size()
					_leaflet(hinge, pose.basis, side, size, paint)
					_mark(first, hinge, side, along, at, heading)


	## Pink fluff on a stalk.
	func pompom(at: Vector3, from: Vector3) -> void:
		var first := _points.size()
		stem([from, from.lerp(at, 0.6) + Vector3(0.004, 0, 0), at], 0.0016, 0.0012, Color("7d8a4a"), 3)
		blob(at, Vector3.ONE * 0.008, Color("c86a9c"), 3, 5)
		for i: int in 70:
			var up := 1.0 - 2.0 * (i + 0.5) / 70.0
			var way := Vector3(sqrt(1.0 - up * up) * cos(i * 2.4), up, sqrt(1.0 - up * up) * sin(i * 2.4))
			var side := way.cross(Vector3(0.3, 0.9, 0.2)).normalized() * 0.0009
			var base := _points.size()
			for corner: Vector3 in [at + way * 0.004 - side, at + way * 0.004 + side, at + way * vary(0.019, 0.002)]:
				_points.append(corner)
				_normals.append(way)
				_colors.append(Color("e58fc0", 0.0) if corner.distance_to(at) < 0.01 else Color("ffd9ee", 0.0))
			_indices.append_array(PackedInt32Array([base, base + 1, base + 2]))
		_mark(first, at, 0.0, Vector3.UP, at, 0.0, false)


	func finish() -> ArrayMesh:
		return GreenhouseFlesh.with_customs(_points, _normals, _colors, _folds, _indices, null)


	func _leaflet(hinge: Vector3, basis: Basis, side: float, size: float, paint: Color) -> void:
		var out := basis.x * side * size
		var along := -basis.z * size * 0.3
		var base := _points.size()
		for corner: Vector3 in [hinge, hinge + out * 0.5 - along, hinge + out + along * 0.4, hinge + out * 0.55 + along]:
			_points.append(corner)
			_normals.append(basis.y)
			_colors.append(paint if corner == hinge else paint.lightened(0.12))
		_indices.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3] if side < 0.0 \
				else [base, base + 2, base + 1, base, base + 3, base + 2]))


	## Points of a leaf have full alpha, which lets the shader sink them.
	func _mark(first: int, hinge: Vector3, side: float, along: Vector3, joint: Vector3, heading: float, loose := true) -> void:
		for i: int in _points.size() - first:
			_colors[first + i].a = 1.0 if loose else 0.0
			_folds[0].append_array([hinge.x, hinge.y, hinge.z, side])
			_folds[1].append_array([along.x, along.y, along.z, 0.0])
			_folds[2].append_array([joint.x, joint.y, joint.z, heading])
