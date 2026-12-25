class_name PierRollingToys
## The shapes of the toys in the claw machine and the prizes on the counter. Each
## stands on its origin and faces +Z. Each is one mesh. The stuffed ones come from
## tools/assets/soft_toys.py.

const SOFT := ["rabbit", "whale", "octopus", "cub", "ball", "starfish"]
const TITLES: Dictionary[String, String] = {
	"rabbit": "Plush rabbit", "whale": "Plush whale", "octopus": "Plush octopus",
	"cub": "Plush bear cub", "ball": "Cloth ball", "starfish": "Plush starfish",
}

const SEWN := ["rabbit", "whale", "octopus", "cub", "ball", "starfish", "frog", "gull", "bear_body", "bear_head"]

static var _made: Dictionary[String, ArrayMesh] = {}


static func mesh(kind: String) -> Mesh:
	if kind in SEWN:
		return Sculpted.mesh("pier_toys", kind)
	if not _made.has(kind):
		var mold := PierRollingMold.new()
		match kind:
			"hat": _hat(mold)
			"whistle": _whistle(mold)
			"kazoo": _kazoo(mold)
			"fish": _fish(mold)
			"nose": _nose(mold)
			"stars": _stars(mold)
			"star": _star(mold, 0.03, Vector3.ZERO, "#d8efb0 g0.9")
		_made[kind] = mold.mesh(true)
	return _made[kind]


# --- Prizes

static func _hat(mold: PierRollingMold) -> void:
	# A folded sheet of an old newspaper.
	const PAPER := "#cbbf9f r0.95"
	for side: float in [-1.0, 1.0]:
		mold.prism([Vector2(-0.14, 0.03), Vector2(0.14, 0.03), Vector2(0, 0.15)], 0.002, Vector3(0, 0, 0.022 * side), PAPER, Vector3(-13 * side, 0, 0))
		mold.prism([Vector2(-0.15, 0), Vector2(0.15, 0), Vector2(0.14, 0.05), Vector2(-0.14, 0.05)], 0.002, Vector3(0, 0, 0.038 * side), "#d6caab r0.95", Vector3(-9 * side, 0, 0))
		for i: int in 5:
			mold.box(Vector3(0.2 - 0.02 * (i % 2), 0.0028, 0.0006), Vector3(0, 0.01 + i * 0.007, (0.0398 - i * 0.0011) * side), "#5a5248", Vector3(-9 * side, 0, 0), 0.0002)


static func _whistle(mold: PierRollingMold) -> void:
	const TIN := "#a9a294 r0.35 m0.85"
	mold.rod(0.013, 0.02, Vector3(0, 0.014, 0.012), TIN, Vector3(0, 0, 90), 14)
	mold.box(Vector3(0.019, 0.012, 0.036), Vector3(-0.01, 0.021, -0.018), TIN, Vector3(4, 0, 0), 0.002)
	mold.box(Vector3(0.013, 0.004, 0.006), Vector3(-0.01, 0.0275, 0.002), "#17120f")
	mold.ring(0.007, 0.0014, Vector3(-0.01, 0.014, 0.031), TIN, Vector3(0, 0, 90), 10)
	mold.tube([Vector3(-0.01, 0.014, 0.038), Vector3(0.02, 0.003, 0.05), Vector3(0.045, 0.002, 0.02), Vector3(0.04, 0.002, -0.03), Vector3(0.0, 0.002, -0.05), Vector3(-0.045, 0.002, -0.03), Vector3(-0.05, 0.002, 0.02), Vector3(-0.025, 0.004, 0.048), Vector3(-0.01, 0.014, 0.038)], 0.0018, "#a8503f r1", 5)


static func _kazoo(mold: PierRollingMold) -> void:
	const RED := "#a03b2c r0.35 m0.4"
	mold.lathe([Vector2(0, 0), Vector2(0.006, 0), Vector2(0.011, 0.012), Vector2(0.013, 0.05), Vector2(0.012, 0.085), Vector2(0.008, 0.112), Vector2(0.0075, 0.115), Vector2(0, 0.113)], Vector3(0, 0.013, -0.058), RED, Vector3(90, 0, 0), 14)
	mold.rod(0.011, 0.012, Vector3(0, 0.022, 0.012), "#c9a05a r0.35 m0.7")
	mold.rod(0.0085, 0.0005, Vector3(0, 0.0342, 0.012), "#d8cfb8 r0.8")


static func _fish(mold: PierRollingMold) -> void:
	# Red cellophane, thin as a leaf, on a paper sleeve.
	mold.box(Vector3(0.09, 0.0015, 0.055), Vector3(0, 0.001, 0), "#d6caab r0.95", Vector3.ZERO, 0.0005)
	var outline: Array[Vector2] = []
	for i: int in 13:
		var t := PI * i / 12.0
		outline.append(Vector2(0.028 * cos(t), 0.013 * sin(t)))
	for i: int in range(1, 12):
		var t := PI * i / 12.0
		outline.append(Vector2(-0.028 * cos(t), -0.013 * sin(t)))
	mold.prism(outline, 0.0012, Vector3(0.006, 0.0032, 0), "#b8392c r0.15", Vector3(-90, 0, 0))
	mold.prism([Vector2(-0.018, 0), Vector2(-0.042, 0.014), Vector2(-0.036, 0), Vector2(-0.042, -0.014)], 0.0012, Vector3(0.0, 0.0032, 0), "#b8392c r0.15", Vector3(-90, 0, 0))
	mold.ball(Vector3(0.004, 0.002, 0.004), Vector3(0.024, 0.004, -0.003), "#17120f", Vector3.ZERO, 6)


static func _nose(mold: PierRollingMold) -> void:
	mold.ball(Vector3.ONE * 0.056, Vector3(0, 0.028, 0), "#b5392b r0.4", Vector3.ZERO, 18)
	mold.ring(0.012, 0.003, Vector3(0, 0.03, -0.026), "#8a2a20 r0.6", Vector3(90, 0, 0), 12)


static func _stars(mold: PierRollingMold) -> void:
	# A tin with its lid off.
	mold.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.046, 0.022), Vector2(0.043, 0.022), Vector2(0.042, 0.004), Vector2(0, 0.004)], Vector3.ZERO, "#2a3752 r0.4 m0.4", Vector3.ZERO, 20)
	for i: int in 9:
		var way := i * 2.4
		_star(mold, 0.014, Vector3(sin(way) * 0.005 * (i % 5 + 1), 0.008 + 0.0014 * i, cos(way) * 0.005 * (i % 5 + 1)), "#cfe4a8 g0.35", Vector3(-90 + 9 * sin(i * 3.1), i * 40, 9 * cos(i * 1.3)))


static func _star(mold: PierRollingMold, radius: float, at: Vector3, paint: String, turn := Vector3.ZERO) -> void:
	var outline: Array[Vector2] = []
	for i: int in 10:
		outline.append(Vector2(sin(PI * i / 5.0), cos(PI * i / 5.0)) * radius * (1.0 if i % 2 == 0 else 0.45))
	mold.prism(outline, 0.002, at, paint, turn)
