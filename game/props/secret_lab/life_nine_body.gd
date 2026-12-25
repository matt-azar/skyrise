class_name LabLifeNineBody
extends Node3D
## How Specimen 9 looks and moves: one soft furry body, two fronds that curl up
## when it is shy, three eyes that blink from left to right, and a tail with a lit
## end. It faces +Z and stands on its origin. LabLifeNine decides what it does.
##
## Everything that moves is a spring. `want` sets where it should come to rest and
## `kick` gives it a push. The body bends in life_skin.gdshader, and `bend_point`
## does the same sums here so that the eyes and fronds stay on.

const HIGH := 0.46
const RINGS := 21
const SIDES := 30
const SHELLS := 7
## Half the width at even heights from the ground to the crown.
const OUTLINE: Array[float] = [0.175, 0.187, 0.193, 0.19, 0.179, 0.163, 0.149, 0.141, 0.14, 0.145, 0.148, 0.143, 0.128, 0.1, 0.06, 0.0]
## Each eye's way around from the front, height and size. They blink in this order.
const EYES: Array[Vector3] = [Vector3(-0.56, 0.665, 0.031), Vector3(0.0, 0.725, 0.036), Vector3(0.56, 0.665, 0.031)]
## Name: where it rests, how stiff, how damped.
const SPRINGS: Dictionary[StringName, Vector3] = {
	&"tall": Vector3(1.0, 70, 9), &"sag": Vector3(0.05, 60, 9), &"twist": Vector3(0.0, 45, 10),
	&"lean_x": Vector3(0.0, 50, 8), &"lean_z": Vector3(0.0, 50, 8), &"roll": Vector3(0.0, 60, 7), &"rise": Vector3(0.0, 90, 12),
	&"curl_l": Vector3(1.5, 40, 7), &"curl_r": Vector3(1.5, 34, 7), &"open": Vector3(0.7, 40, 9),
	&"reach": Vector3(0.25, 45, 8), &"spread": Vector3(0.3, 40, 7), &"tail": Vector3(1.1, 24, 5), &"wag": Vector3(0.0, 40, 5),
	&"lids": Vector3(0.0, 90, 15), &"glow": Vector3(0.35, 12, 7), &"flash": Vector3(0.0, 30, 9),
}

## Where it looks, in the body's own space.
var look := Vector3(0, 0.4, 2.0)
## How fast it goes, for the hem.
var pace := 0.0
var breath_rate := 1.5

var _now: Dictionary[StringName, float] = {}
var _speed: Dictionary[StringName, float] = {}
var _want: Dictionary[StringName, float] = {}
var _skin: ShaderMaterial
var _whole: Node3D
var _fronds: Array[MeshInstance3D] = []
var _limbs: Array[ShaderMaterial] = []
var _tail: MeshInstance3D
var _eyes: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _looks: Array[ShaderMaterial] = []
var _clock := 0.0
var _ripple := 0.0
var _beat := 0.0
var _blink := 2.0
var _wag_time := 0.0

static var _meshes: Dictionary[StringName, ArrayMesh] = {}


func _init() -> void:
	name = "Body"
	for id: StringName in SPRINGS:
		_now[id] = SPRINGS[id].x
		_want[id] = SPRINGS[id].x
		_speed[id] = 0.0


func _ready() -> void:
	_whole = Node3D.new()
	add_child(_whole)
	_skin = ShaderMaterial.new()
	_skin.shader = preload("life_skin.gdshader")
	_skin.set_shader_parameter(&"marks", preload("res://art/textures/lab_life/skin.png"))
	_skin.set_shader_parameter(&"high", HIGH)
	_piece(_body_mesh(), _skin, _whole)
	for i: int in 2:
		_fronds.append(_piece(_frond_mesh(), _limb(0.31, 0.12), _whole))
	_tail = _piece(_tail_mesh(), _limb(0.4, 0.8), _whole)
	for i: int in EYES.size():
		_add_eye(EYES[i].z)
	_pose()


func want(id: StringName, to: float) -> void:
	_want[id] = to


## Several at once, such as {"tall": 0.8, "curl_l": 6.0}.
func want_all(all: Dictionary) -> void:
	for id: StringName in all:
		_want[id] = all[id]


func kick(id: StringName, by: float) -> void:
	_speed[id] += by


func value(id: StringName) -> float:
	return _now[id]


## Both fronds: 0 is wide open and 1 is curled up tight.
func shy(amount: float) -> void:
	_want[&"curl_l"] = lerpf(0.7, 9.0, amount)
	_want[&"curl_r"] = lerpf(1.0, 8.6, amount)
	_want[&"open"] = lerpf(1.0, 0.12, amount)


