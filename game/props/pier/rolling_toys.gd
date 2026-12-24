class_name PierRollingToys
## The shapes of the toys in the claw machine and the prizes on the counter. Each
## stands on its origin and faces +Z. Each is one mesh.

const SOFT := ["rabbit", "whale", "octopus", "cub", "ball", "starfish"]
const TITLES: Dictionary[String, String] = {
	"rabbit": "Plush rabbit", "whale": "Plush whale", "octopus": "Plush octopus",
	"cub": "Plush bear cub", "ball": "Cloth ball", "starfish": "Plush starfish",
}

static var _made: Dictionary[String, ArrayMesh] = {}


static func mesh(kind: String) -> ArrayMesh:
	if not _made.has(kind):
		var mold := PierRollingMold.new()
		match kind:
			"rabbit": _rabbit(mold)
			"whale": _whale(mold)
			"octopus": _octopus(mold)
			"cub": _cub(mold)
			"ball": _ball(mold)
			"starfish": _starfish(mold)
			"hat": _hat(mold)
			"frog": _frog(mold)
			"whistle": _whistle(mold)
			"kazoo": _kazoo(mold)
			"fish": _fish(mold)
			"nose": _nose(mold)
			"stars": _stars(mold)
			"star": _star(mold, 0.03, Vector3.ZERO, "#d8efb0 g0.9")
			"gull": _gull(mold)
			"bear_body": _bear_body(mold)
			"bear_head": _bear_head(mold)
		_made[kind] = mold.mesh(true)
	return _made[kind]


static func _eyes(mold: PierRollingMold, x: float, y: float, z: float, size := 0.012) -> void:
	for side: float in [-1.0, 1.0]:
		mold.ball(Vector3.ONE * size, Vector3(x * side, y, z), "#17120f r0.2", Vector3.ZERO, 8)


static func _rabbit(mold: PierRollingMold) -> void:
	const FUR := "#b3a08f r1"
	const PALE := "#d6c9b6 r1"
	mold.ball(Vector3(0.085, 0.09, 0.075), Vector3(0, 0.045, 0), FUR)
	mold.ball(Vector3(0.05, 0.058, 0.03), Vector3(0, 0.043, 0.027), PALE)
	mold.ball(Vector3(0.07, 0.065, 0.064), Vector3(0, 0.108, 0.006), FUR)
	mold.ball(Vector3(0.034, 0.026, 0.024), Vector3(0, 0.1, 0.034), PALE)
	mold.ball(Vector3(0.01, 0.008, 0.008), Vector3(0, 0.107, 0.045), "#b06a5c")
	_eyes(mold, 0.017, 0.117, 0.033, 0.01)
	for side: float in [-1.0, 1.0]:
		mold.ball(Vector3(0.024, 0.088, 0.013), Vector3(0.018 * side + (0.012 if side > 0 else 0.0), 0.165, -0.004), FUR, Vector3(-6, 0, -9 * side - (16 if side > 0 else 0)), 10)
		mold.ball(Vector3(0.036, 0.024, 0.052), Vector3(0.028 * side, 0.013, 0.03), FUR, Vector3.ZERO, 10)
		mold.ball(Vector3(0.022, 0.05, 0.024), Vector3(0.043 * side, 0.066, 0.016), FUR, Vector3(-24, 0, 24 * side), 10)


static func _whale(mold: PierRollingMold) -> void:
	const HIDE := "#54707f r1"
	mold.ball(Vector3(0.1, 0.085, 0.13), Vector3(0, 0.043, 0.008), HIDE)
	mold.ball(Vector3(0.086, 0.05, 0.112), Vector3(0, 0.026, 0.014), "#c5bfae r1")
	mold.lathe([Vector2(0.032, 0), Vector2(0.017, 0.045), Vector2(0.009, 0.075)], Vector3(0, 0.048, -0.045), HIDE, Vector3(-62, 0, 0), 10)
	for side: float in [-1.0, 1.0]:
		mold.ball(Vector3(0.06, 0.012, 0.034), Vector3(0.025 * side, 0.088, -0.112), HIDE, Vector3(0, 28 * side, 16 * side), 10)
		mold.ball(Vector3(0.042, 0.01, 0.026), Vector3(0.056 * side, 0.03, 0.012), HIDE, Vector3(0, 20 * side, -22 * side), 10)
		mold.ball(Vector3.ONE * 0.012, Vector3(0.0445 * side, 0.052, 0.034), "#17120f r0.2", Vector3.ZERO, 8)


