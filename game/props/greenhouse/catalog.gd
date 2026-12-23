class_name GreenhousePlants
## Every ordinary plant in the greenhouse, grown from numbers.
##
##   var fern := GreenhousePlants.grow("boston_fern", 4)       # A Mesh, one draw.
##   part(fern, Vector3.ZERO)
##
## A plant stands on y = 0 at its natural size. Copies share their meshes: there
## are VARIANTS different ones of each kind, picked by the seed.

const VARIANTS := 3

## gloss: how shiny. cut: its leaves need cutting out. pot: how wide a pot it
## wants, as a radius.
const KINDS: Dictionary[String, Dictionary] = {
	"boston_fern": {"gloss": 0.3, "cut": true, "pot": 0.13},
	"maidenhair": {"gloss": 0.25, "cut": true, "pot": 0.1},
	"birdsnest_fern": {"gloss": 0.6, "cut": false, "pot": 0.14},
	"tree_fern": {"gloss": 0.3, "cut": true, "pot": 0.24},
	"ghost_fern": {"gloss": 0.35, "cut": true, "pot": 0.12},
	"monstera": {"gloss": 0.6, "cut": true, "pot": 0.17},
	"calathea": {"gloss": 0.5, "cut": false, "pot": 0.13},
	"hosta": {"gloss": 0.35, "cut": false, "pot": 0.15},
	"philodendron": {"gloss": 0.62, "cut": false, "pot": 0.14},
	"banana": {"gloss": 0.45, "cut": true, "pot": 0.23},
	"bird_of_paradise": {"gloss": 0.45, "cut": false, "pot": 0.2},
	"anthurium": {"gloss": 0.72, "cut": false, "pot": 0.12},
	"bromeliad": {"gloss": 0.55, "cut": false, "pot": 0.11},
	"croton": {"gloss": 0.65, "cut": false, "pot": 0.14},
	"moth_orchid": {"gloss": 0.4, "cut": false, "pot": 0.08},
	"slipper_orchid": {"gloss": 0.5, "cut": false, "pot": 0.07},
	"begonia": {"gloss": 0.5, "cut": true, "pot": 0.12},
	"hydrangea": {"gloss": 0.3, "cut": true, "pot": 0.18},
	"foxglove": {"gloss": 0.25, "cut": false, "pot": 0.13},
	"lily": {"gloss": 0.4, "cut": false, "pot": 0.12},
	"iris": {"gloss": 0.3, "cut": false, "pot": 0.12},
	"papyrus": {"gloss": 0.3, "cut": false, "pot": 0.16},
	"grass": {"gloss": 0.3, "cut": false, "pot": 0.1},
	"moss": {"gloss": 0.12, "cut": false, "pot": 0.16},
	"liverwort": {"gloss": 0.5, "cut": false, "pot": 0.16},
	"barrel_cactus": {"gloss": 0.25, "cut": false, "pot": 0.17},
	"column_cactus": {"gloss": 0.25, "cut": false, "pot": 0.14},
	"prickly_pear": {"gloss": 0.25, "cut": false, "pot": 0.14},
	"agave": {"gloss": 0.25, "cut": false, "pot": 0.16},
	"aloe": {"gloss": 0.4, "cut": false, "pot": 0.12},
	"echeveria": {"gloss": 0.3, "cut": false, "pot": 0.1},
	"euphorbia": {"gloss": 0.35, "cut": false, "pot": 0.13},
	"living_stones": {"gloss": 0.2, "cut": true, "pot": 0.08},
	"air_plant": {"gloss": 0.2, "cut": false, "pot": 0.06},
	"pitcher_plant": {"gloss": 0.55, "cut": false, "pot": 0.12},
	"pothos": {"gloss": 0.55, "cut": false, "pot": 0.12},
	"spider_plant": {"gloss": 0.45, "cut": true, "pot": 0.11},
	"jasmine": {"gloss": 0.4, "cut": true, "pot": 0.12},
	"dusty_miller": {"gloss": 0.1, "cut": true, "pot": 0.11},
	"lambs_ear": {"gloss": 0.08, "cut": true, "pot": 0.11},
	"gentian": {"gloss": 0.35, "cut": false, "pot": 0.09},
	"saxifrage": {"gloss": 0.3, "cut": true, "pot": 0.09},
}

const GREEN := Color("4d7a3a")
const DEEP := Color("35602f")
const BARK := Color("5a4632")

static var _grown: Dictionary[String, ArrayMesh] = {}


## `lite` is the same plant with about half the triangles, for crowds.
static func grow(kind: String, seed: int, size := 1.0, lite := false) -> ArrayMesh:
	var which := posmod(seed, VARIANTS)
	var key := "%s %d %.2f %s" % [kind, which, size, lite]
	if not _grown.has(key):
		if not KINDS.has(kind):
			push_error("There is no greenhouse plant called " + kind)
			return ArrayMesh.new()
		var plant := GreenhouseFoliage.new(hash(kind) + which * 7919)
		plant.lite = lite
		Callable(GreenhousePlants, "_" + kind).call(plant)
		_grown[key] = plant.finish(KINDS[kind].gloss, KINDS[kind].cut, size)
	return _grown[key]


static func kinds() -> Array[String]:
	return KINDS.keys()


## The radius of a pot that suits a plant of this kind and size.
static func pot_radius(kind: String, size := 1.0) -> float:
	return float(KINDS[kind].pot) * size



# Ferns

static func _boston_fern(b: GreenhouseFoliage) -> void:
	b.pattern(GreenhouseFoliage.FERN, 27)
	for i: int in 30:
		var inner := i / 30.0
		var length := b.vary(lerpf(0.56, 0.3, inner), 0.06)
		b.broad(Flora.aim(Vector3.ZERO, i * 137.5, lerpf(38.0, 82.0, inner) + b.vary(0, 6), b.vary(0, 14)), length, 0.095, b.vary(105, 20),
				b.shade(Color("4e8138")), [0.1, 0.72, 1.0, 1.0, 0.95, 0.82, 0.6, 0.34, 0.05], 9, 1, -6.0, 0, 0, Color("7ea64c"))


static func _maidenhair(b: GreenhouseFoliage) -> void:
	b.drift = 0.3
	for i: int in 9 if b.lite else 16:
		var heading := i * 137.5
		var rise := b.vary(62, 16)
		var length := b.vary(0.24, 0.06)
		var tip := b.stalk(Vector3.ZERO, heading, rise, length, 40, 0.0016, 0.0009, Color("2a1712"), 3, 3)
		for sprig: int in 3:
			var side := sprig - 1.0
			var from := tip.origin
			var twig := b.stalk(from, heading + side * 40.0, 22.0 - absf(side) * 6.0, b.vary(0.1, 0.02), 55, 0.0009, 0.0005, Color("2a1712"), 2, 3)
			b.pattern(GreenhouseFoliage.FAN)
			for n: int in 8:
				var part := (n + 1) / 8.0
				var at := from.lerp(twig.origin, part) + Vector3.UP * 0.014 * sin(part * PI)
				var turn := heading + side * 40.0 + (0.0 if n == 7 else (62.0 if n % 2 == 0 else -62.0))
				b.broad(Flora.aim(at, turn, b.vary(-8, 16), b.vary(0, 18)), b.vary(0.029, 0.005), 0.036, 18, b.shade(Color("7fae52"), 0.14),
						[1.0, 1.0], 1, 1, 6.0)


static func _birdsnest_fern(b: GreenhouseFoliage) -> void:
	b.pattern(GreenhouseFoliage.VEINED, 34)
	for i: int in 17:
		var inner := i / 17.0
		var length := b.vary(lerpf(0.56, 0.26, inner), 0.05)
		b.broad(Flora.aim(Vector3(0, 0.01, 0), i * 137.5, lerpf(34, 74, inner)), length, length * 0.2 + 0.015, b.vary(42, 12), b.shade(Color("5f9a3c"), 0.06),
				[0.35, 0.7, 0.95, 1.0, 0.95, 0.75, 0.0], 11, 1, 14.0, 0, 0.022, Color("86b84e"))
	for i: int in 6: # The brown heart it is named for.
		b.spine(Vector3(0, 0.02, 0), Flora.aim(Vector3(0, 0.02, 0), i * 60, 70) * Vector3(0, 0, -0.07), 0.02, Color("4a3018"))


static func _tree_fern(b: GreenhouseFoliage) -> void:
	var tall := b.vary(1.0, 0.14)
	var lean := b.vary(0, 0.06)
	b.pattern(GreenhouseFoliage.ROUGH, -75)
	var path: Array[Vector3] = []
	var radii: Array[float] = []
	for i: int in 7:
		var part := i / 6.0
		path.append(Vector3(lean * part * part, tall * part, 0))
		radii.append(lerpf(0.115, 0.07, part) + (0.015 if i == 6 else 0.0) + b.vary(0, 0.006))
	b.pipe(path, radii, Color("3a281b"), Color("5a3c24"), 10)
	var top := path[6]
	b.pattern()
	for i: int in 46: # The stubs of fronds that fell.
		var part := b.random.randf_range(0.12, 0.98)
		var way := Vector3.BACK.rotated(Vector3.UP, i * 2.4)
		var foot := Vector3(lean * part * part, tall * part, 0) + way * lerpf(0.105, 0.065, part)
		b.spine(foot, foot + way * 0.035 + Vector3.UP * 0.06, 0.026, Color("33221a"), Color("6e4a2a"))
	b.pattern(GreenhouseFoliage.FINE_FERN, 22)
	for i: int in 17:
		var inner := i / 17.0
		b.broad(Flora.aim(top, i * 137.5, lerpf(22, 66, inner)), b.vary(lerpf(1.02, 0.62, inner), 0.08), lerpf(0.4, 0.26, inner), b.vary(72, 12), b.shade(Color("437a35")),
				[0.12, 0.55, 0.88, 1.0, 0.92, 0.7, 0.4, 0.04], 11, 2, -10.0, 0, 0, Color("6f9c48"))
	b.pattern(GreenhouseFoliage.ROUGH, 220)
	for i: int in 4: # New fronds, still rolled up.
		_crozier(b, top, i * 95.0 + 20.0, b.vary(0.2, 0.05), 0.009, Color("6b5a34"))


