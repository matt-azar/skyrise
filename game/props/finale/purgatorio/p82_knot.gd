class_name P82Knot
extends Node3D
## The great knot, seven ropes wound through one another, and the sling that holds it to the brow of the
## rock. How each rope comes out was worked out ahead by tools/finale/p82_knot.py; this plays it as far as
## the player has pulled, and lays what has been drawn past the hands in coils on the floor.
##
## All of it is in one picture of places, which p82_rope.gdshader reads.

const DATA := "res://data/finale/p82_knot.bin"
const ROPE := preload("res://game/props/finale/purgatorio/p82_rope.gdshader")
const MIDDLE := Vector3(-2.5, 3.5, -16.0) # The same as KNOT in tools/finale/land/p82.py.
const SCALE := 1.0 / 4000.0
const ROPES := 7
const GUYS := 7 ## Thinner ropes that hold it to rings all round.
const HAND_OUT := 3.3
const HAND_HIGH := 1.2
const STEP := 0.487 ## Meters drawn from one picture to the next.
const DROP := 2.3 ## Meters of rope between the hands and the coil.
const ROUND := 18

var points := 130
var space := 0.15
var material := ShaderMaterial.new()
var drawn: Array[float] = [0, 0, 0, 0, 0, 0, 0]

var _hauls: Array[PackedInt32Array] = [] # Only where each haul begins in the file, and how many points a picture has.
var _bytes: PackedByteArray
var _sling := 90
var _pictures := 40
var _places := PackedVector3Array()
var _picture: Image
var _texture: ImageTexture
var _floats := PackedFloat32Array()
var _nodes: Array[MeshInstance3D] = []
var _guys: Array[Vector3] = []


## The way from the knot to where a rope is pulled: south first, then on by the west.
static func way(rope: int) -> Vector3:
	var a := TAU * rope / ROPES
	return Vector3(-sin(a), 0, cos(a))


## Where the hands are, from the middle of the knot.
static func hand(rope: int) -> Vector3:
	return way(rope) * HAND_OUT + Vector3(0, HAND_HIGH - MIDDLE.y, 0)


static func coil_middle(rope: int) -> Vector3:
	var out := way(rope)
	return out * 4.75 + out.cross(Vector3.UP) * 1.25 + Vector3(0, -MIDDLE.y, 0)


func full() -> float:
	return (points - 1) * space


func read() -> void:
	_bytes = FileAccess.get_file_as_bytes(DATA)
	points = _bytes.decode_s32(4)
	_pictures = _bytes.decode_s32(8)
	_sling = _bytes.decode_s32(12)
	space = _bytes.decode_float(16)
	var at := 16 + 4 * (2 + ROPES)
	for i: int in ROPES:
		var count := (ROPES - i) * points + _sling
		_hauls.append(PackedInt32Array([at, count]))
		at += _pictures * count * 6


func build(smoke: P82Smoke, guys: Array[Vector3]) -> void:
	_guys = guys
	var rows := (ROPES + 1 + GUYS) * 2
	_floats.resize(points * rows * 4)
	_picture = Image.create(points, rows, false, Image.FORMAT_RGBAF)
	_texture = ImageTexture.create_from_image(_picture)
	material.shader = ROPE
	material.set_shader_parameter(&"paths", _texture)
	material.set_shader_parameter(&"space", space)
	smoke.share(material)
	var mesh := _grid(0.075)
	var plain := _grid(0.2)
	for i: int in ROPES + 1 + GUYS:
		var node := MeshInstance3D.new()
		node.mesh = mesh if i <= ROPES else plain
		node.material_override = material
		node.custom_aabb = AABB(MIDDLE + Vector3(-10, -3.6, -10), Vector3(20, 13, 20))
		node.set_instance_shader_parameter(&"rope", i)
		node.set_instance_shader_parameter(&"slim", 1.0 if i <= ROPES else 0.42)
		add_child(node)
		_nodes.append(node)
	for i: int in GUYS:
		hang_guy(i, 0.0)
	show_haul(0, 0.0)


