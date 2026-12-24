extends Prop
## Growth twined along a railing. It runs along x over the railing's line, with
## the origin on the walkway under its middle.

static var _made: Dictionary[String, ArrayMesh] = {}

@export var length := 2.0
@export var high := 1.05
## Small white stars among the leaves.
@export var blooms := false
@export var kind := -1


func _ready() -> void:
	var one := kind if kind >= 0 else absi(String(name).hash()) % 3
	var key := "%.2f %.2f %s %d" % [length, high, blooms, one]
	if not _made.has(key):
		_made[key] = _grow(one)
	part(_made[key], Vector3.ZERO)


func _grow(one: int) -> ArrayMesh:
	var flora := Flora.new(400 + one)
	var half := length / 2.0
	# One stem winds along the handrail for the whole length.
	var wound: Array[Vector3] = []
	var turns := roundi(length * 9.0) * 4
	for i: int in turns / 3 + 1:
		var part := i / (turns / 3.0)
		var angle := part * length * 9.0 + one
		wound.append(Vector3(lerpf(-half, half, part), high + 0.034 * cos(angle), 0.042 * sin(angle)))
	flora.stem(wound, 0.006, 0.0045, Color("5a5a34"), 4)
	_leaves_along(flora, wound, 6, 1.1)
	# Others climb to it from the walkway, slipping in and out of the bars.
	for climber: int in roundi(length * 2.0):
		var x := (climber + 0.5) / roundi(length * 2.0) * length - half + flora.vary(0.0, 0.12)
		var drift := flora.vary(0.0, 0.42)
		var path: Array[Vector3] = []
		for i: int in 12:
			var part := i / 11.0
			path.append(Vector3(clampf(x + drift * part + 0.07 * sin(part * 9.0 + climber), -half, half), part * high, 0.036 * sin(part * 14.0 + climber * 2.0)))
		flora.stem(path, 0.0065, 0.0035, Color("5a5232"), 4)
		_leaves_along(flora, path, 4, 1.05, true)
	# A few loose ends hang over the outside.
	for i: int in roundi(length * 2.5):
		var from := Vector3(flora.random.randf_range(-half, half) * 0.95, high, -0.03)
		var reach := flora.vary(0.24, 0.12)
		var path: Array[Vector3] = [from, from + Vector3(0.02, 0.03, -0.05), from + Vector3(0.04, -reach * 0.5, -0.09), from + Vector3(0.03, -reach, -0.08)]
		flora.stem(path, 0.003, 0.0015, Color("6b7a3c"), 3)
		_leaves_along(flora, path, 3, 0.85, true)
	return LeafCluster.trimmed(flora.mesh(Flora.material(0.55)))


## Leaves at each point of a path, facing out from the railing on both sides.
func _leaves_along(flora: Flora, path: Array[Vector3], each: int, big: float, simple := false) -> void:
	var profile: Array[float] = [0.0, 1.0, 0.7, 0.0]
	if simple:
		profile = [0.0, 1.0, 0.0]
	for i: int in path.size():
		for one: int in each:
			var side := 1.0 if (i + one) % 2 == 0 else -1.0
			var at := path[i] + Vector3(flora.vary(0.0, 0.045), flora.vary(0.0, 0.03), 0)
			var size := flora.vary(0.085, 0.02) * big
			var heading := (180.0 if side > 0.0 else 0.0) + flora.vary(0.0, 70.0)
			flora.leaf(Flora.aim(at, heading, flora.vary(22.0, 30.0)), size, size * 0.8, flora.vary(48.0, 18.0), flora.shade(Color("33682f"), 0.16), Color(0, 0, 0, 0), profile, 14.0, 0.7)
			if blooms and flora.random.randf() < 0.035:
				flora.flower(Transform3D(Basis.from_euler(Vector3(side * 1.1, flora.vary(0.0, 0.8), 0)), at + Vector3(0, 0.03, side * 0.055)), 5, 0.026, 0.014, 0.95, Color("f1eee0"), Color("d9c869"))
