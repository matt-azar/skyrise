extends "res://game/props/greenhouse/night_bloom.gd"
## A vine that hangs from a beam or pipe, with papery lanterns that lift their
## skirts and shine by night. The origin is where it hangs from.

const KINDS := 3
const TAPPED := 1.6

## How far the longest strand hangs down.
@export var length := 1.6
## Along x, how much of the beam it covers.
@export var width := 1.0

var _strands: Array[Node3D] = []


func _grow() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = plant_seed
	var kind := posmod(plant_seed, KINDS)
	var count := maxi(roundi(width * 5.0 * size), 2)
	# A tangle along the beam hides where the strands begin.
	var tangle := Flora.new(plant_seed + 5)
	var path: Array[Vector3] = []
	for i: int in 9:
		path.append(Vector3(lerpf(-0.5, 0.5, i / 8.0) * width, tangle.vary(-0.01, 0.02), 0.03 * sin(i * 2.4)))
	tangle.stem(path, 0.009, 0.006, Color("5a5134"), 5)
	for i: int in roundi(width * 26.0):
		var at := Vector3(tangle.random.randf_range(-0.5, 0.5) * width, tangle.vary(0.0, 0.02), tangle.vary(0, 0.03))
		_leaf(tangle, at, tangle.random.randf() * 360.0, 0.1)
	part(tangle.mesh(Flora.material(0.42)), Vector3.ZERO)
	await FloorManager.breathe(self)
	for i: int in count:
		var x := ((i + 0.5) / count - 0.5) * width + random.randf_range(-0.05, 0.05)
		var long := length * (1.0 if i == count / 2 else random.randf_range(0.45, 0.9))
		var strand := pivot(Vector3(x, 0, random.randf_range(-0.05, 0.05)))
		strand.rotation.y = random.randf() * TAU
		_strands.append(strand)
		_make_strand(strand, plant_seed * 31 + i, long)
		await FloorManager.breathe(self)
	_light_energy = 0.5
	_add_light(Vector3(0, -length * 0.55, 0), 2.8)
	_handle = handle("Tap a lantern", Vector3(width, length * 0.8, 0.3), Vector3(0, -length * 0.55, 0), func(_player: Player) -> void: _tap())


func _tap() -> void:
	sound("greenhouse_lantern", Vector3(0, -length * 0.6, 0), -8.0 if openness > 0.5 else -16.0, [0.75, 0.84, 1.0, 1.12, 1.26][randi() % 5])
	if openness > 0.5:
		_pulse(Vector3(0, -length, 0), length + width)
	for strand: Node3D in _strands:
		var sway := create_tween().set_trans(Tween.TRANS_SINE)
		var by := randf_range(0.05, 0.11)
		for swing: int in 4:
			sway.tween_property(strand, ^"rotation:x", by * (1.0 if swing % 2 == 0 else -1.0) * (1.0 - swing / 4.0), TAPPED / 4.0)
		sway.tween_property(strand, ^"rotation:x", 0.0, TAPPED / 4.0)


func _make_strand(strand: Node3D, strand_seed: int, long: float) -> void:
	var sprig := Flora.new(strand_seed)
	var path: Array[Vector3] = []
	for i: int in 9:
		var part_down := i / 8.0
		path.append(Vector3(0.035 * sin(part_down * 7.0 + strand_seed), -long * part_down, 0.035 * cos(part_down * 5.0)) * Vector3(minf(part_down * 4.0, 1.0), 1, minf(part_down * 4.0, 1.0)))
	sprig.stem(path, 0.005, 0.0022, Color("5c6438"), 4)
	for i: int in roundi(long * 13.0):
		var down := (i + 0.6) / roundi(long * 13.0)
		var at := path[mini(floori(down * 8), 7)].lerp(path[mini(floori(down * 8) + 1, 8)], fmod(down * 8, 1.0))
		_leaf(sprig, at, i * 137.5, 0.115 * (1.1 - 0.5 * down))
	part(sprig.mesh(Flora.material(0.42)), Vector3.ZERO, strand)
	var spots: Array[Vector3] = []
	var lanterns := maxi(roundi(long * 3.2), 2)
	for i: int in lanterns:
		var down := (i + 1.0) / lanterns
		var at := path[roundi(down * 8)]
		var out := Vector3(0.07, -0.035, 0).rotated(Vector3.UP, i * 2.4) if i < lanterns - 1 else Vector3(0, -0.02, 0)
		spots.append(at + out)
	var grow := func(sprout: MoonBloom, number: int, open: float) -> void:
		var root := path[roundi((number + 1.0) / lanterns * 8)]
		sprout.stem([root, root.lerp(spots[number], 0.6) + Vector3.UP * 0.012, spots[number]], 0.0018, 0.0015, Color("6f7442"), 3)
		sprout.lantern(Transform3D(Basis(Vector3.UP, number * 1.1), spots[number]), sprout.vary(0.088, 0.016), sprout.vary(0.036, 0.006), open, Color("c9d6d2"))
	_add_bloom(MoonBloom.opening(strand_seed, spots.size(), grow, MoonBloom.paint(1.9)), Vector3.ZERO, strand)


static func _leaf(sprig: Flora, at: Vector3, heading: float, long: float) -> void:
	sprig.leaf(Flora.aim(at, heading, sprig.vary(-28.0, 16.0)), sprig.vary(long, long * 0.25), long * 0.5, 46.0, sprig.shade(Color("3a5f33"), 0.16), Color("6d8a4a"), [0.12, 0.9, 1.0, 0.5, 0.0], 14.0, 0.7)