static func _octopus(mold: PierRollingMold) -> void:
	const SKIN := "#a2594c r1"
	mold.ball(Vector3(0.088, 0.09, 0.084), Vector3(0, 0.078, 0), SKIN)
	for i: int in 8:
		var way := Vector3(sin(TAU * (i + 0.5) / 8), 0, cos(TAU * (i + 0.5) / 8))
		mold.ball(Vector3.ONE * 0.019, way * 0.086 + Vector3.UP * 0.028, SKIN if i % 3 != 0 else "#96503f r1", Vector3.ZERO, 8)
		mold.tube([way * 0.025 + Vector3.UP * 0.045, way * 0.045 + Vector3.UP * 0.022, way * 0.064 + Vector3.UP * 0.009, way * 0.08 + Vector3.UP * 0.014, way * 0.086 + Vector3.UP * 0.028], 0.0095, SKIN if i % 3 != 0 else "#96503f r1")
	for side: float in [-1.0, 1.0]:
		mold.ball(Vector3(0.024, 0.026, 0.012), Vector3(0.018 * side, 0.084, 0.038), "#dcd2bb r0.9", Vector3.ZERO, 10)
	_eyes(mold, 0.016, 0.082, 0.0445, 0.01)


static func _cub(mold: PierRollingMold) -> void:
	const FUR := "#8a6444 r1"
	mold.ball(Vector3(0.084, 0.088, 0.074), Vector3(0, 0.046, 0), FUR)
	mold.ball(Vector3(0.076, 0.068, 0.068), Vector3(0, 0.113, 0.004), FUR)
	mold.ball(Vector3(0.036, 0.028, 0.026), Vector3(0, 0.103, 0.036), "#b99a74 r1")
	mold.ball(Vector3(0.012, 0.009, 0.008), Vector3(0, 0.111, 0.048), "#241a14 r0.4", Vector3.ZERO, 8)
	_eyes(mold, 0.018, 0.122, 0.033, 0.009)
	mold.box(Vector3(0.024, 0.02, 0.003), Vector3(-0.022, 0.058, 0.032), "#a8503f r1", Vector3(8, -30, 12)) # A patch.
	for side: float in [-1.0, 1.0]:
		mold.ball(Vector3(0.026, 0.026, 0.014), Vector3(0.03 * side, 0.146, 0), FUR, Vector3.ZERO, 10)
		mold.ball(Vector3(0.036, 0.034, 0.054), Vector3(0.032 * side, 0.017, 0.032), FUR, Vector3(0, 16 * side, 0), 10)
		mold.ball(Vector3(0.028, 0.056, 0.03), Vector3(0.045 * side, 0.062, 0.014), FUR, Vector3(-30, 0, 22 * side), 10)


static func _ball(mold: PierRollingMold) -> void:
	const SIDES := 6
	for i: int in SIDES: # Six stuffed panels.
		var way := TAU * i / SIDES
		mold.ball(Vector3(0.064, 0.118, 0.06), Vector3(sin(way) * 0.03, 0.06, cos(way) * 0.03), ["#a8503f r1", "#cfc0a0 r1", "#4b7f79 r1"][i % 3], Vector3(0, rad_to_deg(way), 0), 12)
	for y: float in [0.004, 0.116]:
		mold.ball(Vector3(0.026, 0.01, 0.026), Vector3(0, y, 0), "#c9a05a r1", Vector3.ZERO, 10)


