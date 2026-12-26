class_name P83Pack
extends Node3D
## The runners in the wall. They keep abreast of the player and are moved by nothing but the player's own way
## along the track: their feet hold on to the ground, and when the player stops they are carved stone again.
##
## They come out of the wall the farther the lap goes, and the last few run on the track itself. The far side
## of the ring can't be seen past the mountain, so those left behind there come up again in front.

const FOLDER := "res://art/textures/finale_p83/"
const DATA := "res://data/finale/p83_runners.json"
const KINDS: Array[String] = ["man", "woman", "old", "youth", "crier"]
const RUNNER := preload("res://game/props/finale/purgatorio/p83_runner.gdshader")
const SHADE := preload("res://game/props/finale/purgatorio/p83_shade.gdshader")
const REACH := 47.0 ## Degrees to each side of the player that have runners.
const SHAPES: Array[String] = ["near", "mid", "far", "tiny"]
const UP_TO: Array[float] = [4.0, 9.5, 24.0] ## Meters to which a runner is drawn with each of the finer shapes.
const ROOM := 3.2 ## Meters round the middle of a runner that hold them, their arms and their cloak.
const GATE_ON := 303.0 ## Degrees, as in tools/finale/land/p83.py.
const STOPPING := 1.7 ## Seconds.
const FRAMES := 16.0
const STOPS := 11.99

class Runner:
	var kind := 0
	var angle := 0.0
	var home := 0.0 ## Where they are when set down, from the player.
	var out := 32.0
	var phase := 0.0 ## In strides.
	var pace := 1.0 ## Compared to the player.
	var scale := 1.3
	var rank := 0 ## 0 stands far out of the wall, 1 is behind those.
	var free := -1.0 ## Where on the track this one runs in the end, from the middle. -1 stays in the wall.
	var seed := 0.0
	var stopped := -1.0 ## Seconds since coming to rest began, or -1.
	var stop_from := 0.0 ## Where it did, in degrees.
	var coasting := 0.0
	var wait := 0.0

var runners: Array[Runner] = []
var share := 0.0 ## Of the lap that is done.
var stay := false ## The lap is over, and whoever came to rest stays.
var glow := 0.0
var steps := 0.0 ## How many feet came down lately, for the sound.

var _strides: Array[float] = []
var _bodies: Array[MultiMesh] = [] # For each shape all kinds.
var _track_shade: Array[MultiMesh] = []
var _wall_shade: Array[MultiMesh] = []
var _frieze: Array = []


func _ready() -> void:
	_frieze = P83Plan.of("frieze")
	var data := Building.read_json(DATA)
	var stones: Array[ShaderMaterial] = []
	for kind: String in KINDS:
		var about: Dictionary = data[kind]
		_strides.append(about.stride)
		var places := load(FOLDER + kind + "_places.png") as Texture2D
		var normals := load(FOLDER + kind + "_normals.png") as Texture2D
		stones.append(_material(RUNNER, about, places, normals))
		FinaleFigures.carve(stones[-1])
		stones[-1].set_shader_parameter(&"grime", 0.4)
		var tiny := _mesh(about, "tiny")
		var on_track := _material(SHADE, about, places, normals)
		on_track.render_priority = 1
		_track_shade.append(_crowd(tiny, on_track, 24))
		var on_wall := on_track.duplicate() as ShaderMaterial
		on_wall.set_shader_parameter(&"wall", true)
		_wall_shade.append(_crowd(tiny, on_wall, 24))
	for shape: String in SHAPES:
		for kind: int in KINDS.size():
			_bodies.append(_crowd(_mesh(data[KINDS[kind]], shape), stones[kind], 26))
	_gather()


## Deals out the runners round the player at the start.
func _gather() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 83
	var kinds: Array[int] = [0, 1, 3, 2, 0, 1, 1, 3, 0, 2, 1, 0, 3, 1]
	for rank: int in 2:
		var count := 36 if rank == 0 else 30
		for i: int in count:
			var one := Runner.new()
			one.rank = rank
			one.kind = kinds[(i * 5 + rank * 3) % kinds.size()]
			one.angle = -REACH + (i + dice.randf_range(0.2, 0.8)) * REACH * 2.0 / count
			one.phase = dice.randf()
			one.pace = dice.randf_range(0.965, 1.035)
			one.scale = dice.randf_range(1.26, 1.40) * (0.96 if one.kind == 2 else 1.0)
			one.seed = dice.randf()
			one.home = one.angle
			runners.append(one)
	# Two run ahead of all and cry. The track's own runners come from the wall just beside and before the player.
	for i: int in 2:
		var one := runners[33 - i * 2]
		one.kind = 4
		one.pace = 1.0
		one.angle = 15.0 + i * 4.6
		one.home = one.angle
		one.free = [35.3, 34.1][i]
	var places: Array[Vector2] = [Vector2(6.5, 33.9), Vector2(3.0, 34.8), Vector2(-3.4, 33.7), Vector2(9.6, 38.2), Vector2(-6.5, 35.2), Vector2(12.0, 33.6), Vector2(1.0, 33.2)]
	for i: int in places.size():
		var one := runners[8 + i * 3]
		one.kind = [0, 1, 3, 1, 0, 2, 3][i]
		one.angle = places[i].x
		one.home = one.angle
		one.free = places[i].y
		one.pace = 1.0