static func _crozier(b: GreenhouseFoliage, at: Vector3, heading: float, tall: float, thick: float, color: Color) -> void:
	var pose := Flora.aim(at, heading, 84)
	var path: Array[Vector3] = [at]
	var radii: Array[float] = [thick]
	for i: int in 16:
		var part := i / 15.0
		pose = pose * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-4.0 if i < 4 else -34.0 - part * 14.0)), Vector3(0, 0, -(tall / 4.0 if i < 4 else tall * lerpf(0.13, 0.035, part))))
		path.append(pose.origin)
		radii.append(thick * lerpf(1.0, 0.55, part))
	b.pipe(path, radii, color, Color("7d9a45"), 5)


static func _ghost_fern(b: GreenhouseFoliage) -> void:
	b.pattern(GreenhouseFoliage.FINE_FERN, 16)
	for i: int in 17:
		var inner := i / 17.0
		b.broad(Flora.aim(Vector3.ZERO, i * 137.5, lerpf(26, 70, inner)), b.vary(lerpf(0.42, 0.24, inner), 0.04), 0.15, b.vary(62, 14), b.shade(Color("93a99c"), 0.06),
				[0.05, 0.4, 0.95, 1.0, 0.85, 0.6, 0.32, 0.03], 8, 1, -8.0, 0, 0, Color("c3d0c6"))


# The jungle

static func _monstera(b: GreenhouseFoliage) -> void:
	b.drift = 0.35
	for i: int in 11:
		var inner := i / 11.0
		var heading := i * 137.5 + b.vary(0, 12)
		var length := b.vary(lerpf(0.3, 0.38, inner), 0.03)
		b.pattern()
		var tip := b.stalk(Vector3(0, 0.02, 0).rotated(Vector3.UP, i), heading, lerpf(38, 80, inner), lerpf(0.34, 0.68, inner), 26, 0.008, 0.005, Color("5c8a3e"), 4, 5)
		b.pattern(GreenhouseFoliage.MONSTERA, 6)
		b.broad(Flora.aim(tip.origin, heading, b.vary(-24, 10), b.vary(0, 12)), length, length * 0.96, 34, b.shade(Color("2f6b30"), 0.06),
				[0.62, 0.96, 1.0, 0.9, 0.7, 0.4, 0.0], 8, 3, 9.0, 0.24, 0.012, Color("3d7a36"))
	b.pattern()
	for i: int in 3: # A new leaf, rolled, and two roots looking for a way out.
		if i == 0:
			b.stalk(Vector3.ZERO, 50, 86, 0.66, 8, 0.008, 0.001, Color("8db856"), 4, 5)
		else:
			b.stalk(Vector3(0, 0.08, 0), i * 130.0, 15, 0.26, 95, 0.004, 0.003, Color("7d6a48"), 5, 4)


static func _calathea(b: GreenhouseFoliage) -> void:
	b.drift = 0.25
	for i: int in 20:
		var inner := i / 20.0
		var heading := i * 137.5
		var length := b.vary(0.25, 0.03)
		b.pattern()
		var tip := b.stalk(Vector3.ZERO, heading, lerpf(42, 84, inner), lerpf(0.14, 0.34, inner), 14, 0.0035, 0.003, Color("6b3a3c"), 2, 3)
		b.pattern(GreenhouseFoliage.CALATHEA, 9)
		b.broad(Flora.aim(tip.origin, heading, lerpf(8, 50, inner) + b.vary(0, 8), b.vary(0, 10)), length, length * 0.47, 36, b.shade(Color("79a45c"), 0.05),
				[0.18, 0.76, 0.98, 1.0, 0.86, 0.52, 0.0], 7, 2, 10.0, 0.0, 0.012)


static func _hosta(b: GreenhouseFoliage) -> void:
	b.drift = 0.2
	for i: int in 23:
		var inner := i / 23.0
		var heading := i * 137.5
		var length := b.vary(lerpf(0.22, 0.15, inner), 0.02)
		b.pattern()
		var tip := b.stalk(Vector3.ZERO, heading, lerpf(30, 80, inner), lerpf(0.17, 0.26, inner), 24, 0.005, 0.0035, Color("7f9f62"), 2, 3)
		b.pattern(GreenhouseFoliage.CREAM_EDGE, i)
		b.broad(Flora.aim(tip.origin, heading, lerpf(-6, 32, inner)), length, length * 0.74, 48, b.shade(Color("48735a"), 0.06), GreenhouseFoliage.HEART, 6, 2, 13.0, 0.13, 0.012)


static func _philodendron(b: GreenhouseFoliage) -> void:
	b.drift = 0.3
	for i: int in 19:
		var inner := i / 19.0
		var heading := i * 137.5 + b.vary(0, 10)
		var length := b.vary(0.2, 0.03)
		b.pattern()
		var tip := b.stalk(Vector3(0, 0.12 * inner, 0), heading, lerpf(24, 78, inner), lerpf(0.2, 0.3, inner), 26, 0.004, 0.003, Color("7c4a38"), 3, 4)
		b.pattern(GreenhouseFoliage.VEINED, 8)
		var young := i > 16
		b.broad(Flora.aim(tip.origin, heading, b.vary(-28, 12), b.vary(0, 12)), length, length * 0.72, 30, Color("8a4a30") if young else b.shade(Color("356b38"), 0.07), GreenhouseFoliage.HEART,
				6, 2, 13.0, 0.2, 0.01)


static func _banana(b: GreenhouseFoliage) -> void:
	var tall := b.vary(0.9, 0.1)
	b.pattern(GreenhouseFoliage.LONG_VEINS, 9)
	b.pipe([Vector3.ZERO, Vector3(0, tall * 0.4, 0), Vector3(0.01, tall * 0.8, 0), Vector3(0.015, tall, 0)], [0.075, 0.06, 0.05, 0.035], Color("7d6a44"), Color("8fae5a"), 10)
	b.drift = 0.3
	for i: int in 9:
		var inner := i / 9.0
		var heading := i * 137.5 + b.vary(0, 10)
		b.pattern()
		var tip := b.stalk(Vector3(0.012, tall * lerpf(0.86, 0.99, inner), 0), heading, lerpf(48, 80, inner), 0.24, 16, 0.017, 0.009, Color("93b25c"), 3, 5)
		b.pattern(GreenhouseFoliage.TORN, 34 + i)
		b.broad(tip, b.vary(lerpf(0.98, 0.72, inner), 0.08), 0.35, lerpf(98, 48, inner), b.shade(Color("5c9440"), 0.06),
				[0.35, 0.9, 1.0, 1.0, 0.96, 0.8, 0.0], 12, 2, 14.0, 0.02, 0.008, Color("7fae4a"))
	b.pattern(GreenhouseFoliage.LONG_VEINS, 3)
	b.pipe([Vector3(0.015, tall, 0), Vector3(0.02, tall + 0.3, 0), Vector3(0.04, tall + 0.62, 0)], [0.018, 0.02, 0.002], Color("9ec263"), Color("b5d270"), 6)


static func _bird_of_paradise(b: GreenhouseFoliage) -> void:
	b.drift = 0.35
	for i: int in 13:
		var inner := i / 13.0
		var heading := i * 137.5
		b.pattern()
		var tip := b.stalk(Vector3(0.05, 0, 0).rotated(Vector3.UP, i * 2.4), heading, lerpf(58, 84, inner), lerpf(0.42, 0.72, inner), 14, 0.009, 0.006, Color("6d9358"), 4, 5)
		b.pattern(GreenhouseFoliage.VEINED, 22)
		b.broad(tip, b.vary(0.38, 0.04), 0.145, 30, b.shade(Color("4b7c56"), 0.05), [0.25, 0.85, 1.0, 0.94, 0.74, 0.45, 0.0], 8, 1, 22.0, 0, 0.01)
	for i: int in 3:
		var heading := i * 128.0 + b.vary(20, 20)
		b.pattern()
		var tip := b.stalk(Vector3.ZERO, heading, 79, b.vary(0.92, 0.06), 12, 0.009, 0.007, Color("6d9358"), 4, 5, Color("8a7a4c"))
		var beak := Flora.aim(tip.origin, heading, 14)
		var path: Array[Vector3] = [tip.origin - Vector3.UP * 0.02, beak * Vector3(0, 0, -0.03), beak * Vector3(0, 0.005, -0.1), beak * Vector3(0, 0.0, -0.2)]
		b.pipe(path, [0.007, 0.017, 0.013, 0.001], Color("6c8a4e"), Color("b03a3a"), 6)
		for flower: int in 3:
			var foot := beak * Vector3(0, 0.014, -0.035 - flower * 0.026)
			for sepal: int in 3:
				b.broad(Flora.aim(foot, heading + (sepal - 1) * 34.0, 92.0 - flower * 21.0 + b.vary(0, 8), 0), 0.125, 0.032, -14, b.shade(Color("ee7f14"), 0.05),
						[0.35, 0.9, 1.0, 0.7, 0.0], 4, 1, 24.0, 0, 0, Color("f7a624"))
			b.broad(Flora.aim(foot, heading, 58.0 - flower * 18.0), 0.095, 0.015, 0, Color("2b3fa8"), [0.5, 0.6, 1.0, 0.9, 0.0], 3, 1, 24.0, 0, 0, Color("3d56c8"))


