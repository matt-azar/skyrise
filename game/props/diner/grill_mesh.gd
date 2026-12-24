class_name DinerGrillMesh
## Builds a dish as one mesh with one material, so that a whole burger costs one draw.
##
## `turn` spins or stretches an outline, `lay` places a grid. Set `at` before each part.
## Bites are taken from the +Z side: points beyond them are pushed back to a wavy wall
## and get the color of the part's inside, so food stays solid.

enum Kind { PAINT, BEEF, WHITE, YOLK, CRUMB, BATTER, FRANK, ONION, FRIED, BASKET, CHECKS }

static var _skin: ShaderMaterial

var at := Transform3D.IDENTITY
## What a bite shows of the part being made.
var inside := Color("e9d3a0")
var inside_kind := Kind.CRUMB
## How done the two sides are. Below 0, the points keep which side they are on instead.
var top := 1.0
var bottom := 1.0
## Circles bitten out, as x, z and radius.
var bites: Array[Vector3] = []

var _points := PackedVector3Array()
var _colors := PackedColorArray()
var _kinds := PackedVector2Array()
var _dones := PackedVector2Array()
var _corners := PackedInt32Array()


static func skin() -> ShaderMaterial:
	if _skin == null:
		_skin = ShaderMaterial.new()
		_skin.shader = preload("res://game/props/diner/grill_food.gdshader")
	return _skin


static func round_shape(sides := 24, wobble := 0.0, seed_ := 0.0) -> PackedVector2Array:
	var made := PackedVector2Array()
	for i: int in sides:
		var a := TAU * i / sides
		made.append(Vector2(sin(a), cos(a)) * (1.0 + wobble * (sin(a * 2.0 + seed_) * 0.5 + sin(a * 3.0 + seed_ * 2.3) * 0.35 + sin(a * 7.0 + seed_ * 5.1) * 0.2)))
	return made


func point(place: Vector3, color: Color, roughness: float, kind: Kind, amount: float, side: float) -> int:
	var spot := at * place
	var tint := color
	var sort := kind
	var is_bitten := false
	for bite: Vector3 in bites:
		var across := spot.x - bite.x
		if absf(across) < bite.z:
			var wall := bite.y - sqrt(bite.z * bite.z - across * across)
			if spot.z > wall:
				spot.z = wall
				is_bitten = true
	var cooked := side if top < 0.0 else lerpf(bottom, top, side)
	if is_bitten:
		tint = inside
		sort = inside_kind
		if inside_kind != Kind.PAINT:
			cooked = minf(cooked * 0.35, 0.5)
		amount = 0.1
	tint.a = roughness
	_points.append(spot)
	_colors.append(tint)
	_kinds.append(Vector2(sort, amount))
	_dones.append(Vector2(cooked, 0))
	return _points.size() - 1


## Rows of [radius, height, color, roughness, kind, amount, side], from the middle below,
## out and up, to the middle above. A row at radius 0 is one point. `lift` may move each point.
func turn(shape: PackedVector2Array, rows: Array, lift := Callable()) -> void:
	var before := -1
	var before_one := false
	for row: Array in rows:
		var radius: float = row[0]
		var first := _points.size()
		var one := radius <= 0.00001
		for j: int in 1 if one else shape.size():
			var place := Vector3(shape[j].x * radius, row[1], shape[j].y * radius)
			if lift.is_valid():
				place = lift.call(place)
			point(place, row[2], row[3], row[4], row[5], row[6])
		if before >= 0:
			_join(before, before_one, first, one, shape.size())
		before = first
		before_one = one


func _join(low: int, low_one: bool, high: int, high_one: bool, sides: int) -> void:
	for j: int in sides:
		var next := (j + 1) % sides
		var a := low if low_one else low + j
		var b := low if low_one else low + next
		var c := high if high_one else high + next
		var d := high if high_one else high + j
		if not low_one:
			_corners.append_array(PackedInt32Array([a, c, b]))
		if not high_one:
			_corners.append_array(PackedInt32Array([a, d, c]))