## Skips straight to where everything is going.
func settle() -> void:
	for id: StringName in _want:
		_now[id] = _want[id]
		_speed[id] = 0.0
	if is_node_ready():
		_pose()


func blink() -> void:
	_blink = 0.0


func update(delta: float) -> void:
	delta = minf(delta, 0.05)
	_clock += delta
	for id: StringName in _now:
		var spring := SPRINGS[id]
		_speed[id] += ((_want[id] - _now[id]) * spring.y - _speed[id] * spring.z) * delta
		_now[id] += _speed[id] * delta
	_ripple += delta * (1.1 + pace * 26.0)
	_beat += delta * lerpf(0.16, 0.7, clampf(_now[&"glow"] - 0.3, 0.0, 1.0))
	_wag_time += delta * 9.0
	_blink -= delta
	if _blink < -0.62:
		_blink = randf_range(2.2, 6.5)
	_pose()


## The body's bend for a point at rest, as in the shader.
func bend_point(at: Vector3) -> Vector3:
	var h := clampf(at.y / HIGH, 0.0, 1.0)
	var wide := (1.0 + _now[&"sag"] * (1.0 - h) * (1.0 - h)) * (1.0 + _breath() * sin(h * PI)) / sqrt(_now[&"tall"])
	var turn := _now[&"twist"] * smoothstep(0.3, 0.8, h)
	var flat := (Vector2(at.x, at.z) * wide).rotated(-turn) + Vector2(_now[&"lean_x"], _now[&"lean_z"]) * h * h * HIGH
	return Vector3(flat.x, at.y * _now[&"tall"], flat.y)


func _breath() -> float:
	return sin(_clock * breath_rate) * 0.022


static func _half(h: float) -> float:
	var place := h * (OUTLINE.size() - 1)
	var i := mini(floori(place), OUTLINE.size() - 2)
	var part := place - i
	if h > 0.72: # Round over the crown.
		return 0.147 * pow(maxf(1.0 - pow((h - 0.72) / 0.28, 2.0), 0.0), 0.5)
	return cubic_interpolate(OUTLINE[i], OUTLINE[i + 1], OUTLINE[maxi(i - 1, 0)], OUTLINE[i + 2], part)


## A point on the skin at rest. `around` is 0 at the front.
static func on_skin(h: float, around: float) -> Vector3:
	var half := _half(h)
	var z := cos(around) * half
	if z < 0.0:
		z *= 1.0 + 0.55 * clampf(1.0 - h / 0.62, 0.0, 1.0)
	return Vector3(sin(around) * half, h * HIGH, z)


func _pose() -> void:
	_whole.position.y = maxf(_now[&"rise"], 0.0)
	_whole.rotation.z = _now[&"roll"]
	var glow := _now[&"glow"] + 0.1 * sin(_clock * 0.9)
	for pair: Array in [[&"tall", _now[&"tall"]], [&"sag", _now[&"sag"]], [&"breath", _breath()], [&"twist", _now[&"twist"]],
			[&"lean", Vector2(_now[&"lean_x"], _now[&"lean_z"])], [&"ripple", _ripple], [&"beat", _beat], [&"glow", maxf(glow, 0.0)], [&"flash", maxf(_now[&"flash"], 0.0)]]:
		_skin.set_shader_parameter(pair[0], pair[1])
	for i: int in 2:
		var side := 1.0 if i == 0 else -1.0
		var root := bend_point(on_skin(0.95, side * 1.9))
		var turn := -_now[&"twist"]
		var spread := _now[&"spread"] + 0.05 * sin(_clock * 1.3 + i * 1.7)
		_fronds[i].transform = Transform3D(Basis(Vector3.UP, -turn) * Basis(Vector3.BACK, -side * spread) * Basis(Vector3.RIGHT, _now[&"lean_z"] * 0.5 - 0.35), root - Vector3(0, 0.012, 0))
		var limb := _limbs[i]
		limb.set_shader_parameter(&"curl", _now[&"curl_l" if i == 0 else &"curl_r"] + 0.16 * sin(_clock * 1.1 + i * 2.0))
		limb.set_shader_parameter(&"bend", _now[&"reach"])
		limb.set_shader_parameter(&"open", clampf(_now[&"open"], 0.0, 1.1))
		limb.set_shader_parameter(&"glow", 0.15 + _now[&"flash"] * 0.9 + maxf(glow - 0.4, 0.0) * 0.5)
	var behind := bend_point(on_skin(0.13, PI))
	_tail.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 1.25), behind + Vector3(0, 0, 0.02))
	var tail := _limbs[2]
	tail.set_shader_parameter(&"bend", -_now[&"tail"])
	tail.set_shader_parameter(&"curl", -0.5 + 0.2 * sin(_clock * 0.8))
	tail.set_shader_parameter(&"wag", _now[&"wag"] * sin(_wag_time) * 0.5 + 0.12 * sin(_clock * 0.7))
	tail.set_shader_parameter(&"glow", 0.35 + maxf(glow, 0.0) * 0.8 + _now[&"flash"] * 1.5)
	for i: int in EYES.size():
		_pose_eye(i)


