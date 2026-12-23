class_name Rockwork
extends RefCounted
## Rock grown from rough blocks: their distance field, bent and pitted by noise,
## then skinned. Only the sculptor uses it.

var blocks: Array[Array] = [] # Middle, half size, turn, roundness.
var holes: Array[Array] = [] # Middle, radii.
## Meters the big and small lumps stand out.
var lumps := 0.24
var pits := 0.09
var melt := 0.22 # How softly blocks run together.
## Rock stays out of here: function of a point, giving its distance to the rock's limit.
var limit := Callable()
## More rock here: function of a point, giving meters.
var extra := Callable()

var _big := FastNoiseLite.new()
var _small := FastNoiseLite.new()
var _cells := FastNoiseLite.new()


func _init(seed_number: int, scale := 1.0) -> void:
	_big.seed = seed_number
	_big.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_big.frequency = 0.75 / scale
	_big.fractal_octaves = 2
	_small.seed = seed_number + 1
	_small.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_small.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_small.frequency = 1.9 / scale
	_small.fractal_octaves = 2
	_cells.seed = seed_number + 2
	_cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	_cells.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	_cells.frequency = 2.3 / scale
	_cells.fractal_type = FastNoiseLite.FRACTAL_NONE


func block(at: Vector3, half: Vector3, turn := Vector3.ZERO, roundness := 0.12) -> void:
	blocks.append([at, half - Vector3.ONE * roundness, Basis.from_euler(turn).inverse(), roundness])


func hole(at: Vector3, radii: Vector3) -> void:
	holes.append([at, radii])


func distance(p: Vector3) -> float:
	var result := 9.0
	for one: Array in blocks:
		var local: Vector3 = one[2] * (p - one[0])
		var q := local.abs() - (one[1] as Vector3)
		var d := q.max(Vector3.ZERO).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0) - float(one[3])
		var h := maxf(melt - absf(result - d), 0.0) / melt
		result = minf(result, d) - h * h * melt * 0.25
	if result < 0.9:
		if extra.is_valid():
			result -= extra.call(p)
		# Beds of rock lie flat, so the noise is squeezed upright.
		var squeezed := p * Vector3(1.0, 1.9, 1.0)
		result += _big.get_noise_3dv(squeezed) * lumps * 1.6
		result -= _small.get_noise_3dv(squeezed) * pits
		result += (_cells.get_noise_3dv(p) + 0.55) * pits * 1.7
	for one: Array in holes:
		var local := (p - (one[0] as Vector3)) / (one[1] as Vector3)
		var size: Vector3 = one[1]
		var d := (local.length() - 1.0) * minf(size.x, minf(size.y, size.z))
		result = maxf(result, -d)
	if limit.is_valid():
		result = maxf(result, limit.call(p))
	return result