static func _starfish(mold: PierRollingMold) -> void:
	for i: int in 5:
		var angle := 72.0 * i
		var way := Vector3(sin(deg_to_rad(angle)), cos(deg_to_rad(angle)), 0)
		mold.ball(Vector3(0.036, 0.086, 0.034), Vector3(0, 0.07, 0) + way * 0.04, "#bf8445 r1", Vector3(0, 0, -angle), 10)
		mold.ball(Vector3.ONE * 0.009, Vector3(0, 0.07, 0.0165) + way * 0.045, "#dcb777 r1", Vector3.ZERO, 6)
	mold.ball(Vector3(0.062, 0.062, 0.044), Vector3(0, 0.07, 0), "#bf8445 r1")
	_eyes(mold, 0.011, 0.077, 0.0225, 0.008)


# --- Prizes

static func _hat(mold: PierRollingMold) -> void:
	# A folded sheet of an old newspaper.
	const PAPER := "#cbbf9f r0.95"
	for side: float in [-1.0, 1.0]:
		mold.prism([Vector2(-0.14, 0.03), Vector2(0.14, 0.03), Vector2(0, 0.15)], 0.002, Vector3(0, 0, 0.022 * side), PAPER, Vector3(-13 * side, 0, 0))
		mold.prism([Vector2(-0.15, 0), Vector2(0.15, 0), Vector2(0.14, 0.05), Vector2(-0.14, 0.05)], 0.002, Vector3(0, 0, 0.038 * side), "#d6caab r0.95", Vector3(-9 * side, 0, 0))
		for i: int in 5:
			mold.box(Vector3(0.2 - 0.02 * (i % 2), 0.0028, 0.0006), Vector3(0, 0.01 + i * 0.007, (0.0398 - i * 0.0011) * side), "#5a5248", Vector3(-9 * side, 0, 0), 0.0002)


static func _frog(mold: PierRollingMold) -> void:
	const GREEN := "#5d7a45 r0.35 m0.3"
	mold.ball(Vector3(0.05, 0.03, 0.062), Vector3(0, 0.02, 0), GREEN)
	mold.ball(Vector3(0.04, 0.024, 0.032), Vector3(0, 0.03, 0.026), GREEN, Vector3(-18, 0, 0))
	mold.ball(Vector3(0.036, 0.014, 0.044), Vector3(0, 0.012, 0.004), "#c9b26a r0.4 m0.3")
	for side: float in [-1.0, 1.0]:
		mold.ball(Vector3.ONE * 0.013, Vector3(0.012 * side, 0.042, 0.027), "#d9c26a r0.3", Vector3.ZERO, 8)
		mold.ball(Vector3.ONE * 0.007, Vector3(0.0145 * side, 0.044, 0.031), "#17120f r0.2", Vector3.ZERO, 6)
		mold.ball(Vector3(0.016, 0.016, 0.044), Vector3(0.028 * side, 0.013, -0.014), GREEN, Vector3(12, -22 * side, 0), 8)
		mold.ball(Vector3(0.02, 0.006, 0.026), Vector3(0.035 * side, 0.004, 0.002), GREEN, Vector3.ZERO, 8)
		mold.ball(Vector3(0.012, 0.022, 0.012), Vector3(0.021 * side, 0.01, 0.026), GREEN, Vector3(0, 0, 14 * side), 8)
	mold.box(Vector3(0.012, 0.003, 0.03), Vector3(0, 0.006, -0.036), "#a9a294 r0.3 m0.9", Vector3(16, 0, 0), 0.001) # The spring.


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


static func _gull(mold: PierRollingMold) -> void:
	const WHITE := "#d3cbb8 r1"
	mold.ball(Vector3(0.13, 0.12, 0.17), Vector3(0, 0.066, 0), WHITE, Vector3(-14, 0, 0))
	mold.ball(Vector3(0.09, 0.086, 0.088), Vector3(0, 0.148, 0.05), WHITE)
	mold.lathe([Vector2(0.018, 0), Vector2(0.011, 0.028), Vector2(0, 0.042)], Vector3(0, 0.146, 0.088), "#c98a35 r1", Vector3(98, 0, 0), 10)
	_eyes(mold, 0.026, 0.162, 0.083, 0.013)
	mold.ball(Vector3(0.07, 0.03, 0.08), Vector3(0, 0.074, -0.088), "#3a3d40 r1", Vector3(16, 0, 0), 10)
	for side: float in [-1.0, 1.0]:
		mold.ball(Vector3(0.036, 0.075, 0.13), Vector3(0.062 * side, 0.075, -0.012), "#83898a r1", Vector3(-16, 6 * side, 12 * side), 12)
		mold.ball(Vector3(0.05, 0.014, 0.056), Vector3(0.032 * side, 0.007, 0.052), "#c98a35 r1", Vector3(0, 14 * side, 0), 10)