func _pose_eye(i: int) -> void:
	var data := EYES[i]
	var at := bend_point(on_skin(data.y, data.x))
	var above := bend_point(on_skin(data.y + 0.03, data.x))
	var beside := bend_point(on_skin(data.y, data.x + 0.1))
	var up := (above - at).normalized()
	var out := (beside - at).cross(up).normalized()
	if out.z < -0.2 or not out.is_finite():
		out = -out
	var across := up.cross(out).normalized()
	var eye := _eyes[i]
	eye.transform = Transform3D(Basis(across, up, out), at - out * data.z * 0.28)
	var way := (eye.transform.affine_inverse() * look).normalized()
	way.z = maxf(way.z, 0.55) # It can't look inward.
	_looks[i].set_shader_parameter(&"look", way.normalized())
	_looks[i].set_shader_parameter(&"wide", lerpf(0.55, 0.82, clampf(_now[&"open"], 0.0, 1.0)))
	# A blink goes along the three of them.
	var part := (-_blink - i * 0.12) / 0.3
	var shut := sin(clampf(part, 0.0, 1.0) * PI)
	_lids[i].rotation.x = lerpf(-1.2, 1.75, clampf(maxf(shut, _now[&"lids"]), 0.0, 1.0))


func _piece(mesh: ArrayMesh, material: ShaderMaterial, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.custom_aabb = AABB(Vector3(-0.6, -0.3, -0.7), Vector3(1.2, 1.2, 1.4))
	parent.add_child(node)
	return node


func _limb(reach: float, glow: float) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = preload("life_limb.gdshader")
	made.set_shader_parameter(&"reach", reach)
	made.set_shader_parameter(&"glow", glow)
	_limbs.append(made)
	return made


func _add_eye(size: float) -> void:
	var eye := Node3D.new()
	_whole.add_child(eye)
	var paint := ShaderMaterial.new()
	paint.shader = preload("life_eye.gdshader")
	var ball := MeshInstance3D.new()
	ball.mesh = Shapes.sphere(Vector3.ONE * size * 2.0, paint, 20)
	ball.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	eye.add_child(ball)
	var lid := MeshInstance3D.new()
	var dome := PackedVector2Array()
	for step: int in 7:
		var angle := PI / 2.0 * step / 6.0
		dome.append(Vector2(cos(angle), sin(angle)) * size * 1.09)
	lid.mesh = Shapes.lathe(dome, Blocks.material("#a08fb0 r0.85"), 16)
	lid.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	eye.add_child(lid)
	_eyes.append(eye)
	_lids.append(lid)
	_looks.append(paint)


static func _finish(points: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, places: PackedVector2Array, indices: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = places
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _body_mesh() -> ArrayMesh:
	if _meshes.has(&"body"):
		return _meshes[&"body"]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var places := PackedVector2Array()
	var indices := PackedInt32Array()
	for shell: int in SHELLS:
		var first := points.size()
		for ring: int in RINGS + 1:
			var h := 1.0 - pow(1.0 - float(ring) / RINGS, 1.25)
			for side: int in SIDES + 1:
				var around := TAU * side / SIDES - PI
				var at := on_skin(h, around)
				var low := on_skin(maxf(h - 0.012, 0.0), around)
				var up := on_skin(minf(h + 0.012, 1.0), around)
				var along := on_skin(minf(h, 0.985), around + 0.05) - on_skin(minf(h, 0.985), around - 0.05)
				var normal := along.cross(up - low).normalized()
				if h > 0.99:
					normal = Vector3.UP
				elif normal.dot(Vector3(at.x, 0, at.z)) < 0.0 and h < 0.9:
					normal = -normal
				elif normal.y < 0.0 and h > 0.9:
					normal = -normal
				points.append(at)
				normals.append(normal)
				places.append(Vector2(float(side) / SIDES, 1.0 - h))
				var front := cos(around)
				var belly := smoothstep(0.35, 0.8, front) * smoothstep(0.66, 0.52, h)
				var face := smoothstep(0.1, 0.75, front) * smoothstep(0.56, 0.7, h) * smoothstep(1.0, 0.86, h)
				colors.append(Color(belly, smoothstep(0.17, 0.02, h), face, float(shell) / (SHELLS - 1)))
		var across := SIDES + 1
		for ring: int in RINGS:
			for side: int in SIDES:
				var a := first + ring * across + side
				indices.append_array(PackedInt32Array([a, a + across, a + 1, a + 1, a + across, a + across + 1]))
	_meshes[&"body"] = _finish(points, normals, colors, places, indices)
	return _meshes[&"body"]


## A stalk with leaflets down both sides, laid along UV.y.
static func _frond_mesh() -> ArrayMesh:
	if _meshes.has(&"frond"):
		return _meshes[&"frond"]
	const PAIRS := 15
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var places := PackedVector2Array()
	var indices := PackedInt32Array()
	_stalk(points, normals, colors, places, indices, 0.0085, 0.0028)
	for pair: int in PAIRS:
		var s := 0.16 + 0.82 * pair / (PAIRS - 1)
		var long := 0.062 * sin(PI * clampf(s * 0.92 + 0.02, 0.0, 1.0)) + 0.008
		for side: float in [-1.0, 1.0]:
			var first := points.size()
			for step: int in 5:
				var part := step / 4.0
				var half := 0.0085 * [0.35, 0.95, 1.0, 0.7, 0.0][step] as float
				for edge: float in [-1.0, 1.0]:
					# Leaflets sweep toward the tip and dip a little.
					points.append(Vector3(side * long * part, 0.012 * part * (1.0 - part), long * part * 0.45 + edge * half))
					normals.append(Vector3(side * -0.25, 1.0, 0).normalized())
					colors.append(Color(1, smoothstep(0.55, 1.0, part), 0.5 + 0.5 * edge))
					places.append(Vector2(part, s))
			for step: int in 4:
				var a := first + step * 2
				indices.append_array(PackedInt32Array([a, a + 1, a + 2, a + 2, a + 1, a + 3]))
	_meshes[&"frond"] = _finish(points, normals, colors, places, indices)
	return _meshes[&"frond"]


## A tapering tail that ends in a soft lit bud.
static func _tail_mesh() -> ArrayMesh:
	if _meshes.has(&"tail"):
		return _meshes[&"tail"]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var places := PackedVector2Array()
	var indices := PackedInt32Array()
	_stalk(points, normals, colors, places, indices, 0.024, 0.007)
	const ROUND := 12
	var first := points.size()
	for ring: int in 9:
		var angle := PI * ring / 8.0 - PI / 2.0
		for side: int in ROUND + 1:
			var turn := TAU * side / ROUND
			var way := Vector3(cos(angle) * cos(turn), cos(angle) * sin(turn), sin(angle))
			points.append(way * Vector3(0.024, 0.024, 0.034))
			normals.append(way)
			colors.append(Color(0, 0.35 + 0.65 * (ring / 8.0), 1))
			places.append(Vector2(0, 1.0))
	for ring: int in 8:
		for side: int in ROUND:
			var a := first + ring * (ROUND + 1) + side
			indices.append_array(PackedInt32Array([a, a + ROUND + 1, a + 1, a + 1, a + ROUND + 1, a + ROUND + 2]))
	_meshes[&"tail"] = _finish(points, normals, colors, places, indices)
	return _meshes[&"tail"]


static func _stalk(points: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, places: PackedVector2Array, indices: PackedInt32Array, thick: float, thin: float) -> void:
	const STEPS := 22
	const ROUND := 7
	for ring: int in STEPS + 1:
		var s := float(ring) / STEPS
		for side: int in ROUND + 1:
			var turn := TAU * side / ROUND
			var way := Vector3(cos(turn), sin(turn), 0)
			points.append(way * lerpf(thick, thin, sqrt(s)))
			normals.append(way)
			colors.append(Color(0, 0, 0.6))
			places.append(Vector2(0, s))
	for ring: int in STEPS:
		for side: int in ROUND:
			var a := ring * (ROUND + 1) + side
			indices.append_array(PackedInt32Array([a, a + ROUND + 1, a + 1, a + 1, a + ROUND + 1, a + ROUND + 2]))