static func _anthurium(b: GreenhouseFoliage) -> void:
	b.drift = 0.25
	for i: int in 15:
		var inner := i / 15.0
		var heading := i * 137.5
		var length := b.vary(0.19, 0.025)
		b.pattern()
		var tip := b.stalk(Vector3.ZERO, heading, lerpf(34, 78, inner), lerpf(0.2, 0.3, inner), 20, 0.0035, 0.003, Color("56803c"), 3, 4)
		b.pattern(GreenhouseFoliage.VEINED, 7)
		b.broad(Flora.aim(tip.origin, heading, b.vary(-26, 10), b.vary(0, 10)), length, length * 0.72, 26, b.shade(Color("2c6331"), 0.06), GreenhouseFoliage.HEART, 6, 2, 10.0, 0.24, 0.006)
	for i: int in 6:
		var heading := i * 137.5 + 60.0
		b.pattern()
		var tip := b.stalk(Vector3.ZERO, heading, b.vary(72, 9), b.vary(0.42, 0.05), 14, 0.003, 0.0028, Color("6a8a44"), 4, 4, Color("8a5040"))
		b.pattern(GreenhouseFoliage.VEINED, 5)
		var pose := Flora.aim(tip.origin, heading, 46)
		b.broad(pose, 0.115, 0.1, 22, b.shade(Color("c01820"), 0.05), GreenhouseFoliage.HEART, 6, 2, 9.0, 0.24, 0.01, Color("d82a28"))
		b.pattern(GreenhouseFoliage.ROUGH, 700)
		b.pipe([pose.origin, pose * Vector3(0, 0.03, -0.016), pose * Vector3(0, 0.066, -0.03)], [0.0048, 0.0044, 0.002], Color("e8b848"), Color("f2dc90"), 6)


static func _bromeliad(b: GreenhouseFoliage) -> void:
	b.pattern(GreenhouseFoliage.BANDED, 9)
	for i: int in 26:
		var inner := i / 26.0
		b.broad(Flora.aim(Vector3(0, 0.02 + inner * 0.03, 0), i * 137.5, lerpf(20, 72, inner)), b.vary(lerpf(0.38, 0.24, inner), 0.03), 0.044, b.vary(62, 12), b.shade(Color("4d7a4c")),
				[1.0, 0.86, 0.84, 0.8, 0.6, 0.0], 6, 1, 26.0)
	b.pattern()
	b.stalk(Vector3.ZERO, 0, 90, 0.28, 4, 0.008, 0.006, Color("b04a50"), 2, 5)
	b.pattern(GreenhouseFoliage.LONG_VEINS, 4)
	for i: int in 26:
		var part := i / 26.0
		var length := lerpf(0.13, 0.05, part)
		b.broad(Flora.aim(Vector3(0, lerpf(0.15, 0.32, part), 0), i * 137.5, lerpf(8, 74, part)), length, 0.024, lerpf(-18, 6, part), b.shade(Color("d8304a"), 0.06),
				[0.9, 1.0, 0.8, 0.0], 3, 1, 26.0, 0, 0, Color("f07a78"))
	b.pattern()
	for i: int in 9: # The real flowers are tiny and blue.
		var part := i / 9.0
		var at := Vector3(0.024, lerpf(0.2, 0.31, part), 0).rotated(Vector3.UP, i * 2.4)
		b.spine(at, at + Vector3(at.x, 0.02, at.z) * 1.1, 0.008, Color("5a48b0"), Color("8a7ae0"))


static func _croton(b: GreenhouseFoliage) -> void:
	b.drift = 0.2
	for stem: int in 3:
		var heading := stem * 125.0 + b.vary(0, 20)
		b.pattern()
		var top := b.stalk(Vector3.ZERO, heading, 78, 0.48 + stem * 0.05, -4, 0.009, 0.005, BARK, 3, 5, Color("6d7a3e"))
		b.pattern(GreenhouseFoliage.CROTON, 9)
		for i: int in 17:
			var part := i / 16.0
			var at := Vector3.ZERO.lerp(top.origin, lerpf(0.28, 1.0, part))
			var length := b.vary(lerpf(0.23, 0.13, part), 0.02)
			b.broad(Flora.aim(at, i * 137.5, lerpf(4, 68, part), b.vary(0, 12)), length, length * 0.32, 38, b.shade(Color("2f5a2c") if part < 0.72 else Color("8a9a34"), 0.08),
					[0.12, 0.7, 1.0, 1.0, 0.75, 0.0], 6, 1, 16.0, 0, 0.012)


# Flowers

static func _moth_orchid(b: GreenhouseFoliage) -> void:
	var color: Color = [Color("f3eef0"), Color("c86aa8"), Color("f0dcc4")][b.random.seed % 3]
	b.pattern(GreenhouseFoliage.LONG_VEINS, 2)
	for i: int in 6:
		b.broad(Flora.aim(Vector3(0, 0.012 * (i / 2.0), 0), i * 180.0 + b.vary(0, 16), b.vary(24, 8)), b.vary(0.19, 0.03), 0.068, 52, b.shade(Color("3f7040"), 0.05), GreenhouseFoliage.STRAP, 6, 1, 18.0)
	b.pattern()
	for i: int in 5: # Roots that would rather be in the air.
		b.stalk(Vector3(0, 0.01, 0), i * 71.0, 12, 0.1, 80, 0.0032, 0.003, Color("9db09a"), 3, 4)
	b.drift = 0.3
	for spike: int in 2:
		var heading := 25.0 + spike * 165.0
		b.pattern()
		b.stem([Vector3(0, 0, 0), Flora.aim(Vector3.ZERO, heading, 86) * Vector3(0, 0, -0.4)], 0.002, 0.002, Color("8a7350"), 4)
		var pose := Flora.aim(Vector3.ZERO, heading, 86)
		var path: Array[Vector3] = [pose.origin]
		var poses: Array[Transform3D] = []
		for i: int in 12:
			pose = pose * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-1.0 if i < 6 else -16.0)), Vector3(0, 0, -(0.068 if i < 6 else 0.036)))
			path.append(pose.origin)
			poses.append(pose)
		b.stem(path, 0.0028, 0.0012, Color("4f6a3c"), 4, 0.3)
		for i: int in 6:
			var side := 1.0 if i % 2 == 0 else -1.0
			var at := poses[5 + i].origin
			_moth(b, Flora.aim(at + Vector3.DOWN * 0.01, heading + side * 28.0, 0), b.vary(0.046, 0.004) * (1.0 - i * 0.045), color)
		for i: int in 2:
			b.blob(path[11 + i], Vector3.ONE * (0.008 - i * 0.002), color.lerp(Color("8aa060"), 0.5), 3, 5)


## One moth orchid flower that looks along the pose's -Z.
static func _moth(b: GreenhouseFoliage, at: Transform3D, reach: float, color: Color) -> void:
	var face := at * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0 + 8.0)), Vector3(0, 0, -0.018)) # +Y looks out and -Z hangs down.
	b.pattern(GreenhouseFoliage.LONG_VEINS, 4)
	for turn: float in [180.0, 52.0, -52.0]:
		b.broad(face * Flora.aim(Vector3.ZERO, turn, -4), reach, reach * 0.56, 12, color.darkened(0.05), GreenhouseFoliage.PETAL, 3, 1, 5.0)
	for turn: float in [104.0, -104.0]:
		b.broad(face * Flora.aim(Vector3(0, 0.002, 0), turn, 5), reach * 1.08, reach * 1.25, 14, b.shade(color, 0.03), [0.22, 0.86, 1.0, 0.86, 0.0], 5, 2, 4.0, 0, 0.02)
	b.pattern(GreenhouseFoliage.FRECKLED, 6)
	b.broad(face * Flora.aim(Vector3(0, 0.004, 0), 0, 48), reach * 0.5, reach * 0.44, 70, Color("c8486a"), [0.7, 1.0, 0.7, 0.3], 3, 1, 34.0, 0, 0, Color("e8a040"))
	b.pattern()
	b.blob(face * Vector3(0, 0.005, 0.001), Vector3(0.004, 0.006, 0.004), Color("f4e6b0"), 3, 5)


static func _slipper_orchid(b: GreenhouseFoliage) -> void:
	b.pattern(GreenhouseFoliage.BANDED, 4)
	for i: int in 9:
		b.broad(Flora.aim(Vector3.ZERO, i * 137.5, b.vary(34, 12)), b.vary(0.17, 0.02), 0.042, 48, b.shade(Color("4c7a52")), GreenhouseFoliage.STRAP, 6, 1, 22.0)
	b.drift = 0.25
	for i: int in 3:
		var heading := i * 118.0 + 10.0
		b.pattern()
		var tip := b.stalk(Vector3.ZERO, heading, 84, b.vary(0.29, 0.03), 8, 0.0028, 0.0024, Color("5c3b34"), 4, 4)
		var at := Flora.aim(tip.origin + Vector3.UP * 0.004, heading, 0)
		var face := at * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-80.0)), Vector3(0, 0, -0.012))
		b.pattern(GreenhouseFoliage.LONG_VEINS, 5)
		b.broad(face * Flora.aim(Vector3.ZERO, 180, 14), 0.052, 0.054, -26, Color("8e2f58"), [0.45, 0.95, 1.0, 0.72, 0.0], 5, 2, 7.0, 0, 0.012, Color("efe6da"))
		b.broad(face * Flora.aim(Vector3(0, -0.004, 0), 0, -8), 0.04, 0.03, 10, Color("8aa05a"), GreenhouseFoliage.PETAL, 3, 1)
		b.pattern(GreenhouseFoliage.FRECKLED, 9)
		for side: float in [-1.0, 1.0]:
			b.broad(face * Flora.aim(Vector3.ZERO, side * 74.0, 6), 0.068, 0.018, 30, Color("9fae5c"), [0.7, 0.85, 0.9, 1.0, 0.0], 5, 1, -10.0, 0, 0.03, Color("b04a78"))
		b.pattern(GreenhouseFoliage.LONG_VEINS, 4)
		b.pipe([face * Vector3(0, 0.012, -0.004), face * Vector3(0, 0.019, -0.016), face * Vector3(0, 0.018, -0.03), face * Vector3(0, 0.012, -0.041), face * Vector3(0, 0.008, -0.045)],
				[0.0125, 0.0135, 0.0135, 0.0095, 0.001], Color("b0704a"), Color("7a2e3c"), 8)
		b.pattern()
		b.blob(face * Vector3(0, 0.012, 0), Vector3(0.006, 0.006, 0.005), Color("d8c060"), 3, 5)