## Sets them round a place at once.
func place_at(angle: float) -> void:
	for one: Runner in runners:
		if one.stopped < 0.0:
			one.angle = angle + one.home
			one.out = _wanted(one, angle, 36.0)


## The player went from one angle on by `turn` degrees. `from_middle` is how far out they are.
func advance(angle: float, turn: float, from_middle: float, delta: float) -> void:
	steps = 0.0
	for one: Runner in runners:
		if one.stopped >= 0.0:
			_rest(one, angle, delta)
			continue
		var moved := turn * one.pace
		if one.coasting > 0.0: # The lap is over: each comes to rest as soon as the left foot is down.
			moved = maxf(moved, one.coasting * delta)
			one.wait -= delta
		one.angle += moved
		var stride := _strides[one.kind] * one.scale
		var before := one.phase
		one.phase += deg_to_rad(moved) * one.out / stride
		steps += absf(floorf(one.phase * 2.0) - floorf(before * 2.0))
		if one.coasting > 0.0 and one.wait <= 0.0 and not _in_the_way(one) and floorf(one.phase) > floorf(before):
			one.stopped = 0.0
			one.stop_from = one.angle
			one.phase = 0.0
			continue
		var off := wrapf(one.angle - angle, -180.0, 180.0)
		if one.coasting <= 0.0 and absf(off) > REACH:
			one.angle -= signf(off) * REACH * 2.0
			one.out = _wanted(one, angle, from_middle)
		one.out = move_toward(one.out, _wanted(one, angle, from_middle), (absf(deg_to_rad(turn) * one.out) * 0.16 + delta * 0.02))


## Everyone comes to rest.
func stop() -> void:
	stay = true
	for one: Runner in runners:
		one.coasting = 5.6
		one.wait = one.seed * 0.7


## The lap was run before: those who left the wall stand near the finish.
func stand(angle: float) -> void:
	stay = true
	for one: Runner in runners:
		if one.free > 0.0:
			one.stopped = 60.0
			one.angle = angle + one.home * 0.8 + 2.0
			if _in_the_way(one):
				one.angle += 8.5
			one.stop_from = one.angle
			one.out = one.free


## Nobody comes to rest before the gate that leads on.
func _in_the_way(one: Runner) -> bool:
	return one.free > 0.0 and one.free < 35.6 and absf(wrapf(one.angle - GATE_ON, -180.0, 180.0)) < 4.2


func _rest(one: Runner, angle: float, delta: float) -> void:
	one.stopped += delta
	# While the foot in front holds, the body still comes up over it.
	var k := clampf(one.stopped / STOPPING * 3.2, 0.0, 1.0)
	one.angle = one.stop_from + rad_to_deg(0.20 * one.scale * smoothstep(0.0, 1.0, k) / one.out)
	if one.free < 0.0 and one.stopped > 6.0 and absf(wrapf(one.angle - angle, -180.0, 180.0)) > REACH - 4.0:
		one.stopped = -1.0 # Out of sight. This one runs along again.
		one.coasting = 0.0
		one.angle = angle + (REACH - 0.5) * (1.0 if one.seed > 0.5 else -1.0)
		one.out = _wanted(one, angle, 36.0)


## How far from the middle one of them runs now.
func _wanted(one: Runner, angle: float, from_middle: float) -> float:
	var there := _frieze_near(one.angle)
	var base := lerpf(31.78, 32.12, smoothstep(0.05, 0.5, share)) if one.rank == 0 else lerpf(31.60, 31.74, smoothstep(0.1, 0.6, share))
	if one.free > 0.0 and not (stay and one.coasting <= 0.0):
		var begins := 0.42 + one.seed * 0.25 if one.kind != 4 else 0.30
		var out := smoothstep(begins, begins + 0.16, share)
		if out > 0.0:
			var track := one.free
			var off := deg_to_rad(wrapf(one.angle - angle, -180.0, 180.0)) * from_middle
			if absf(off) < 2.4 and absf(track - from_middle) < 1.15: # Never through the player.
				track = from_middle - 1.15 if track < from_middle and from_middle - 1.15 > 32.9 else from_middle + 1.15
			return lerpf(lerpf(30.4, base, there), track, out)
	return lerpf(30.4, base, there)


