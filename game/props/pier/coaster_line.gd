class_name PierCoasterLine
extends RefCounted
## The line of The Nor'easter's rails, from data/amusement_park/coaster.json, which
## tools/floors/coaster_track.py works out. Distances are in metres from where the
## front car stands in the station. It also lays the rails.

const DATA := "res://data/amusement_park/coaster.json"
const GAUGE := 0.45 # From the middle to each rail.
const PIECES := 10
const TIE_EVERY := 0.4
const STEEL := "#857b6d r0.42 m0.65"

var data: Dictionary
var length: float
var step: float
var chain_material: StandardMaterial3D

var _at := PackedVector3Array()
var _up := PackedVector3Array()
var _along := PackedVector3Array()
var _right := PackedVector3Array()


func _init() -> void:
	data = Building.read_json(DATA)
	length = data.length
	for row: Array in data.line:
		_at.append(Vector3(row[0], row[1], row[2]))
		_up.append(Vector3(row[3], row[4], row[5]))
	step = length / _at.size()
	for i: int in _at.size():
		_along.append((_at[(i + 1) % _at.size()] - _at[i - 1]).normalized())
		_right.append(_along[i].cross(_up[i]).normalized())


## The distance of a sample, as the data's marks are given.
func mark(id: String, end := 0) -> float:
	var found: Variant = data[id]
	return float((found as Array)[end] if found is Array else found) * step


## A car's place: on the rails, facing along them.
func frame(distance: float) -> Transform3D:
	var place := fposmod(distance / step, _at.size())
	var i := int(place) % _at.size()
	var j := (i + 1) % _at.size()
	var t := place - floorf(place)
	var ahead := _along[i].lerp(_along[j], t).normalized()
	var up := _up[i].lerp(_up[j], t)
	var right := ahead.cross(up).normalized()
	return Transform3D(Basis(right, right.cross(ahead), -ahead), _at[i].lerp(_at[j], t))


## How steeply the rails climb there, from -1 to 1.
func climb(distance: float) -> float:
	return _along[int(fposmod(distance / step, _at.size())) % _at.size()].y


## How hard the bend there presses riders into their seats at this speed, in g.
func press(distance: float, speed: float) -> float:
	var i := int(fposmod(distance / step, _at.size())) % _at.size()
	var bend := (_along[(i + 2) % _at.size()] - _along[i - 2]) / (4.0 * step)
	return (bend * speed * speed / 9.81 + Vector3.UP).dot(_up[i])


## Lays laminated track, steel straps, ties and the lift's chain.
func lay(on: Prop) -> void:
	var lift_ends := mark("lift", 1) - (int(data.cars) - 1) * float(data.spacing)
	for piece: int in PIECES:
		var from := _at.size() * piece / PIECES
		var to := _at.size() * (piece + 1) / PIECES
		var middle := _at[(from + to) / 2]
		var wood := Strip.new(self, middle)
		var steel := Strip.new(self, middle)
		for side: float in [-GAUGE, GAUGE]:
			wood.sweep(from, to, _box(side, 0.1, -0.23, -0.015), 0.5)
			steel.sweep(from, to, _box(side, 0.05, -0.02, 0.0), 0.5)
		_brakes(steel, from, to)
		var ties := int(to * step / TIE_EVERY) - int(from * step / TIE_EVERY)
		for n: int in ties:
			wood.tie((int(from * step / TIE_EVERY) + n) * TIE_EVERY)
		var mesh := ArrayMesh.new()
		wood.finish(mesh, Blocks.material("pier_coaster_track"))
		steel.finish(mesh, Blocks.material(STEEL))
		on.part(mesh, middle).name = "Track%d" % piece
	chain_material = StandardMaterial3D.new()
	chain_material.albedo_texture = load("res://art/textures/pier_coaster_chain/color.jpg")
	chain_material.roughness = 0.45
	chain_material.metallic = 0.35
	var start := int(mark("lift") / step) - 10
	var chain := Strip.new(self, _at[int(lift_ends / step / 2)])
	chain.sweep(start, int(lift_ends / step) + 4, PackedVector2Array([Vector2(0.075, -0.06), Vector2(-0.075, -0.06)]), 1.0 / 0.32)
	var links := ArrayMesh.new()
	chain.finish(links, chain_material)
	on.part(links, chain.middle).name = "Chain"
	var trough := Strip.new(self, chain.middle)
	trough.sweep(start, int(lift_ends / step) + 4, PackedVector2Array([Vector2(0.075, -0.06), Vector2(0.075, -0.02), Vector2(0.11, -0.02), Vector2(0.11, -0.14)]), 0.5)
	trough.sweep(start, int(lift_ends / step) + 4, PackedVector2Array([Vector2(-0.11, -0.14), Vector2(-0.11, -0.02), Vector2(-0.075, -0.02), Vector2(-0.075, -0.06)]), 0.5)
	var sides := ArrayMesh.new()
	trough.finish(sides, Blocks.material("#4a3c30 r0.9"))
	on.part(sides, trough.middle).name = "Trough"