## A round bar along a path that may close, whose thickness may change: `thick` gets 0 to 1.
func bar(path: PackedVector3Array, thick: Callable, sides: int, color: Color, roughness: float, kind: Kind, amount := 0.0, closed := false, flat := 1.0) -> void:
	var first := _points.size()
	var count := path.size()
	for i: int in count:
		var ahead := path[(i + 1) % count] if closed else path[mini(i + 1, count - 1)]
		var behind := path[posmod(i - 1, count)] if closed else path[maxi(i - 1, 0)]
		var along := (ahead - behind).normalized()
		var across := along.cross(Vector3.UP)
		across = across.normalized() if across.length() > 0.01 else Vector3.RIGHT
		var up := across.cross(along)
		var r: float = thick.call(float(i) / maxf(count - 1, 1))
		for j: int in sides:
			var a := TAU * j / sides
			point(path[i] + (across * cos(a) + up * sin(a) * flat) * r, color, roughness, kind, amount, sin(a) * 0.5 + 0.5)
	for i: int in count if closed else count - 1:
		var next := (i + 1) % count
		for j: int in sides:
			var k := (j + 1) % sides
			_corners.append_array(PackedInt32Array([first + i * sides + j, first + i * sides + k, first + next * sides + k,
					first + i * sides + j, first + next * sides + k, first + next * sides + j]))


## A stick with square ends, for fries. Five faces, since the bottom is never seen.
func stick(from: Vector3, to: Vector3, width: float, shade: float, kind := Kind.FRIED) -> void:
	var along := (to - from).normalized()
	var across := along.cross(Vector3.UP).normalized() if absf(along.y) < 0.95 else Vector3.RIGHT
	var up := across.cross(along)
	var tint := Color(shade, shade, shade).linear_to_srgb()
	for face: Array in [[across, up], [-across, up], [up, across]]:
		var out := (face[0] as Vector3) * width / 2.0
		var side := (face[1] as Vector3) * width / 2.0
		var first := _points.size()
		for corner: Vector3 in [from + out - side, from + out + side, to + out + side, to + out - side]:
			point(corner, tint, 0.5, kind, 0.55, 1.0)
		var middle := (from + to) / 2.0 + out
		_quad(first, out, middle)
	for end: Vector3 in [from, to]:
		var out := (end - (from + to) / 2.0).normalized()
		var first := _points.size()
		for corner: Vector3 in [across + up, across - up, -across - up, -across + up]:
			point(end + corner * width / 2.0, tint, 0.5, kind, 1.0, 1.0)
		_quad(first, out, end)


func _quad(first: int, out: Vector3, _middle: Vector3) -> void:
	var a := _points[first]
	var face := (_points[first + 1] - a).cross(_points[first + 2] - a)
	# Front faces wind clockwise.
	if face.dot(at.basis * out) > 0.0:
		_corners.append_array(PackedInt32Array([first, first + 2, first + 1, first, first + 3, first + 2]))
	else:
		_corners.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))


## A grid of points. `place` gets u and v from 0 to 1 and returns [point, color, roughness, kind, amount, side].
## Both of its faces are drawn if `double`.
func lay(across: int, along: int, place: Callable, double := false) -> void:
	for face: int in 2 if double else 1:
		var first := _points.size()
		for j: int in along + 1:
			for i: int in across + 1:
				var p: Array = place.call(float(i) / across, float(j) / along)
				point(p[0], p[1], p[2], p[3], p[4], p[5])
		for j: int in along:
			for i: int in across:
				var a := first + j * (across + 1) + i
				var b := a + across + 1
				_corners.append_array(PackedInt32Array([a, a + 1, b + 1, a, b + 1, b] if face == 0 else [a, b + 1, a + 1, a, b, b + 1]))


## A box with edges a little darker, for butter and such.
func block(size: Vector3, color: Color, roughness: float, kind := Kind.PAINT, amount := 0.0) -> void:
	var half := size / 2.0
	for axis: int in 3:
		for way: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[axis] = way
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = 1.0
			var first := _points.size()
			for corner: Vector3 in [out - u - v, out + u - v, out + u + v, out - u + v]:
				point(corner * half + Vector3.UP * half.y, color, roughness, kind, amount, 1.0 if way > 0.0 else 0.0)
			_quad(first, out, Vector3.ZERO)


func triangles() -> int:
	return _corners.size() / 3


func build() -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(_points.size())
	for i: int in range(0, _corners.size(), 3):
		var a := _corners[i]
		var b := _corners[i + 1]
		var c := _corners[i + 2]
		var face := (_points[c] - _points[a]).cross(_points[b] - _points[a])
		normals[a] += face
		normals[b] += face
		normals[c] += face
	for i: int in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length_squared() > 1e-20 else Vector3.UP
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _kinds
	arrays[Mesh.ARRAY_TEX_UV2] = _dones
	arrays[Mesh.ARRAY_INDEX] = _corners
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, skin())
	Shapes.know(made, arrays)
	return made