## The state while rope `rope` has been drawn out by `meters`. All before it lie in their coils.
func show_haul(rope: int, meters: float, settled := true) -> void:
	for i: int in rope:
		if settled and drawn[i] < full() + DROP:
			_lay(i, full() + DROP, PackedVector3Array())
	var t := clampf(meters / STEP, 0.0, _pictures - 1.001)
	var index := floori(t)
	var share := t - index
	var from: int = _hauls[rope][0]
	var count: int = _hauls[rope][1]
	for i: int in ROPES - rope + 1:
		var many := points if i < ROPES - rope else _sling
		var path := PackedVector3Array()
		path.resize(many)
		var at := from + index * count * 6 + i * points * 6
		var next := at + count * 6
		for k: int in many:
			var o := k * 6
			path[k] = Vector3(lerpf(_bytes.decode_s16(at + o), _bytes.decode_s16(next + o), share), lerpf(_bytes.decode_s16(at + o + 2), _bytes.decode_s16(next + o + 2), share),
					lerpf(_bytes.decode_s16(at + o + 4), _bytes.decode_s16(next + o + 4), share)) * SCALE
		if i == 0:
			_lay(rope, meters, path)
		else:
			_write(rope + i, path)
	_send()


## The end of a rope that has left the hands, while the next one is still whole.
func drop_end(rope: int, meters: float) -> void:
	_lay(rope, meters, PackedVector3Array())
	_send()


## How much of a rope's loose end is already clean.
func show_end(rope: int, long_: float) -> void:
	_nodes[rope].set_instance_shader_parameter(&"clean", long_)


## After the last haul: every rope in its coil, and the empty sling.
func show_free() -> void:
	show_haul(ROPES - 1, full() + DROP)


## A rope of which `meters` have gone through the hands: what is before them is as worked out, and what is
## behind them hangs down to the coil.
func _lay(rope: int, meters: float, path: PackedVector3Array) -> void:
	drawn[rope] = meters
	if path.is_empty():
		path.resize(points)
	var at_hand := hand(rope)
	var over := maxf(meters - full(), 0.0) # The end has left the hands and falls.
	at_hand = at_hand.lerp(coil_place(rope, full()) + Vector3.UP * 0.02, smoothstep(0.0, DROP, over))
	var head := coil_place(rope, maxf(meters - DROP, 0.0))
	var out := way(rope)
	var side := out.cross(Vector3.UP)
	var a := at_hand + out * 0.55 + side * 0.35 + Vector3.UP * 0.02
	var b := head + Vector3.UP * minf(0.55, meters * 0.3) - out * 0.1
	for k: int in points:
		var behind := meters - k * space
		if behind <= 0.0:
			break
		if behind >= DROP:
			path[k] = coil_place(rope, k * space)
		else:
			path[k] = at_hand.bezier_interpolate(a, b, head, behind / DROP)
	_nodes[rope].set_instance_shader_parameter(&"clean", meters + 0.9 if meters > 0.0 else 0.0)
	_write(rope, path)


## Where a point of a drawn rope lies, by its distance from the loose end: from the inside out, then on top.
func coil_place(rope: int, s: float) -> Vector3:
	var inner := 0.42
	var pitch := 0.168
	var layer := 0
	var left := s + rope * 0.1
	while true:
		var length := 0.0
		var turns := 2.6 if layer % 2 == 0 else 2.2
		length = TAU * turns * (inner + pitch * turns / 2.0)
		if left < length or layer > 6:
			var x := left / TAU
			# Out along a spiral: x = turns * inner + turns^2 * pitch / 2.
			var t := (-inner + sqrt(inner * inner + 2.0 * pitch * x)) / pitch
			var r := inner + pitch * t
			if layer % 2 == 1:
				r = inner + pitch * (turns - t) + 0.04
			var a := t * TAU + layer * 2.1 + rope * 1.3
			r *= 1.0 + 0.035 * sin(a * 2.0 + rope)
			return coil_middle(rope) + Vector3(cos(a) * r, 0.075 + layer * 0.14 + 0.012 * sin(a * 3.0 + rope), sin(a) * r)
		left -= length
		layer += 1
	return Vector3.ZERO