static func _begonia(b: GreenhouseFoliage) -> void:
	b.drift = 0.25
	for cane: int in 5:
		var heading := cane * 72.0 + b.vary(0, 15)
		var length := b.vary(0.4, 0.07)
		b.pattern()
		var foot := Vector3(0.025, 0, 0).rotated(Vector3.UP, cane)
		var top := b.stalk(foot, heading, 74, length, 12, 0.006, 0.0035, Color("7a5a44"), 3, 5, Color("8a4438"))
		for i: int in 6:
			var part := lerpf(0.22, 1.0, i / 5.0)
			var side := heading + (86.0 if i % 2 == 0 else -86.0) + b.vary(0, 22)
			var at := foot.lerp(top.origin, part) + Vector3.UP * 0.01
			var size := b.vary(0.15, 0.02) * (0.75 if i == 5 else 1.0)
			b.pattern()
			var tip := b.stalk(at, side, 30, 0.05, 20, 0.0024, 0.002, Color("a04a40"), 2, 3)
			b.pattern(GreenhouseFoliage.SILVER_SPOTS, 8)
			b.broad(Flora.aim(tip.origin, side, b.vary(-22, 8), b.vary(0, 14)), size, size * 0.56, 24, b.shade(Color("3e6844"), 0.05), [0.8, 1.0, 0.92, 0.74, 0.46, 0.18, 0.0],
					6, 2, 6.0, 0.26, 0.016)
		if cane % 2 == 0:
			b.pattern()
			var spray := b.stalk(top.origin, heading, 40, 0.07, 95, 0.0018, 0.001, Color("b04a50"), 3, 3)
			for i: int in 11:
				var at := spray.origin + Vector3(b.vary(0, 0.032), b.vary(0, 0.02), b.vary(0, 0.032))
				b.floret(Flora.aim(at, b.random.randf() * 360.0, b.vary(0, 50), b.vary(0, 50)), b.vary(0.013, 0.002), b.shade(Color("e88a92"), 0.1), 4, 0.35)


static func _hydrangea(b: GreenhouseFoliage) -> void:
	var color: Color = [Color("7f94d8"), Color("b98ac8"), Color("dcc8d8")][b.random.seed % 3]
	b.drift = 0.15
	for branch: int in 5:
		var heading := branch * 90.0 + b.vary(0, 12) if branch > 0 else 0.0
		b.pattern()
		var top := b.stalk(Vector3.ZERO, heading, b.vary(58, 6) if branch > 0 else 88.0, b.vary(0.42, 0.04), 2, 0.006, 0.0042, BARK, 3, 5, Color("6a8a48"))
		b.pattern(GreenhouseFoliage.TOOTHED, 9)
		for i: int in 6:
			var part: float = [0.2, 0.2, 0.52, 0.52, 0.86, 0.86][i]
			var side := heading + (90.0 if i % 2 == 0 else -90.0) + (90.0 if (i >> 1) % 2 == 0 else 0.0)
			b.broad(Flora.aim(Vector3.ZERO.lerp(top.origin, part), side, b.vary(18, 10)), b.vary(0.17, 0.015), 0.115, 42, b.shade(Color("4c7a3c"), 0.07), GreenhouseFoliage.OVAL, 6, 1, 13.0, 0, 0.012)
		var middle := top.origin + Vector3.UP * 0.035
		var radius := b.vary(0.082, 0.008)
		b.pattern()
		b.blob(middle, Vector3.ONE * radius * 0.8, color.darkened(0.45), 4, 7)
		var count := 78
		for i: int in count:
			var up := 1.0 - 1.62 * (i + 0.5) / count
			var around := sqrt(1.0 - up * up)
			var way := Vector3(cos(i * 2.39996) * around, up, sin(i * 2.39996) * around)
			var side := way.cross(Vector3.UP).normalized()
			var facing := Basis(side, way, side.cross(way)).rotated(way, b.random.randf() * TAU).rotated(side, b.vary(0, 0.3))
			b.floret(Transform3D(facing, middle + way * radius * b.vary(1.0, 0.05) * Vector3(1, 0.86, 1)), 0.0165, b.shade(color, 0.12).lerp(Color("c8d0a0"), 0.25 * maxf(-up, 0.0)), 4, 0.15)


static func _foxglove(b: GreenhouseFoliage) -> void:
	b.pattern(GreenhouseFoliage.VEINED, 9)
	for i: int in 13:
		b.broad(Flora.aim(Vector3.ZERO, i * 137.5, b.vary(30, 12)), b.vary(0.23, 0.03), 0.085, 48, b.shade(Color("587f48")), GreenhouseFoliage.OVAL, 6, 1, 12.0, 0, 0.018)
	b.drift = 0.35
	for spike: int in 2 if b.lite else 3:
		var heading := spike * 120.0 + 15.0
		var tall := b.vary(0.92 - spike * 0.14, 0.05)
		var color: Color = [Color("a8508e"), Color("b86aa2"), Color("e6d2d4")][(spike + b.random.seed) % 3]
		var foot := Vector3(0.035, 0, 0).rotated(Vector3.UP, spike * 2.1)
		b.pattern()
		var top := b.stalk(foot, heading, 88, tall, 4, 0.0065, 0.002, Color("68884e"), 5, 5)
		for i: int in 5:
			b.leaf(Flora.aim(foot.lerp(top.origin, 0.1 + i * 0.07), i * 137.5, 30), 0.1 - i * 0.012, 0.034, 50, b.shade(Color("587f48")))
		for i: int in 21:
			var part := i / 21.0
			var at := foot.lerp(top.origin, lerpf(0.42, 0.99, part))
			var size := lerpf(1.0, 0.16, pow(part, 1.6))
			var pose := Flora.aim(at, heading + b.vary(0, 10) + (i % 5 - 2) * 42.0, lerpf(-34, 28, part))
			b.pattern(GreenhouseFoliage.PLAIN)
			var tint := b.shade(color, 0.06).lerp(Color("a8b478"), part * part)
			b.pipe([pose.origin, pose * Vector3(0, 0, -0.012 * size), pose * Vector3(0, -0.002, -0.036 * size), pose * Vector3(0, -0.004 * size, -0.05 * size)],
					[0.002, 0.0075 * size, 0.0125 * size, 0.0165 * size], tint, tint.lightened(0.25), 5)


static func _lily(b: GreenhouseFoliage) -> void:
	var color: Color = [Color("f4efe4"), Color("eeb0bc"), Color("f0a84a")][b.random.seed % 3]
	for stem: int in 3:
		var heading := stem * 120.0 + b.vary(0, 15)
		var tall := b.vary(0.66 + stem * 0.07, 0.03)
		var foot := Vector3(0.03, 0, 0).rotated(Vector3.UP, stem * 2.1)
		b.drift = 0.35
		b.pattern()
		var top := b.stalk(foot, heading, 86, tall, 4, 0.0055, 0.0035, Color("5b8344"), 4, 5)
		b.drift = 0.1
		b.pattern(GreenhouseFoliage.LONG_VEINS, 2)
		for i: int in 21:
			var part := i / 21.0
			b.leaf(Flora.aim(foot.lerp(top.origin, lerpf(0.08, 0.92, part)), i * 137.5, b.vary(26, 10)), lerpf(0.17, 0.09, part), 0.026, 52, b.shade(Color("4f7f3e")), GreenhouseFoliage.NONE, [0.7, 1.0, 0.7, 0.0])
		b.drift = 0.35
		for bloom: int in 3:
			var turn := heading + bloom * 120.0
			b.pattern()
			var tip := b.stalk(top.origin, turn, 48, 0.07, 26, 0.0028, 0.0026, Color("5b8344"), 2, 4)
			if bloom == 2 and stem > 0:
				var bud := Flora.aim(tip.origin, turn, 30)
				b.pipe([tip.origin, bud * Vector3(0, 0, -0.03), bud * Vector3(0, 0, -0.075)], [0.004, 0.0105, 0.002], Color("8aa860"), color.lerp(Color("b8c890"), 0.4), 6)
			else:
				_lily_flower(b, Flora.aim(tip.origin, turn, 12), 0.105, color)


## A lily that looks along the pose's -Z.
static func _lily_flower(b: GreenhouseFoliage, at: Transform3D, reach: float, color: Color) -> void:
	for i: int in 6:
		b.pattern(GreenhouseFoliage.FRECKLED if color.b < 0.9 and i % 2 == 0 else GreenhouseFoliage.LONG_VEINS, 9 if color.b < 0.9 and i % 2 == 0 else 2)
		var petal := at * Transform3D(Basis(Vector3.BACK, TAU * i / 6.0) * Basis(Vector3.RIGHT, deg_to_rad(16.0)), Vector3.ZERO)
		b.broad(petal, reach, reach * (0.42 if i % 2 == 0 else 0.32), -92, color.lerp(Color("b8c878"), 0.3), [0.24, 0.6, 0.95, 1.0, 0.66, 0.0], 5, 1, 14.0, 0, 0.012, color)
	b.pattern()
	for i: int in 6:
		var way := at * Transform3D(Basis(Vector3.BACK, TAU * (i + 0.5) / 6.0) * Basis(Vector3.RIGHT, deg_to_rad(15.0)), Vector3.ZERO)
		b.stem([at.origin, way * Vector3(0, 0, -reach * 0.72)], 0.0009, 0.0007, Color("b8c890"), 3, b.drift)
		b.blob(way * Vector3(0, 0, -reach * 0.74), Vector3(0.0028, 0.0028, 0.0028), Color("8a3a14"), 2, 3)
	b.stem([at.origin, at * Vector3(0, 0, -reach * 0.86)], 0.0014, 0.0014, Color("c8d4a0"), 3, b.drift)