## Steel fins between the rails that grip the train.
func _brakes(steel: Strip, from: int, to: int) -> void:
	for zone: String in ["trim", "brake"]:
		var a := maxi(from, int((data[zone] as Array)[0]))
		var z := mini(to, int((data[zone] as Array)[1]))
		if z > a:
			for side: float in [-0.13, 0.13]:
				steel.sweep(a, z, _box(side, 0.02, -0.22, -0.01), 0.5)


## An upright box around `x`, listed against the clock as seen from behind the train.
static func _box(x: float, half: float, low: float, high: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x - half, low), Vector2(x + half, low), Vector2(x + half, high), Vector2(x - half, high), Vector2(x - half, low)])


## Collects one surface.
class Strip:
	const FACE: Array[int] = [0, 1, 2, 0, 2, 3]
	const FACE_BACK: Array[int] = [0, 2, 1, 0, 3, 2]

	var middle: Vector3
	var _line: PierCoasterLine
	var _points := PackedVector3Array()
	var _normals := PackedVector3Array()
	var _tangents := PackedFloat32Array()
	var _uvs := PackedVector2Array()
	var _order := PackedInt32Array()

	func _init(line: PierCoasterLine, new_middle: Vector3) -> void:
		_line = line
		middle = new_middle

	## Drags an outline along the rails. `tiles` is how many pictures go to a metre.
	func sweep(from: int, to: int, outline: PackedVector2Array, tiles: float) -> void:
		var count := _line._at.size()
		for edge: int in outline.size() - 1:
			var a := outline[edge]
			var b := outline[edge + 1]
			var out := Vector2(b.y - a.y, a.x - b.x).normalized()
			var first := _points.size()
			for i: int in range(from, to + 1):
				var k := i % count
				var right := _line._right[k]
				var up := _line._up[k]
				var way := _line._along[k]
				var at := _line._at[k] - middle
				_points.append(at + right * a.x + up * a.y)
				_points.append(at + right * b.x + up * b.y)
				for corner: float in [1.0, 0.0]:
					_normals.append(right * out.x + up * out.y)
					_tangents.append_array([way.x, way.y, way.z, 1.0])
					_uvs.append(Vector2(i * _line.step * tiles, corner))
			for i: int in to - from:
				var n := first + i * 2
				_order.append_array([n, n + 1, n + 2, n + 1, n + 3, n + 2])

	## One crosswise timber under the rails. No two are quite alike.
	func tie(distance: float) -> void:
		var luck := RandomNumberGenerator.new()
		luck.seed = int(distance * 100.0) + 7
		var frame := _line.frame(distance)
		var turned := frame.basis.rotated(frame.basis.y, luck.randf_range(-0.03, 0.03))
		var at := frame.origin - middle - frame.basis.y * 0.28 + frame.basis.x * luck.randf_range(-0.04, 0.04)
		var half := Vector3(luck.randf_range(0.9, 0.98), 0.05, 0.07)
		var row := luck.randi_range(0, 4) / 5.0
		var slide := luck.randf()
		for face: int in 6:
			var axis := face / 2
			var side := 1.0 if face % 2 == 0 else -1.0
			var across := 0 if axis != 0 else 2 # The way the grain runs.
			var other := 3 - axis - across
			var first := _points.size()
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var point := Vector3.ZERO
				point[axis] = half[axis] * side
				point[across] = half[across] * corner.x
				point[other] = half[other] * corner.y
				_points.append(at + turned * point)
				var normal := Vector3.ZERO
				normal[axis] = side
				_normals.append(turned * normal)
				var way := turned[across]
				_tangents.append_array([way.x, way.y, way.z, 1.0])
				_uvs.append(Vector2(slide + point[across] * 0.5, row + (corner.y + 1.0) * 0.09 + 0.01))
			var plain := Vector3.ZERO
			plain[across] = 1.0
			var rise := Vector3.ZERO
			rise[other] = 1.0
			for i: int in FACE if plain.cross(rise)[axis] * side < 0.0 else FACE_BACK:
				_order.append(first + i)

	func finish(mesh: ArrayMesh, material: Material) -> void:
		if _points.is_empty():
			return
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points
		arrays[Mesh.ARRAY_NORMAL] = _normals
		arrays[Mesh.ARRAY_TANGENT] = _tangents
		arrays[Mesh.ARRAY_TEX_UV] = _uvs
		arrays[Mesh.ARRAY_INDEX] = _order
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