## One of the ropes to the rings: tight at 0, and hanging from its ring at 1.
func hang_guy(i: int, slack: float) -> void:
	var ring := _guys[i] - MIDDLE
	var inner := ring.normalized() * 0.9
	var down := Vector3(ring.x, maxf(ring.y - ring.distance_to(inner), -MIDDLE.y + 0.05), ring.z) - Vector3(ring.x, 0, ring.z).normalized() * 0.35
	var path := PackedVector3Array()
	path.resize(points)
	for k: int in points:
		var t := k / float(points - 1)
		var tight := ring.lerp(inner, t) + Vector3.DOWN * sin(t * PI) * 0.06
		var fallen := ring.lerp(down, t)
		fallen.y = maxf(fallen.y, -MIDDLE.y + 0.05)
		path[k] = tight.lerp(fallen, slack) + Vector3.DOWN * sin(t * PI) * sin(slack * PI) * 0.9
	_write(ROPES + 1 + i, path)
	if slack > 0.0:
		_send()


func _write(row: int, path: PackedVector3Array) -> void:
	var many := path.size()
	var side := Vector3.RIGHT
	var base := row * 2 * points * 4
	var frames := base + points * 4
	for k: int in points:
		# A shorter one, such as the sling, is stretched over the whole row.
		var f := k * (many - 1) / float(points - 1)
		var i := mini(int(f), many - 2)
		var place := path[i].lerp(path[i + 1], f - i) if many != points else path[k]
		var ahead := path[mini(i + 1, many - 1)] - path[maxi(i - 1, 0)]
		if ahead.length_squared() > 0.000001:
			ahead = ahead.normalized()
			var kept := side - ahead * side.dot(ahead)
			side = kept.normalized() if kept.length_squared() > 0.0001 else ahead.cross(Vector3(0.3, 0.5, 0.8)).normalized()
		var o := base + k * 4
		var there := place + MIDDLE
		_floats[o] = there.x
		_floats[o + 1] = there.y
		_floats[o + 2] = there.z
		o = frames + k * 4
		_floats[o] = side.x
		_floats[o + 1] = side.y
		_floats[o + 2] = side.z


## Where a rope is, so many meters from its loose end, in the level's own places.
func along(rope: int, s: float) -> Vector3:
	var f := clampf(s / space, 0.0, points - 1.001)
	var o := rope * 2 * points * 4 + int(f) * 4
	var a := Vector3(_floats[o], _floats[o + 1], _floats[o + 2])
	return a.lerp(Vector3(_floats[o + 4], _floats[o + 5], _floats[o + 6]), f - int(f))


func _send() -> void:
	_picture.set_data(points, (ROPES + 1 + GUYS) * 2, false, Image.FORMAT_RGBAF, _floats.to_byte_array())
	_texture.update(_picture)


## A strip of squares that the shader rolls up into a rope.
func _grid(long_: float) -> ArrayMesh:
	var rings := ceili(full() / long_)
	var uvs := PackedVector2Array()
	var vertices := PackedVector3Array()
	var index := PackedInt32Array()
	for i: int in rings + 1:
		for j: int in ROUND + 1:
			uvs.append(Vector2(full() * i / rings, j / float(ROUND)))
			vertices.append(Vector3.ZERO)
			if i < rings and j < ROUND:
				var a := i * (ROUND + 1) + j
				index.append_array([a, a + ROUND + 1, a + 1, a + 1, a + ROUND + 1, a + ROUND + 2])
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	normals.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
