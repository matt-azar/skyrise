extends "res://game/props/greenhouse/night_bloom.gd"
## A low, trailing clump of moonflower. Furled by day; by night its white
## trumpets open and shine. About a meter across at size 1.

const FLOWERS := 8
const KINDS := 4 # Seeds that differ. Clumps share their meshes.

static var _leaves: Dictionary[int, ArrayMesh] = {}
static var _trumpets: Dictionary[int, ArrayMesh] = {}


func _grow() -> void:
	var kind := posmod(plant_seed, KINDS)
	if not _leaves.has(kind):
		_make(kind)
	var plant := pivot(Vector3.ZERO)
	plant.scale = Vector3.ONE * size
	plant.rotation.y = plant_seed * 1.7
	part(_leaves[kind], Vector3.ZERO, plant)
	_add_bloom(_trumpets[kind], Vector3.ZERO, plant)
	_add_light(Vector3(0, 0.55 * size, 0), 2.6)
	_handle = handle("Smell the flowers", Vector3(0.7, 0.45, 0.7) * size, Vector3(0, 0.3 * size, 0), func(_player: Player) -> void:
		if openness > 0.5:
			_pulse(Vector3(0, 0.35 * size, 0), 1.0 * size)
			sound("greenhouse_lantern", Vector3.ZERO, -22.0, 1.5)
			Captions.say(self, "Cold cream, cut lemon, and somebody's good coat.")
		else:
			Captions.say(self, "Nothing yet. The buds are shut tight."))


## Leaves and flowers come from the same stems, so one plan serves both.
static func _make(kind: int) -> void:
	var sprig := Flora.new(kind + 40)
	var tops: Array[Transform3D] = []
	const STEMS := 11
	for i: int in STEMS:
		var heading := 360.0 * i / STEMS + sprig.vary(0, 14)
		var out := Vector3(0, 0, -1).rotated(Vector3.UP, deg_to_rad(heading))
		var reach := sprig.vary(0.34, 0.12)
		var top := sprig.vary(0.36, 0.1)
		var path: Array[Vector3] = [out * 0.04, out * reach * 0.35 + Vector3.UP * top * 0.75, out * reach * 0.7 + Vector3.UP * top, out * reach * 1.05 + Vector3.UP * top * 0.72]
		sprig.stem(path, 0.007, 0.003, Color("5b6b3c"), 4)
		for j: int in 6:
			var along := 0.22 + 0.76 * j / 5.0
			var spot := path[mini(floori(along * 3), 2)].lerp(path[mini(floori(along * 3) + 1, 3)], fmod(along * 3, 1.0))
			_heart(sprig, spot, heading + (70 if j % 2 == 0 else -70) + sprig.vary(0, 25), sprig.vary(0.13, 0.035))
		if tops.size() < FLOWERS:
			var lean := Basis.from_euler(Vector3(deg_to_rad(sprig.vary(-34, 14)), deg_to_rad(heading), 0))
			tops.append(Transform3D(lean, path[2].lerp(path[1], 0.25)))
	_leaves[kind] = sprig.mesh(Flora.material(0.4))
	var grow := func(sprout: MoonBloom, number: int, open: float) -> void:
		var length := sprout.vary(0.17, 0.03)
		sprout.trumpet(tops[number], length, sprout.vary(0.082, 0.012), open, Color("ccd6e8"))
	_trumpets[kind] = MoonBloom.opening(kind + 9, tops.size(), grow, MoonBloom.paint(1.7))


## A heart-shaped leaf on a short stalk, tilted to show its face.
static func _heart(sprig: Flora, at: Vector3, heading: float, length: float) -> void:
	var stalk := Flora.aim(at, heading, 35.0) * Vector3(0, 0, -length * 0.45)
	sprig.stem([at, stalk], 0.0025, 0.002, Color("66753f"), 3)
	sprig.leaf(Flora.aim(stalk, heading, sprig.vary(2.0, 12.0), sprig.vary(0, 14)), length, length * 0.95, 42.0, sprig.shade(Color("33592f"), 0.16), Color("5c7f45"), [0.5, 1.0, 0.82, 0.42, 0.0], 13.0, 0.5)