static func _iris(b: GreenhouseFoliage) -> void:
	var color: Color = [Color("5a4aa8"), Color("7f8ed0"), Color("4a2a5c")][b.random.seed % 3]
	b.pattern(GreenhouseFoliage.LONG_VEINS, 4)
	for fan: int in 4:
		var foot := Vector3(0.05, 0, 0).rotated(Vector3.UP, fan * 1.6)
		var facing := fan * 47.0
		for i: int in 6: # Leaves stand edge to edge in a flat fan.
			var lean := (i - 2.5) * 9.0
			var pose := Transform3D(Basis(Vector3.UP, deg_to_rad(facing)) * Basis(Vector3.BACK, deg_to_rad(-lean)) * Basis(Vector3.RIGHT, deg_to_rad(88.0)), foot + Vector3(i * 0.004, 0, 0))
			b.broad(pose, b.vary(0.46, 0.07) - absf(lean) * 0.004, 0.027, b.vary(8, 8), b.shade(Color("5f8a66"), 0.07), GreenhouseFoliage.STRAP, 5, 1, 7.0)
	b.drift = 0.35
	for stem: int in 4:
		var heading := stem * 95.0
		var foot := Vector3(0.03, 0, 0).rotated(Vector3.UP, stem * 1.7)
		b.pattern()
		var top := b.stalk(foot, heading, 87, b.vary(0.56, 0.06), 5, 0.0045, 0.0035, Color("668f5e"), 4, 5)
		b.pipe([top.origin - Vector3.UP * 0.05, top.origin - Vector3.UP * 0.015, top.origin], [0.0045, 0.0085, 0.005], Color("7d9a5c"), Color("a89a70"), 6)
		for i: int in 3:
			var turn := heading + i * 120.0
			b.pattern(GreenhouseFoliage.LONG_VEINS, 7)
			b.broad(Flora.aim(top.origin, turn, 30), 0.105, 0.064, 128, color.lerp(Color("f0e8d0"), 0.5), [0.32, 0.5, 0.85, 1.0, 0.95, 0.4], 7, 2, 7.0, 0, 0.022, color)
			b.broad(Flora.aim(top.origin, turn + 60.0, 74), 0.092, 0.064, -78, color.lightened(0.14), [0.25, 0.6, 1.0, 0.95, 0.3], 6, 2, 16.0, 0, 0.02, color.lightened(0.28))
			b.pattern()
			for hair: int in 6: # The yellow beard.
				var at := Flora.aim(top.origin, turn, 22) * Vector3(b.vary(0, 0.003), 0.003, -0.012 - hair * 0.005)
				b.spine(at, at + Vector3.UP * 0.009, 0.0045, Color("e8a820"), Color("f8d860"))


static func _papyrus(b: GreenhouseFoliage) -> void:
	for i: int in 11:
		var heading := i * 137.5
		var tall := b.vary(lerpf(1.3, 0.8, i / 11.0), 0.08)
		b.pattern()
		b.drift = 0.6
		var top := b.stalk(Vector3(0.018 * sqrt(i), 0, 0).rotated(Vector3.UP, i * 2.4), heading, b.vary(83, 4), tall, 14, 0.007, 0.0035, Color("4f8040"), 4, 5)
		for leaf: int in 5:
			b.leaf(Flora.aim(top.origin, leaf * 72.0, 25), 0.07, 0.012, 40, Color("6a8a44"), GreenhouseFoliage.NONE, [1.0, 0.7, 0.0])
		for ray: int in 44:
			var up := 1.0 - 1.15 * (ray + 0.5) / 44.0
			b.ribbon(Flora.aim(top.origin, ray * 137.5, rad_to_deg(asin(up))), b.vary(0.2, 0.03), 0.0034, 62, b.shade(Color("6f9e48")), 2, Color("a8b86a"))


static func _grass(b: GreenhouseFoliage) -> void:
	for i: int in 90:
		var out := sqrt(b.random.randf()) * 0.05
		b.ribbon(Flora.aim(Vector3(out, 0, 0).rotated(Vector3.UP, i * 2.4), rad_to_deg(i * 2.4) - 90.0 + b.vary(0, 40), b.vary(70, 14)), b.vary(0.3, 0.09), 0.0052, b.vary(70, 32),
				b.shade(Color("4f7a3a"), 0.14), 4, Color("9cab62"))
	b.drift = 0.4
	for i: int in 5:
		var tip := b.stalk(Vector3.ZERO, i * 80.0, 80, b.vary(0.4, 0.04), 22, 0.001, 0.0008, Color("a8a868"), 3, 3)
		b.pipe([tip.origin, tip * Vector3(0, 0, -0.025), tip * Vector3(0, 0, -0.06)], [0.001, 0.0045, 0.0008], Color("b8a870"), Color("d0c090"), 5)


static func _moss(b: GreenhouseFoliage) -> void:
	for i: int in 7:
		var far := 0.0 if i == 0 else b.vary(0.08, 0.022)
		var at := Vector3(far, -0.012, 0).rotated(Vector3.UP, i * 1.05)
		var radius := 0.095 if i == 0 else b.vary(0.055, 0.016)
		var radii := Vector3(radius, radius * b.vary(0.56, 0.08), radius)
		var color := b.shade(Color("5f8230"), 0.1)
		b.pattern(GreenhouseFoliage.ROUGH, 330)
		b.blob(at, radii, color.darkened(0.15), 6, 12)
		b.pattern()
		for tuft: int in 200 if i == 0 else 80:
			var up := b.random.randf_range(0.15, 1.0)
			var way := Vector3(sqrt(1.0 - up * up), up, 0).rotated(Vector3.UP, tuft * 2.39996)
			var foot := at + way * radii * 0.97
			b.spine(foot, foot + (way + Vector3(b.vary(0, 0.5), 0.3, b.vary(0, 0.5))) * b.vary(0.0085, 0.002), 0.0055, color.darkened(0.12), color.lerp(Color("a9c25a"), b.random.randf()))
	for i: int in 16: # Spore cases on hairs.
		var foot := Vector3(sqrt(b.random.randf()) * 0.07, 0.03, 0).rotated(Vector3.UP, i * 2.4)
		var tip := foot + Vector3(b.vary(0, 0.012), b.vary(0.042, 0.008), b.vary(0, 0.012))
		b.stem([foot, tip], 0.0006, 0.0005, Color("9a4a2a"), 3)
		b.blob(tip, Vector3(0.0018, 0.0032, 0.0018), Color("b06a34"), 2, 4)


static func _liverwort(b: GreenhouseFoliage) -> void:
	b.pattern(GreenhouseFoliage.ROUGH, 420)
	for i: int in 34: # Flat straps that fork, each lying over the last.
		var out := sqrt(i / 34.0) * 0.12
		var heading := i * 137.5
		var at := Flora.aim(Vector3(0, 0.022 - out * 0.12, 0), heading, 0) * Vector3(0, 0, 0.03 - out)
		var color := b.shade(Color("5d9440"), 0.1)
		for fork: float in [-24.0, 24.0]:
			b.broad(Flora.aim(at, heading + fork + b.vary(0, 12), 12), b.vary(0.055, 0.01), 0.029, 34, color, [0.8, 0.78, 0.95, 1.0, 0.95, 0.55], 5, 1, 12.0, 0, 0.025, color.lightened(0.14), 0.0)
	b.pattern()
	for i: int in 13: # Tiny palm trees, or so it seems from here.
		var foot := Vector3(sqrt(b.random.randf()) * 0.1, 0.02, 0).rotated(Vector3.UP, i * 2.4)
		var top := foot + Vector3(b.vary(0, 0.006), b.vary(0.045, 0.01), b.vary(0, 0.006))
		b.stem([foot, top], 0.0011, 0.0009, Color("8a9a54"), 4)
		for ray: int in 8:
			b.ribbon(Flora.aim(top, ray * 45.0, 24), 0.0125, 0.0052, 75, Color("86a04a"), 2, Color("a8984a"), 0.0)


static func _pitcher_plant(b: GreenhouseFoliage) -> void:
	for i: int in 10:
		var inner := i / 10.0
		var heading := i * 137.5
		var tall := b.vary(lerpf(0.36, 0.54, inner), 0.04)
		var pose := Flora.aim(Vector3(0.028, 0, 0).rotated(Vector3.UP, i * 2.4), heading, lerpf(66, 84, inner))
		var path: Array[Vector3] = [pose.origin]
		for step: int in 7:
			pose = pose * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(2.0)), Vector3(0, 0, -tall / 7.0))
			path.append(pose.origin)
		path.append(pose * Vector3(0, 0, -0.006))
		b.pattern(GreenhouseFoliage.NET, 9)
		var wide := tall * 0.062
		b.pipe(path, [0.003, 0.005, 0.008, wide * 0.5, wide * 0.68, wide * 0.85, wide * 1.0, wide * 1.04, wide * 1.3], b.shade(Color("6f9a44"), 0.05), Color("c0c870"), 9)
		b.pattern()
		b.pipe([path[7], path[6], path[5]], [wide * 0.96, wide * 0.9, wide * 0.6], Color("7a2830"), Color("30100f"), 8)
		b.pattern(GreenhouseFoliage.NET, 7)
		var back := pose * Transform3D(Basis(Vector3.UP, 0.0), Vector3(0, wide * 0.95, 0))
		b.broad(back, wide * 3.6, wide * 3.3, 88, Color("b0c060"), [0.32, 0.62, 1.0, 0.94, 0.5, 0.0], 7, 2, -12.0, 0, 0.022, Color("c8584a"), 0.2)
	b.pattern()
	for i: int in 2: # Hanging flowers.
		var tip := b.stalk(Vector3.ZERO, i * 170.0 + 40.0, 86, 0.6 - i * 0.07, 6, 0.0028, 0.002, Color("7a5a44"), 4, 4)
		for petal: int in 5:
			b.broad(Flora.aim(tip.origin, petal * 72.0, 14), 0.052, 0.027, 120, b.shade(Color("8e2430"), 0.05), GreenhouseFoliage.PETAL, 4, 1, 12.0)


# Desert