## Skins the rock inside a box. `keep` gets a point and says if it is wanted,
## `tint` gets a point and its normal and returns [color, shine].
func skin(clay: Clay, space: AABB, step: float, keep: Callable, tint: Callable) -> void:
	var n := Vector3i((space.size / step).ceil()) + Vector3i.ONE
	var gap := space.size / Vector3(n - Vector3i.ONE)
	var values := PackedFloat32Array()
	values.resize(n.x * n.y * n.z)
	var over_y := n.x
	var over_z := n.x * n.y
	var index := 0
	for z: int in n.z:
		for y: int in n.y:
			for x: int in n.x:
				values[index] = distance(space.position + Vector3(x, y, z) * gap)
				index += 1
	var corner_of := PackedInt32Array()
	corner_of.resize(values.size())
	corner_of.fill(-1)
	const EDGES: Array[Vector2i] = [
		Vector2i(0, 1), Vector2i(2, 3), Vector2i(4, 5), Vector2i(6, 7), Vector2i(0, 2), Vector2i(1, 3),
		Vector2i(4, 6), Vector2i(5, 7), Vector2i(0, 4), Vector2i(1, 5), Vector2i(2, 6), Vector2i(3, 7),
	]
	var steps := PackedInt32Array([0, 1, over_y, over_y + 1, over_z, over_z + 1, over_z + over_y, over_z + over_y + 1])
	var v := PackedFloat32Array()
	v.resize(8)
	for z: int in n.z - 1:
		for y: int in n.y - 1:
			for x: int in n.x - 1:
				var first := z * over_z + y * over_y + x
				var inside := 0
				for i: int in 8:
					v[i] = values[first + steps[i]]
					if v[i] < 0.0:
						inside += 1
				if inside == 0 or inside == 8:
					continue
				var sum := Vector3.ZERO
				var count := 0
				for edge: Vector2i in EDGES:
					var a := v[edge.x]
					var b := v[edge.y]
					if (a < 0.0) != (b < 0.0):
						var from := Vector3(edge.x & 1, (edge.x >> 1) & 1, edge.x >> 2)
						var to := Vector3(edge.y & 1, (edge.y >> 1) & 1, edge.y >> 2)
						sum += from.lerp(to, a / (a - b))
						count += 1
				var p := space.position + (Vector3(x, y, z) + sum / count) * gap
				if not keep.call(p):
					continue
				var e := step * 0.6
				var normal := Vector3(
						distance(p + Vector3(e, 0, 0)) - distance(p - Vector3(e, 0, 0)),
						distance(p + Vector3(0, e, 0)) - distance(p - Vector3(0, e, 0)),
						distance(p + Vector3(0, 0, e)) - distance(p - Vector3(0, 0, e))).normalized()
				var look: Array = tint.call(p, normal)
				clay.shine = look[1]
				corner_of[first] = clay.corner(p, normal, look[0])
	for z: int in range(1, n.z - 1):
		for y: int in range(1, n.y - 1):
			for x: int in range(1, n.x - 1):
				var at := z * over_z + y * over_y + x
				var here := values[at] < 0.0
				if (values[at + 1] < 0.0) != here:
					_quad(clay, corner_of, at, over_y, over_z, Vector3.RIGHT if here else Vector3.LEFT)
				if (values[at + over_y] < 0.0) != here:
					_quad(clay, corner_of, at, 1, over_z, Vector3.UP if here else Vector3.DOWN)
				if (values[at + over_z] < 0.0) != here:
					_quad(clay, corner_of, at, 1, over_y, Vector3.BACK if here else Vector3.FORWARD)
	_drop_crumbs(clay)


## Drops crumbs of rock that hang loose in the water.
func _drop_crumbs(clay: Clay) -> void:
	const SMALL := 220 # Triangles.
	var parent := PackedInt32Array(range(clay.points.size()))
	var find := func(i: int) -> int:
		while parent[i] != i:
			parent[i] = parent[parent[i]]
			i = parent[i]
		return i
	for i: int in range(0, clay.indices.size(), 3):
		var root: int = find.call(clay.indices[i])
		parent[find.call(clay.indices[i + 1])] = root
		parent[find.call(clay.indices[i + 2])] = root
	var sizes: Dictionary[int, int] = {}
	for i: int in range(0, clay.indices.size(), 3):
		var root: int = find.call(clay.indices[i])
		sizes[root] = sizes.get(root, 0) + 1
	var kept := PackedInt32Array()
	for i: int in range(0, clay.indices.size(), 3):
		if sizes[find.call(clay.indices[i])] >= SMALL:
			kept.append_array(clay.indices.slice(i, i + 3))
	clay.indices = kept


func _quad(clay: Clay, corner_of: PackedInt32Array, at: int, one: int, two: int, out: Vector3) -> void:
	var a := corner_of[at]
	var b := corner_of[at - one]
	var c := corner_of[at - one - two]
	var d := corner_of[at - two]
	if a < 0 or b < 0 or c < 0 or d < 0:
		return
	clay.triangle(a, b, c, out)
	clay.triangle(a, c, d, out)
