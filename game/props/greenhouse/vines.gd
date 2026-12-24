extends Prop
## A curtain of trailing vines. The prop's origin is the edge it hangs from, so
## give it a height with "y". The curtain runs along x.

const SPACING := 0.085

static var _made: Dictionary[String, ArrayMesh] = {}

@export var width := 1.6
## How far the longest strands reach down.
@export var length := 1.6
## Pale bells among the leaves, for the crown.
@export var blooms := false
@export var kind := -1


func _ready() -> void:
	var one := kind if kind >= 0 else absi(String(name).hash()) % 3
	var key := "%.2f %.2f %s %d" % [width, length, blooms, one]
	if not _made.has(key):
		_made[key] = _grow(one)
	part(_made[key], Vector3.ZERO)


func _grow(one: int) -> ArrayMesh:
	var flora := Flora.new(300 + one)
	var strands := maxi(3, roundi(width / SPACING))
	for i: int in strands:
		var across := (float(i) + 0.5) / strands - 0.5
		var x := across * width + flora.vary(0.0, 0.03)
		var z := flora.vary(0.0, 0.05)
		# Long and short strands mix, a little longer to one side.
		var reach := length * clampf(0.42 + 0.3 * sin(i * 2.4 + one) + 0.18 * sin(i * 0.7 + one * 2.0) + flora.vary(0.0, 0.14), 0.16, 1.0)
		var points: Array[Vector3] = [Vector3(x, 0.03, z - 0.07), Vector3(x, 0.05, z)]
		var knots := maxi(2, roundi(reach / 0.09))
		var turn := flora.vary(0.0, 180.0)
		for knot: int in knots:
			var part := float(knot + 1) / knots
			var at := Vector3(x + 0.022 * sin(part * reach * 5.0 + i), -part * reach, z + 0.04 * minf(part * 4.0, 1.0) + 0.022 * cos(part * reach * 4.0 + i * 2.0))
			if knot % 2 == 1 or knot == knots - 1:
				points.append(at)
			turn += 137.5
			var size := lerpf(0.12, 0.055, part) * flora.vary(1.0, 0.2)
			var green := flora.shade(Color("356b2e").lerp(Color("7da24a"), part * part * 0.8), 0.12)
			for side: float in [0.0, 180.0]:
				if side > 0.0 and flora.random.randf() < 0.3:
					continue
				flora.leaf(Flora.aim(at, turn + side, flora.vary(-22.0, 22.0)), size, size * 0.72, flora.vary(55.0, 15.0), green, Color(0, 0, 0, 0), [0.0, 1.0, 0.0], 14.0, 1.0)
			if blooms and flora.random.randf() < 0.13:
				flora.flower(Transform3D(Basis.from_euler(Vector3(PI + flora.vary(0.0, 0.4), deg_to_rad(turn), 0)), at + Vector3(0, -0.02, 0.03)), 5, 0.05, 0.03, 0.4, Color("d5e0f4"), Color("f2ecc4"))
		flora.stem(points, 0.0032, 0.0014, Color("5b6b34"), 3)
	# A thick ruff hides where the strands begin.
	for i: int in roundi(width * 34.0):
		var at := Vector3(flora.random.randf_range(-0.5, 0.5) * width, flora.random.randf_range(-0.05, 0.07), flora.random.randf_range(-0.07, 0.06))
		var size := flora.vary(0.105, 0.025)
		flora.leaf(Flora.aim(at, 180.0 + flora.vary(0.0, 85.0), flora.vary(15.0, 35.0)), size, size * 0.75, flora.vary(60.0, 20.0), flora.shade(Color("356b2e"), 0.18), Color(0, 0, 0, 0), [0.0, 1.0, 0.8, 0.0], 14.0, 0.8)
	return LeafCluster.trimmed(flora.mesh(Flora.material(0.55)))