static func _dome(radius: float, tall: float, steps := 9, foot := 0.75) -> Array[Vector2]:
	var outline: Array[Vector2] = []
	for i: int in steps + 1:
		var part := float(i) / steps
		var angle := lerpf(-asin(minf(1.0, sqrt(1.0 - foot * foot))), PI / 2.0, part)
		outline.append(Vector2(radius * maxf(cos(angle), 0.03), (sin(angle) + sqrt(1.0 - foot * foot)) / (1.0 + sqrt(1.0 - foot * foot)) * tall))
	return outline


static func _barrel_cactus(b: GreenhouseFoliage) -> void:
	var radius := b.vary(0.15, 0.012)
	var tall := b.vary(0.27, 0.03)
	b.ribbed(Transform3D.IDENTITY, _dome(radius, tall, 10), 19, 0.17, Color("41693f"), Color("6f9455"), 4, 0.032, 0.04, Color("e6c878"))
	b.pattern(GreenhouseFoliage.ROUGH, 160)
	b.blob(Vector3(0, tall - 0.004, 0), Vector3(0.042, 0.012, 0.042), Color("d8c89a"), 4, 9)
	b.pattern()
	for i: int in 7:
		var at := Vector3(0.036, tall + 0.002, 0).rotated(Vector3.UP, TAU * i / 7.0 + b.vary(0, 0.1))
		b.flower(Transform3D(Basis(Vector3(-at.z, 0, at.x).normalized(), -0.35), at), 7, 0.026, 0.012, 0.65, Color("e8c23a"), Color("c8782a"))


static func _column_cactus(b: GreenhouseFoliage) -> void:
	for i: int in 4:
		var tall := b.vary([0.86, 0.58, 0.4, 0.2][i], 0.05)
		var radius: float = [0.055, 0.047, 0.043, 0.036][i]
		var foot := Vector3.ZERO if i == 0 else Vector3(0.098, 0, 0).rotated(Vector3.UP, i * 2.2)
		var outline: Array[Vector2] = [Vector2(radius * 0.82, 0), Vector2(radius * 0.95, tall * 0.2), Vector2(radius, tall * 0.42), Vector2(radius * 0.96, tall * 0.66)]
		for step: int in 5:
			var angle := PI / 2.0 * step / 4.0
			outline.append(Vector2(radius * maxf(cos(angle), 0.04), tall - radius * 1.2 * (1.0 - sin(angle))))
		b.ribbed(Transform3D(Basis(Vector3.BACK, b.vary(0, 0.05)), foot), outline, 9, 0.27, Color("3f6b52"), Color("7a9f78"), 4, 0.018, 0.05, Color("e4d8bc"), false)
	b.pattern()
	var side := Transform3D(Basis(Vector3.BACK, -PI / 2.2), Vector3(0.055, 0.6, 0))
	b.stem([side.origin - side.basis.y * 0.01, side * Vector3(0, 0.05, 0)], 0.009, 0.013, Color("6f8a5a"), 6, 0.0, Color("a07a60"))
	b.flower(Transform3D(side.basis, side * Vector3(0, 0.045, 0)), 13, 0.052, 0.016, 0.72, Color("f2ece0"), Color("e0cf80"))


static func _prickly_pear(b: GreenhouseFoliage) -> void:
	var pads: Array[Transform3D] = [Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, 0.08), Vector3(0, -0.01, 0)), Transform3D(Basis(Vector3.UP, 1.9) * Basis(Vector3.BACK, 0.5), Vector3(0.05, -0.01, 0.03))]
	var sizes: Array[float] = [0.2, 0.15]
	var i := 0
	while i < pads.size():
		var pad := pads[i]
		var size := sizes[i]
		_pad(b, pad, size, i > 4)
		if i < 5:
			for turn: float in ([-0.62, 0.5] if i < 2 else [0.35 if i % 2 == 0 else -0.45]):
				var way := Vector3(sin(turn) * 0.37, 0.52 + cos(turn) * 0.45, 0) * size
				pads.append(pad * Transform3D(Basis(Vector3.BACK, -turn * 0.9) * Basis(Vector3.UP, b.vary(0, 0.6)), way))
				sizes.append(size * b.vary(0.8, 0.05))
		else:
			for n: int in 2 if i % 2 == 0 else 1: # Fruit along the top.
				var turn := (n - 0.4) * 0.7
				var foot := pad * (Vector3(sin(turn) * 0.37, 0.52 + cos(turn) * 0.46, 0) * size)
				var tip := pad * (Vector3(sin(turn) * 0.45, 0.52 + cos(turn) * 0.7, 0) * size)
				b.pattern(GreenhouseFoliage.FLECKED, 5)
				b.pipe([foot, foot.lerp(tip, 0.5), foot.lerp(tip, 0.9), tip], [0.006, 0.0125, 0.0125, 0.007], Color("9a3a4a"), Color("c04a58"), 7)
				b.pattern()
				b.flower(Transform3D(pad.basis.orthonormalized(), tip), 7, 0.019, 0.013, 0.55, Color("eec04a"))
		i += 1


## One pad of a prickly pear: an egg-shaped cushion in x and y.
static func _pad(b: GreenhouseFoliage, at: Transform3D, size: float, young: bool) -> void:
	var color := Color("7da05e") if young else b.shade(Color("5d8a5c"), 0.05)
	var points: Array[Vector2] = []
	for i: int in 8:
		var part := i / 7.0
		points.append(Vector2(size * 0.38 * sqrt(maxf(sin(PI * pow(part, 0.8)), 0.0)) + 0.001, size * part))
	var stretch := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 0.27)), Vector3.ZERO)
	b.pattern()
	b.ribbed(at * stretch, points, 3, 0.0, color.darkened(0.08), color, 0)
	for face: float in [-1.0, 1.0]:
		for row: int in 5:
			for column: int in 4:
				var y := (row + 0.7) / 5.4
				var wide := 0.38 * sqrt(maxf(sin(PI * pow(y, 0.8)), 0.0))
				var x := (column - 1.5 + (0.5 if row % 2 == 0 else 0.0)) / 2.1
				if absf(x) > 0.93:
					continue
				var foot := at * Vector3(x * wide * size, y * size, face * wide * size * 0.27 * sqrt(1.0 - x * x))
				var out := (at.basis * Vector3(x * 0.5, 0.1, face)).normalized()
				for spike: int in 3:
					b.spine(foot, foot + (out + Vector3(b.vary(0, 0.6), b.vary(0, 0.6), b.vary(0, 0.6))) * 0.017, 0.0018, Color("efe4c4"))


static func _agave(b: GreenhouseFoliage) -> void:
	for i: int in 30:
		var inner := i / 30.0
		var length := b.vary(lerpf(0.36, 0.22, inner), 0.015)
		var pose := Flora.aim(Vector3(0, 0.02 + inner * 0.04, 0), i * 137.5, lerpf(8, 80, pow(inner, 0.8)))
		var color := b.shade(Color("7f9f8c"), 0.05)
		b.pattern(GreenhouseFoliage.LONG_VEINS, 1)
		var wide := length * 0.27
		var tip := b.broad(pose, length, wide, lerpf(-18, -8, inner), color, [0.7, 0.8, 1.0, 0.95, 0.62, 0.05], 6, 1, 26.0, 0, 0, Color("93ae98"), 0.0)
		b.pattern()
		b.spine(tip.origin, tip * Vector3(0, 0, -0.024), 0.006, Color("4a2a20"), Color("20100c"))
		for tooth: int in 7:
			var part := 0.2 + tooth * 0.11
			var half := wide * b._along([0.7, 0.8, 1.0, 0.95, 0.62, 0.05], part) / 2.0
			for side: float in [-1.0, 1.0]:
				var bend := Transform3D(pose.basis * Basis(Vector3.RIGHT, deg_to_rad(14.0 * part)), pose.origin.lerp(tip.origin, part) - pose.basis.y * 0.012 * sin(PI * part))
				var foot := bend * Vector3(side * half * 0.98, half * 0.47, 0)
				b.spine(foot, foot + bend.basis * Vector3(side * 0.009, 0.003, -0.002), 0.008, Color("6a4030"))


static func _aloe(b: GreenhouseFoliage) -> void:
	for i: int in 22:
		var inner := i / 22.0
		var length := b.vary(lerpf(0.3, 0.17, inner), 0.02)
		var pose := Flora.aim(Vector3(0, 0.01 + inner * 0.03, 0), i * 137.5, lerpf(26, 80, inner))
		b.pattern(GreenhouseFoliage.FLECKED, 15)
		var tip := b.broad(pose, length, 0.046, lerpf(-26, -6, inner), b.shade(Color("6a9468"), 0.05), [1.0, 0.96, 0.8, 0.55, 0.28, 0.0], 5, 1, 32.0, 0, 0, Color("8fae7c"), 0.0)
		b.pattern(GreenhouseFoliage.PLAIN) # The round back of the leaf.
		b.broad(pose * Transform3D(Basis.IDENTITY, Vector3(0, -0.001, 0)), length, 0.046, lerpf(-26, -6, inner), Color("5d8860"), [1.0, 0.96, 0.8, 0.55, 0.28, 0.0], 5, 1, 6.0, 0, 0, Color("83a474"), 0.0)
		for tooth: int in 6:
			var part := 0.1 + tooth * 0.13
			for side: float in [-1.0, 1.0]:
				var foot := pose.origin.lerp(tip.origin, part) - pose.basis.y * 0.016 * sin(PI * part) * (1.0 - inner) + pose.basis * Vector3(side * 0.0225 * (1.05 - part), 0.013 * (1.05 - part), 0)
				b.spine(foot, foot + pose.basis * Vector3(side * 0.006, 0.002, -0.003), 0.005, Color("c8c090"))
	b.drift = 0.15
	for bloom: int in 2:
		var tip := b.stalk(Vector3(0, 0.03, 0), bloom * 150.0 + 30.0, 84, 0.52 - bloom * 0.1, 4, 0.0055, 0.0025, Color("7d6a52"), 4, 5, Color("a06a50"))
		var foot := Vector3(0, 0.03, 0)
		for i: int in 34:
			var part := i / 34.0
			var at := foot.lerp(tip.origin, lerpf(0.68, 1.0, part))
			var pose := Flora.aim(at, i * 137.5, lerpf(-62, 60, part * part))
			var size := lerpf(1.0, 0.5, part)
			b.pipe([at, pose * Vector3(0, 0, -0.017 * size), pose * Vector3(0, 0, -0.034 * size)], [0.0015, 0.0042 * size, 0.0036 * size], b.shade(Color("d8502c"), 0.08), Color("eeb058") if part < 0.6 else Color("b0a05a"), 5)


