class_name LeafCluster
## The end of a twig on the great tree: big glossy leaves around a short stem.
## There are a few kinds, each full or simple.

const DEEP := Color("2c5224")
const FRESH := Color("6f8c3a")

static var _made: Dictionary[String, ArrayMesh] = {}


static func of(kind: int, full: bool) -> ArrayMesh:
	var key := "%d %s" % [kind, full]
	if not _made.has(key):
		_made[key] = _grow(kind, full)
	return _made[key]


static func _grow(kind: int, full: bool) -> ArrayMesh:
	var flora := Flora.new(580 + kind)
	if full:
		flora.stem([Vector3.ZERO, Vector3(0, 0.05, -0.34)], 0.008, 0.004, Color("5b5a34"), 3)
	var count := 16 if full else 9
	for i: int in count:
		var part := float(i) / (count - 1)
		var turn := i * 137.5 + flora.vary(0.0, 14.0)
		var lean := lerpf(78.0, 18.0, part) + flora.vary(0.0, 9.0)
		# Leaves ring the stem, then turn their faces up to the light.
		var around := Basis(Vector3.BACK, deg_to_rad(turn)) * Basis(Vector3.RIGHT, deg_to_rad(lean))
		var way := around * Vector3.FORWARD + Vector3.UP * 0.25
		var pose := Transform3D(Basis.looking_at(way.normalized(), Vector3(0.0, 1.0, 0.25).normalized()), Vector3(0, 0.05 * part, -0.34 * part))
		var length := flora.vary(lerpf(0.27, 0.19, part), 0.03) * (1.0 if full else 1.2)
		var paint := flora.shade(DEEP.lerp(FRESH, part ** 3.0 * 0.75), 0.14)
		var profile: Array[float] = [0.0, 1.0, 0.0]
		if full:
			profile = [0.0, 0.8, 0.95, 0.0]
		flora.leaf(pose, length, length * (0.37 if full else 0.46), flora.vary(38.0, 14.0), paint, Color(0, 0, 0, 0), profile, 16.0, 0.8)
	return trimmed(flora.mesh(Flora.material(0.62)))


## The same mesh without the triangles that have no area, where leaves end in a
## point. That is a third or more of a small leaf.
static func trimmed(mesh: ArrayMesh) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var all: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for i: int in range(0, all.size(), 3):
		var a := points[all[i]]
		if (points[all[i + 1]] - a).cross(points[all[i + 2]] - a).length_squared() > 1e-14:
			kept.append_array(all.slice(i, i + 3))
	arrays[Mesh.ARRAY_INDEX] = kept
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, mesh.surface_get_material(0))
	return made