## 1 where the wall has a relief, and 0 where there are gates, water or the shell. There they are inside the rock.
func _frieze_near(angle: float) -> float:
	var there := 1.0
	for step: int in [-3, -2, -1, 0, 1, 2]:
		if int(_frieze[int(fposmod(angle + step, 360.0))]) == 0:
			there = 0.0
	return there


func _process(_delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var from := to_local(eye.global_position)
	var ahead := -eye.global_basis.z
	var sides: Array[Plane] = []
	for side: Plane in eye.get_frustum(): # They look outward.
		sides.append(global_transform.affine_inverse() * side)
	var counts := PackedInt32Array()
	counts.resize(KINDS.size() * (SHAPES.size() + 2))
	for one: Runner in runners:
		var at := P83Plan.place(one.angle, one.out)
		var off := at - from
		if off.dot(ahead) < -2.5 or one.out < 31.0:
			continue
		var seen := true
		for side: Plane in sides:
			if side.distance_to(at + Vector3.UP) > ROOM:
				seen = false # Only the shadow may be in the picture.
				break
		var turn := deg_to_rad(one.angle) + PI # +Z is ahead, and +X toward the mountain.
		var body := Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * one.scale), at)
		var frame := fposmod(one.phase, 1.0) * FRAMES
		if one.stopped >= 0.0:
			frame = 100.0 + minf(one.stopped / STOPPING * 12.0, STOPS - 0.01)
		var thick := smoothstep(31.5, 32.5, one.out) * 0.55 + 0.45
		if one.rank == 1:
			thick = 0.42
		var light := glow * (1.0 if one.free > 0.0 else 0.45)
		if one.free > 0.0:
			light = maxf(light, smoothstep(32.6, 34.0, one.out) * smoothstep(0.62, 0.95, share) * 0.22)
		var about := Color(frame, thick, light, one.seed)
		var shape := 0
		while shape < UP_TO.size() and off.length() > UP_TO[shape]:
			shape += 1
		if seen:
			_put(_bodies, counts, 0, shape * KINDS.size() + one.kind, body, about)
		if off.length() < 22.0:
			var after := _bodies.size()
			if one.out > 31.9:
				_put(_track_shade, counts, after, one.kind, body, about)
			if one.out < 33.6:
				_put(_wall_shade, counts, after + KINDS.size(), one.kind, body, about)
	var all: Array[MultiMesh] = _bodies + _track_shade + _wall_shade
	for i: int in all.size():
		all[i].visible_instance_count = mini(counts[i], all[i].instance_count)


func _put(into: Array[MultiMesh], counts: PackedInt32Array, first: int, which: int, body: Transform3D, about: Color) -> void:
	var i := counts[first + which]
	if i < into[which].instance_count:
		counts[first + which] = i + 1
		into[which].set_instance_transform(i, body)
		into[which].set_instance_custom_data(i, about)


func _crowd(mesh: Mesh, material: Material, count: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = count
	many.visible_instance_count = 0
	many.custom_aabb = AABB(Vector3(-46, -2, -46), Vector3(92, 8, 92))
	_show(many, material)
	return many


func _show(many: MultiMesh, material: Material) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)


func _material(shader: Shader, about: Dictionary, places: Texture2D, normals: Texture2D) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	made.set_shader_parameter(&"places", places)
	made.set_shader_parameter(&"normals", normals)
	made.set_shader_parameter(&"low", Vector3(about.low[0], about.low[1], about.low[2]))
	made.set_shader_parameter(&"high", Vector3(about.high[0], about.high[1], about.high[2]))
	made.set_shader_parameter(&"rows", int(about.rows))
	return made


## Triangles whose points only know their number. The shader puts them in place.
func _mesh(about: Dictionary, which: String) -> ArrayMesh:
	var count := int(about.points)
	var points := PackedVector3Array()
	var numbers := PackedVector2Array()
	var normals := PackedVector3Array()
	var folds := PackedVector2Array()
	folds.resize(count)
	for piece: Array in about.cloth: # First point, points round, rings, and pleats.
		for i: int in int(piece[1]) * int(piece[2]):
			folds[int(piece[0]) + i] = Vector2(float(i % int(piece[1])) / piece[1] * piece[3], float(i / int(piece[1])) / (piece[2] - 1.0))
	points.resize(count)
	numbers.resize(count)
	normals.resize(count)
	for i: int in count:
		points[i] = Vector3(i % 7, i % 5, i % 3) * 0.1
		numbers[i] = Vector2(i, 0)
		normals[i] = Vector3.UP
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = numbers
	arrays[Mesh.ARRAY_TEX_UV2] = folds
	arrays[Mesh.ARRAY_INDEX] = Marshalls.base64_to_raw(about[which]).to_int32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