static func _echeveria(b: GreenhouseFoliage) -> void:
	for rosette: int in 4:
		var middle := Vector3(0, 0.02, 0) if rosette == 0 else Vector3(0.076, 0.006, 0).rotated(Vector3.UP, rosette * 2.1 + b.vary(0, 0.2))
		var size := 1.0 if rosette == 0 else b.vary(0.52, 0.1)
		var count := 34 if rosette == 0 else 21
		for i: int in count:
			var inner := i / float(count)
			var length := 0.076 * size * lerpf(1.0, 0.36, inner)
			var color := b.shade(Color("8fb0a4"), 0.04).lerp(Color("b4c8a8"), inner * 0.6)
			b.pattern()
			b.broad(Flora.aim(middle + Vector3.UP * inner * 0.02 * size, i * 137.5, lerpf(4, 80, inner)), length, length * 0.62, lerpf(-34, -52, inner), color, [0.5, 0.66, 0.92, 1.0, 0.72, 0.06], 5, 1, 15.0, 0, 0,
					color.lerp(Color("d08a90"), 0.55), 0.0)
	b.drift = 0.1
	var tip := b.stalk(Vector3(0.02, 0.02, 0), 40, 72, 0.2, 60, 0.0028, 0.0018, Color("b07a78"), 5, 4)
	for i: int in 7:
		var at := Vector3(0.02, 0.02, 0).lerp(tip.origin, 0.72 + i * 0.045) + Vector3.UP * (0.026 - i * 0.004)
		var pose := Flora.aim(at, 40.0 + (70.0 if i % 2 == 0 else -70.0), -30)
		b.pipe([at, pose * Vector3(0, 0, -0.009), pose * Vector3(0, 0, -0.017)], [0.002, 0.0055, 0.0035], Color("e08a78"), Color("f0c070"), 5)


static func _euphorbia(b: GreenhouseFoliage) -> void:
	var arms: Array[Vector4] = [Vector4(0, 0, 0, 0.74)] # Heading, height it leaves the trunk, reach, top.
	for i: int in 7:
		arms.append(Vector4(i * 51.4 + b.vary(0, 8), b.vary(0.15 + i * 0.025, 0.02), b.vary(0.1 + 0.02 * (i % 2), 0.01), b.vary(0.62 - 0.05 * (i % 3), 0.04)))
	for arm: Vector4 in arms:
		var way := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(arm.x))
		if arm.z > 0.0: # The elbow.
			b.pattern()
			b.stem([Vector3.UP * arm.y, way * arm.z * 0.6 + Vector3.UP * (arm.y + 0.012), way * arm.z + Vector3.UP * (arm.y + 0.05)], 0.014, 0.017, Color("4b7a48"), 6)
		var foot := way * arm.z + Vector3.UP * (arm.y + 0.03 if arm.z > 0.0 else 0.0)
		var tall := arm.w - foot.y
		var radius := 0.03 if arm.z > 0.0 else 0.036
		var outline: Array[Vector2] = []
		for i: int in 13:
			var part := i / 12.0
			outline.append(Vector2(radius * (0.86 + 0.14 * (1.0 if i % 2 == 0 else -0.6)) * minf(1.0, (1.0 - part) * 5.0 + 0.12), tall * part))
		b.ribbed(Transform3D(Basis(Vector3.UP, b.random.randf() * TAU), foot), outline, 4, 0.56, Color("3e6c40"), Color("83a566"), 2, 0.007, 0.03, Color("5a2a22"), false)
		b.pattern()
		for i: int in 4 if b.lite else 9:
			var at := foot + Vector3.UP * tall * (0.99 - i * 0.045) + Vector3(0.018, 0, 0).rotated(Vector3.UP, i * PI / 2.0)
			b.leaf(Flora.aim(at, i * 90.0 - 90.0, 42), 0.036, 0.013, 24, Color("5f9444"), GreenhouseFoliage.NONE, [0.2, 0.7, 1.0, 0.0])


static func _living_stones(b: GreenhouseFoliage) -> void:
	for i: int in 11:
		var at := Vector3(0.0, 0, 0) if i == 0 else Vector3(0.021 * sqrt(i) + 0.004, 0, 0).rotated(Vector3.UP, i * 2.4)
		var size := b.vary(0.0135, 0.003)
		var color: Color = [Color("a08a72"), Color("8a8c74"), Color("a87c66"), Color("94927f")][b.random.randi() % 4]
		var facing := Basis(Vector3.UP, b.random.randf() * TAU)
		for half: float in [-1.0, 1.0]:
			b.pattern(GreenhouseFoliage.ROUGH, 420)
			b.blob(at + facing * Vector3(half * size * 0.54, size * 0.55, 0), Vector3(size * 0.58, size * 0.72, size * 0.92), color, 4, 8)
		if i % 4 == 1:
			b.floret(Transform3D(facing, at + Vector3.UP * size * 1.45), 0.019, Color("f4ecd4"), 14, 0.2)
	b.pattern(GreenhouseFoliage.ROUGH, 260)
	for i: int in 26: # The stones that are only stones.
		b.blob(Vector3(0.076 * sqrt(b.random.randf()), 0.002, 0).rotated(Vector3.UP, i * 2.4), Vector3(b.vary(0.007, 0.002), 0.005, b.vary(0.006, 0.002)), b.shade(Color("a09684"), 0.2), 3, 5)


static func _air_plant(b: GreenhouseFoliage) -> void:
	for i: int in 42:
		var inner := i / 42.0
		var color := b.shade(Color("93a890"), 0.08).lerp(Color("c0707a"), smoothstep(0.7, 1.0, inner) * 0.7)
		b.leaf(Flora.aim(Vector3(0, 0.008 + inner * 0.012, 0), i * 137.5, lerpf(-4, 82, inner) + b.vary(0, 8)), b.vary(lerpf(0.13, 0.085, inner), 0.02), 0.0095, b.vary(lerpf(-20, 60, inner), 45), color,
				Color("b8c4a8"), [1.0, 0.8, 0.55, 0.3, 0.0], 30.0, 0.5)
	for i: int in 3:
		var foot := Vector3(0.004, 0.02, 0).rotated(Vector3.UP, i * 2.1)
		b.pipe([foot, foot + Vector3.UP * 0.055, foot + Vector3.UP * 0.075 + foot], [0.003, 0.0028, 0.0012], Color("c05a78"), Color("7a4ac0"), 5)
		b.spine(foot + Vector3.UP * 0.072, foot + Vector3.UP * 0.088 + foot, 0.0014, Color("f0d860"))


# For baskets, trellises and the moon garden

static func _pothos(b: GreenhouseFoliage) -> void:
	for i: int in 13:
		var heading := i * 137.5
		b.pattern(GreenhouseFoliage.MARBLED, i)
		b.broad(Flora.aim(Vector3(0, 0.03, 0), heading, b.vary(38, 16)), b.vary(0.12, 0.02), 0.085, 50, b.shade(Color("4f8c3c")), GreenhouseFoliage.HEART, 5, 1, 13.0, 0.2)
	for vine: int in 9:
		var heading := vine * 40.0 + b.vary(0, 12)
		var way := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(heading))
		var side := way.cross(Vector3.UP)
		var long := b.vary(0.58, 0.24)
		var out := b.vary(0.16, 0.015)
		var path: Array[Vector3] = [Vector3(0, 0.02, 0), way * out * 0.6 + Vector3.UP * 0.045, way * out + Vector3.UP * 0.0]
		for i: int in 5:
			path.append(way * (out + 0.02 * sin(i * 1.3)) + side * 0.022 * sin(i * 1.9 + vine) + Vector3.DOWN * long * (i + 1) / 5.0)
		b.pattern()
		b.stem(path, 0.0028, 0.0018, Color("8aa058"), 4, 0.7)
		for i: int in 11:
			var part := (i + 1.0) / 11.0
			var spot := part * (path.size() - 1)
			var at := path[int(minf(spot, path.size() - 2))].lerp(path[mini(int(spot) + 1, path.size() - 1)], spot - int(minf(spot, path.size() - 2)))
			b.drift = 0.7 * part * part
			b.pattern(GreenhouseFoliage.MARBLED, i + vine)
			var turn := heading + (52.0 if i % 2 == 0 else -52.0)
			var size := lerpf(0.105, 0.05, part)
			var foot := Flora.aim(at, turn, 20) * Vector3(0, 0, -0.022)
			b.pattern()
			b.stem([at, foot], 0.0014, 0.0014, Color("8aa058"), 3, b.drift)
			b.pattern(GreenhouseFoliage.MARBLED, i + vine)
			b.broad(Flora.aim(foot, turn, b.vary(-46, 12)), size, size * 0.76, 22, b.shade(Color("4f8c3c"), 0.08), GreenhouseFoliage.HEART, 4, 1, 13.0, 0.2, 0, GreenhouseFoliage.NONE, 0.3)


