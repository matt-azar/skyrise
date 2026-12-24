extends "res://game/props/greenhouse/night_bloom.gd"
## A cushion of moss, 0.8 m across at size 1. By night its spore cups light up,
## and a touch sends a ring of light through them.

const KINDS := 3
const RADIUS := 0.4
const HEIGHT := 0.085

static var _cushions: Dictionary[int, ArrayMesh] = {}
static var _cups: Dictionary[int, ArrayMesh] = {}


func _grow() -> void:
	var kind := posmod(plant_seed, KINDS)
	if not _cushions.has(kind):
		_make(kind)
	var plant := pivot(Vector3.ZERO)
	plant.scale = Vector3.ONE * size
	plant.rotation.y = plant_seed * 2.3
	part(_cushions[kind], Vector3.ZERO, plant)
	_add_bloom(_cups[kind], Vector3.ZERO, plant)
	_light_energy = 0.4
	_add_light(Vector3(0, 0.3 * size, 0), 1.8)
	var wide := RADIUS * 1.6 * size
	_handle = handle("Touch the moss", Vector3(wide, 0.14 * size, wide), Vector3(0, 0.07 * size, 0), func(player: Player) -> void:
		if openness > 0.5:
			_pulse(_touched(player, 0.08 * size), RADIUS * 2.0 * size)
			sound("greenhouse_lantern", Vector3.ZERO, -16.0, randf_range(0.7, 0.8))
		else:
			sound("greenhouse_ripple", Vector3.ZERO, -26.0, 0.6)
			Captions.say(self, "Soft, damp, and warmer than it should be."))


static func _make(kind: int) -> void:
	var moss := MoonBloom.new(kind + 70)
	var lumps: Array[Vector3] = []
	for i: int in 15:
		var at := Vector2.from_angle(moss.random.randf() * TAU) * RADIUS * sqrt(moss.random.randf()) * 0.85
		lumps.append(Vector3(at.x, at.y, moss.vary(0.12, 0.035)))
	moss.cushion(RADIUS, HEIGHT, lumps, Color("4d6b2a"))
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/greenhouse/moss.gdshader")
	_cushions[kind] = moss.mesh(paint)
	var grow := func(sprout: MoonBloom, _number: int, open: float) -> void:
		var flat := Vector2.from_angle(sprout.random.randf() * TAU) * RADIUS * sqrt(sprout.random.randf()) * 0.72
		var root := Vector3(flat.x, MoonBloom.cushion_height(flat, RADIUS * 0.8, HEIGHT, lumps) - 0.006, flat.y)
		var high := sprout.vary(0.046, 0.018) * lerpf(0.45, 1.0, open)
		var top := root + Vector3(sprout.random.randfn() * 0.25, 1.0, sprout.random.randfn() * 0.25).normalized() * high
		sprout.stem([root, top], 0.0014, 0.001, Color("8a8f4e"), 3)
		var cup := sprout.vary(0.0064, 0.0018) * lerpf(0.55, 1.0, open)
		sprout.blob(top, Vector3(cup, cup * lerpf(1.3, 0.85, open), cup), Color("eef4f4"), 2, 6)
	_cups[kind] = MoonBloom.opening(kind + 3, 90, grow, MoonBloom.paint(3.2, Color("86c8ff")))