## The big one. He sits 0.72 m tall. His head is a part of its own.
const BEAR := "#7a5c42 r1"
const PALE_BEAR := "#a98d6c r1"


static func _bear_body(mold: PierRollingMold) -> void:
	mold.ball(Vector3(0.36, 0.42, 0.32), Vector3(0, 0.2, 0), BEAR, Vector3.ZERO, 22)
	mold.ball(Vector3(0.24, 0.28, 0.12), Vector3(0, 0.19, 0.112), PALE_BEAR, Vector3.ZERO, 18)
	mold.ring(0.105, 0.017, Vector3(0, 0.395, 0.01), "#8f3d31 r0.8", Vector3.ZERO, 20) # A ribbon that was red.
	for side: float in [-1.0, 1.0]:
		mold.ball(Vector3(0.15, 0.14, 0.28), Vector3(0.12 * side, 0.07, 0.17), BEAR, Vector3(0, 18 * side, 0), 16)
		mold.ball(Vector3(0.115, 0.12, 0.03), Vector3(0.161 * side, 0.074, 0.297), PALE_BEAR, Vector3(0, 18 * side, 0), 14)
		mold.ball(Vector3(0.11, 0.26, 0.12), Vector3(0.185 * side, 0.26, 0.075), BEAR, Vector3(-38, 0, 24 * side), 16)
		mold.ball(Vector3(0.09, 0.034, 0.02), Vector3(0.04 * side, 0.38, 0.122), "#8f3d31 r0.8", Vector3(0, 0, 20 * side), 10)
		mold.box(Vector3(0.026, 0.12, 0.004), Vector3(0.022 * side, 0.32, 0.136), "#8f3d31 r0.8", Vector3(-6, 0, 8 * side))
	for i: int in 5: # Somebody sewed him up again.
		mold.box(Vector3(0.018, 0.003, 0.004), Vector3(0.1, 0.27 - i * 0.02, 0.146 + 0.003 * i), "#2a2320 r1", Vector3(0, 38, 8), 0.001)


static func _bear_head(mold: PierRollingMold) -> void:
	mold.ball(Vector3(0.29, 0.26, 0.25), Vector3(0, 0.12, 0), BEAR, Vector3.ZERO, 22)
	mold.ball(Vector3(0.14, 0.11, 0.1), Vector3(0, 0.085, 0.115), PALE_BEAR, Vector3.ZERO, 16)
	mold.ball(Vector3(0.045, 0.032, 0.03), Vector3(0, 0.12, 0.158), "#241a14 r0.45", Vector3.ZERO, 12)
	mold.tube([Vector3(0, 0.104, 0.166), Vector3(0, 0.076, 0.167), Vector3(-0.026, 0.062, 0.156)], 0.0028, "#241a14 r0.9", 5)
	mold.tube([Vector3(0, 0.076, 0.167), Vector3(0.026, 0.062, 0.156)], 0.0028, "#241a14 r0.9", 5)
	mold.ball(Vector3.ONE * 0.027, Vector3(-0.056, 0.152, 0.107), "#4a2a12 r0.12", Vector3.ZERO, 12)
	mold.rod(0.0145, 0.006, Vector3(0.056, 0.152, 0.106), "#23262b r0.25", Vector3(72, 22, 0), 14) # A coat button for the other eye.
	for side: float in [-1.0, 1.0]:
		mold.ball(Vector3(0.096, 0.096, 0.045), Vector3(0.108 * side, 0.236, -0.01), BEAR, Vector3(0, 0, -14 * side), 14)
		mold.ball(Vector3(0.058, 0.058, 0.02), Vector3(0.107 * side, 0.232, 0.012), PALE_BEAR, Vector3(0, 0, -14 * side), 12)