static func _spider_plant(b: GreenhouseFoliage) -> void:
	b.pattern(GreenhouseFoliage.STRIPED)
	for i: int in 34:
		var inner := i / 34.0
		b.leaf(Flora.aim(Vector3.ZERO, i * 137.5, lerpf(34, 80, inner)), b.vary(0.32, 0.05), 0.017, b.vary(110, 24), b.shade(Color("4c8638")), GreenhouseFoliage.NONE, [0.8, 1.0, 1.0, 0.85, 0.6, 0.0])
	for runner: int in 4:
		var heading := runner * 97.0
		b.drift = 0.6
		b.pattern()
		var tip := b.stalk(Vector3(0, 0.03, 0), heading, 42, b.vary(0.62, 0.08), 128, 0.0018, 0.0012, Color("b8b870"), 9, 3)
		b.pattern(GreenhouseFoliage.STRIPED)
		for i: int in 11:
			b.leaf(Flora.aim(tip.origin, i * 137.5, b.vary(28, 24)), b.vary(0.085, 0.015), 0.009, 76, b.shade(Color("4c8638")), GreenhouseFoliage.NONE, [0.8, 1.0, 0.7, 0.0], 12.0, 0.2)
		for i: int in 3:
			b.floret(Flora.aim(tip.origin + Vector3(0.02, 0.012, 0).rotated(Vector3.UP, i * 2.0), i * 120.0, 0, 40), 0.009, Color("f2f0e6"), 6)


static func _jasmine(b: GreenhouseFoliage) -> void:
	b.pattern() # Trained around a wire hoop.
	var hoop: Array[Vector3] = []
	for i: int in 13:
		var angle := lerpf(-0.35, PI + 0.35, i / 12.0)
		hoop.append(Vector3(cos(angle) * 0.17, 0.27 + sin(angle) * 0.2, 0) if i > 0 and i < 12 else Vector3(cos(angle) * 0.1, 0, 0))
	b.stem(hoop, 0.002, 0.002, Color("3c4a40"), 4)
	b.drift = 0.12
	twine(b, hoop, 2, 0.02, 0.042, 0.62)


## Winds jasmine along a path: stems, paired leaves and white stars. `gap` is the
## distance between leaves, `bloom` how many of them have flowers and `leaf` how
## long they are.
static func twine(b: GreenhouseFoliage, path: Array[Vector3], stems: int, loose: float, gap: float, bloom: float, leaf := 0.075) -> void:
	var long := 0.0
	for i: int in path.size() - 1:
		long += path[i].distance_to(path[i + 1])
	for stem: int in stems:
		var phase := b.random.randf() * TAU
		var line: Array[Vector3] = []
		var steps := maxi(int(long / 0.05), 4)
		for i: int in steps + 1:
			var at := _walk(path, long * i / steps)
			var turn := phase + i * 0.75 + stem * PI
			line.append(at + Vector3(cos(turn), 0.35 * cos(turn * 0.7), sin(turn)) * loose)
		b.pattern()
		b.stem(line, 0.0032, 0.0016, Color("6a5a3a"), 3, b.drift, Color("6d8a48"))
		for i: int in int(long / gap):
			var spot := (i + 0.5) * gap / long * steps
			var at := line[int(spot)].lerp(line[mini(int(spot) + 1, steps)], spot - int(spot))
			var heading := b.random.randf() * 360.0
			b.pattern(GreenhouseFoliage.FERN, 4)
			for side: int in 2:
				b.broad(Flora.aim(at, heading + side * 180.0 + b.vary(0, 25), b.vary(10, 30), b.vary(0, 25)), b.vary(leaf, leaf * 0.2), leaf * 0.72, 44, b.shade(Color("3f7038"), 0.12),
						[0.75, 1.0, 0.95, 0.55], 2 if b.lite else 3, 1, 10.0, 0, 0, GreenhouseFoliage.NONE, 0.25)
			b.pattern()
			if b.random.randf() < bloom:
				for flower: int in 2 if b.lite else 3:
					var tip := Flora.aim(at, heading + flower * 120.0 + 60.0, b.vary(36, 22)) * Vector3(0, 0, -b.vary(0.036, 0.008))
					b.stem([at, tip], 0.0008, 0.0012, Color("b87a80"), 3, b.drift, Color("f0e4e0"))
					if flower == 2:
						b.blob(tip, Vector3.ONE * 0.0035, Color("e8b8bc"), 2, 4)
					else:
						b.floret(Flora.aim(tip, heading + flower * 120.0 + 60.0, b.vary(-50, 25)), 0.0165, b.shade(Color("faf7ee"), 0.03), 5, 0.2)


static func _walk(path: Array[Vector3], far: float) -> Vector3:
	for i: int in path.size() - 1:
		var step := path[i].distance_to(path[i + 1])
		if far <= step:
			return path[i].lerp(path[i + 1], far / maxf(step, 0.0001))
		far -= step
	return path[-1]


static func _dusty_miller(b: GreenhouseFoliage) -> void:
	b.pattern(GreenhouseFoliage.LOBED, 5)
	for i: int in 40:
		var inner := i / 40.0
		b.broad(Flora.aim(Vector3(0, 0.02 + inner * 0.1, 0), i * 137.5, lerpf(12, 78, inner)), b.vary(lerpf(0.17, 0.11, inner), 0.02), 0.085, 34, b.shade(Color("b9c4c0"), 0.06),
				[0.16, 0.42, 0.85, 1.0, 0.9, 0.5], 5, 1, 12.0, 0, 0.012, Color("d8dedb"))


static func _lambs_ear(b: GreenhouseFoliage) -> void:
	for rosette: int in 3:
		b.drift = 0.0
		b.pattern(GreenhouseFoliage.LOBED, 0)
		var middle := Vector3(0.055, 0, 0).rotated(Vector3.UP, rosette * 2.1)
		for i: int in 11:
			var inner := i / 11.0
			b.broad(Flora.aim(middle, i * 137.5 + rosette * 40.0, lerpf(18, 76, inner)), b.vary(lerpf(0.13, 0.07, inner), 0.012), 0.044, 34, b.shade(Color("a4b2a6"), 0.05), [0.25, 0.7, 1.0, 1.0, 0.8, 0.0], 6, 1, 14.0, 0, 0.012, Color("c2ccc0"))
		b.drift = 0.2
		b.pattern()
		var tall := b.vary(0.3, 0.04)
		var top := b.stalk(middle, rosette * 120.0, 86, tall, 4, 0.004, 0.0035, Color("b4c0b4"), 3, 5)
		for i: int in 26:
			var part := i / 26.0
			var at := middle.lerp(top.origin, lerpf(0.5, 1.0, part)) + Vector3(0.006, 0, 0).rotated(Vector3.UP, i * 2.4)
			b.floret(Flora.aim(at, rad_to_deg(i * 2.4) - 90.0, -62), 0.0105, b.shade(Color("b0a2c8") if i % 3 != 0 else Color("b8c4b8"), 0.08), 3, 0.5)
		b.drift = 0.0


static func _gentian(b: GreenhouseFoliage) -> void:
	for i: int in 24 if b.lite else 46:
		b.leaf(Flora.aim(Vector3(0.055 * sqrt(b.random.randf()), 0, 0).rotated(Vector3.UP, i * 2.4), i * 137.5, b.vary(32, 24)), b.vary(0.045, 0.008), 0.015, 28, b.shade(Color("4c7a3a"), 0.1), GreenhouseFoliage.NONE, [0.4, 1.0, 0.8, 0.0])
	for i: int in 10:
		var foot := Vector3(0.062 * sqrt(i / 10.0), 0.012, 0).rotated(Vector3.UP, i * 2.4)
		var pose := Flora.aim(foot, rad_to_deg(i * 2.4) - 90.0, b.vary(70, 10))
		b.pattern(GreenhouseFoliage.LONG_VEINS, 5)
		b.pipe([foot, pose * Vector3(0, 0, -0.022), pose * Vector3(0, 0, -0.045)], [0.0025, 0.0065, 0.0105], Color("5a6a58"), Color("2340a8"), 8)
		b.pattern()
		var mouth := Transform3D(pose.basis * Basis(Vector3.RIGHT, -PI / 2.0), pose * Vector3(0, 0, -0.045))
		for petal: int in 5:
			b.leaf(mouth * Flora.aim(Flora.aim(Vector3.ZERO, petal * 72.0) * Vector3(0, 0, -0.0085), petal * 72.0, 22), 0.0165, 0.0155, 34, b.shade(Color("2a48c0"), 0.05), Color("3f62d8"), [0.8, 1.0, 0.0], 10.0, 0.0)


static func _saxifrage(b: GreenhouseFoliage) -> void:
	b.pattern(GreenhouseFoliage.ROUGH, 300)
	b.blob(Vector3.ZERO, Vector3(0.088, 0.027, 0.088), Color("5c7a52"), 4, 11)
	b.pattern()
	for i: int in 14 if b.lite else 25: # A cushion of tight rosettes with lime on their edges.
		var out := 0.08 * sqrt(i / (14.0 if b.lite else 25.0))
		var middle := Vector3(out, 0.028 - out * out * 3.2, 0).rotated(Vector3.UP, i * 2.4)
		for n: int in 8:
			b.broad(Flora.aim(middle, n * 137.5, lerpf(6, 72, n / 8.0)), lerpf(0.024, 0.012, n / 8.0), 0.0105, -18, b.shade(Color("6f9068"), 0.08), [0.6, 1.0, 0.3], 2, 1, 16.0, 0, 0, Color("c4d0bc"), 0.0)
	b.drift = 0.25
	for i: int in 9:
		var foot := Vector3(0.06 * sqrt(i / 9.0), 0.025, 0).rotated(Vector3.UP, i * 2.4)
		var tip := b.stalk(foot, i * 137.5, 76, b.vary(0.095, 0.02), 16, 0.0011, 0.0008, Color("a05a50"), 3, 3)
		for flower: int in 4:
			var at := tip.origin + (Vector3(0.012, b.vary(0, 0.005), 0).rotated(Vector3.UP, flower * 1.6) if flower > 0 else Vector3.UP * 0.005)
			b.stem([tip.origin - Vector3.UP * 0.01, at], 0.0006, 0.0006, Color("a05a50"), 3, 0.25)
			b.floret(Flora.aim(at, flower * 90.0, b.vary(0, 28), b.vary(0, 28)), 0.0092, b.shade(Color("f4eef0"), 0.04), 5, 0.3)
