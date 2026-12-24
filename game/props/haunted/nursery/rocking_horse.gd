class_name HauntedRockingHorse
extends HauntedNursery
## A dapple rocking horse, big enough to ride. Riding it gets it going. Left
## alone, it rocks by itself, and stops when you look.

const TILT := 0.15 # Radians, going well.

var swing := 0.0 # How hard it rocks, from 0 to 1.

var _body: Node3D
var _seat: Seat
var _time := 0.0
var _side := 1.0


func _ready() -> void:
	_body = pivot(Vector3(0, 0, 0))
	_carve()
	_seat = Seat.new()
	_seat.name = "Seat1"
	_seat.prompt = "Ride the horse"
	_seat.size = Vector3(0.5, 1.2, 1.0)
	_seat.position = Vector3(0, 0.86, -0.08)
	_body.add_child(_seat)
	handle("Pat the horse", Vector3(0.2, 0.36, 0.34), Vector3(0, 1.18, 0.42), func(_by: Player) -> void:
		swing = maxf(swing, 0.35)
		say(["Painted eyes. They follow the hay.", "His name is Captain. It is carved under the saddle.", "Worn smooth here, by small hands."].pick_random()), _body)
	HauntedHouse.behind_back(self, 11.0, Vector3(0, 0.8, 0), func() -> void:
		if away() < 9.0 and swing < 0.2:
			swing = 0.8)


func _process(delta: float) -> void:
	var player := _seat.sitter
	if player != null:
		swing = move_toward(swing, 1.0, delta * 0.3)
	else:
		swing = move_toward(swing, 0.0, delta * (0.22 if is_watched(Vector3(0, 0.8, 0)) else 0.03))
	if swing <= 0.0 and is_zero_approx(_body.rotation.x):
		return
	var before := sin(_time)
	_time += delta * 3.1
	var tilt := sin(_time) * TILT * swing
	_body.rotation.x = tilt
	_body.position.z = tilt * 0.35 # Rolls on its bows.
	_body.position.y = 0.05 * absf(tilt) / TILT * 0.4
	if signf(before) != signf(sin(_time)) and away() < 12.0:
		_side = -_side
		sound(N + "rock", Vector3(0, 0.1, 0), linear_to_db(clampf(swing, 0.05, 1.0)) - 8.0, 1.0 + _side * 0.05)


func _carve() -> void:
	var hide := Blocks.material("#b9b2a4 r0.5")
	var root := pivot(Vector3.ZERO, _body)
	# Barrel, neck and head in one skin each.
	part(loft([Vector3(0, 0.74, -0.46), Vector3(0, 0.76, -0.42), Vector3(0, 0.765, -0.32), Vector3(0, 0.735, -0.12), Vector3(0, 0.735, 0.08), Vector3(0, 0.76, 0.22), Vector3(0, 0.79, 0.31), Vector3(0, 0.8, 0.35)],
			[Vector2(0.02, 0.02), Vector2(0.11, 0.115), Vector2(0.155, 0.155), Vector2(0.142, 0.14), Vector2(0.145, 0.15), Vector2(0.14, 0.16), Vector2(0.095, 0.12), Vector2(0.02, 0.03)], hide, 20), Vector3.ZERO, root)
	part(loft([Vector3(0, 0.78, 0.2), Vector3(0, 0.92, 0.3), Vector3(0, 1.08, 0.38), Vector3(0, 1.2, 0.41), Vector3(0, 1.27, 0.42)],
			[Vector2(0.1, 0.15), Vector2(0.075, 0.12), Vector2(0.058, 0.088), Vector2(0.052, 0.074), Vector2(0.03, 0.04)], hide, 16), Vector3.ZERO, root)
	part(loft([Vector3(0, 1.27, 0.37), Vector3(0, 1.255, 0.41), Vector3(0, 1.215, 0.49), Vector3(0, 1.15, 0.58), Vector3(0, 1.095, 0.65), Vector3(0, 1.07, 0.68)],
			[Vector2(0.03, 0.04), Vector2(0.056, 0.074), Vector2(0.054, 0.076), Vector2(0.038, 0.05), Vector2(0.038, 0.046), Vector2(0.02, 0.026)], hide, 16), Vector3.ZERO, root)
	for side: float in [-1.0, 1.0]:
		part(loft([Vector3(side * 0.03, 1.27, 0.39), Vector3(side * 0.036, 1.32, 0.395), Vector3(side * 0.032, 1.37, 0.405)], [Vector2(0.02, 0.014), Vector2(0.017, 0.01), Vector2(0.002, 0.002)], hide, 8), Vector3.ZERO, root)
		ball(0.017, Vector3(side * 0.049, 1.235, 0.475), "#0c0806 r0.05", root)
		ball(0.009, Vector3(side * 0.03, 1.105, 0.665), "#3a2020 r0.6", root)
		# Legs at a flying gallop.
		part(loft([Vector3(side * 0.09, 0.7, 0.23), Vector3(side * 0.115, 0.55, 0.36), Vector3(side * 0.13, 0.46, 0.44), Vector3(side * 0.14, 0.33, 0.55), Vector3(side * 0.145, 0.25, 0.62)],
				[Vector2(0.05, 0.075), Vector2(0.042, 0.052), Vector2(0.034, 0.038), Vector2(0.022, 0.024), Vector2(0.026, 0.028)], hide, 12), Vector3.ZERO, root)
		part(loft([Vector3(side * 0.09, 0.72, -0.32), Vector3(side * 0.115, 0.55, -0.44), Vector3(side * 0.13, 0.45, -0.47), Vector3(side * 0.14, 0.34, -0.58), Vector3(side * 0.145, 0.25, -0.65)],
				[Vector2(0.06, 0.1), Vector2(0.048, 0.062), Vector2(0.035, 0.042), Vector2(0.022, 0.025), Vector2(0.026, 0.028)], hide, 12), Vector3.ZERO, root)
		for foot: float in [0.63, -0.66]:
			part(loft([Vector3(side * 0.145, 0.255, foot - signf(foot) * 0.012), Vector3(side * 0.146, 0.2, foot + signf(foot) * 0.026)], [Vector2(0.03, 0.032), Vector2(0.036, 0.04)], Blocks.material("#241c18 r0.4"), 10), Vector3.ZERO, root)
		# The bows it rocks on.
		var bow: Array[Vector3] = []
		var wide: Array[Vector2] = []
		for i: int in 19:
			var z := lerpf(-0.95, 0.95, i / 18.0)
			bow.append(Vector3(side * 0.2, 0.035 + 0.19 * pow(absf(z) / 0.95, 2.2), z))
			wide.append(Vector2(0.02, 0.032))
		part(loft(bow, wide, Blocks.material("#7c1f1c r0.4"), 10), Vector3.ZERO, root)
	for z: float in [-0.66, 0.63]:
		rounded(Vector3(0.44, 0.03, 0.09), 0.01, Vector3(0, 0.17, z), "#7c1f1c r0.4", root)
	for z: float in [-0.3, 0.3]:
		rounded(Vector3(0.42, 0.024, 0.05), 0.008, Vector3(0, 0.07, z), "#7c1f1c r0.4", root)
	# Mane and tail of real hair, saddle, girth and bridle.
	for i: int in 26:
		var t := i / 25.0
		var top := Vector3(0, 1.3, 0.38).lerp(Vector3(0, 0.95, 0.17), t) + Vector3(0, 0.015 * sin(i * 2.0), -0.02 - 0.03 * sin(t * PI))
		var fall := 1.0 if i % 3 else -1.0
		part(loft([top + Vector3(0, 0.01, 0.02), top + Vector3(fall * 0.05, -0.01, 0), top + Vector3(fall * 0.09, -0.09, -0.01), top + Vector3(fall * 0.1, -0.17, 0.01 * sin(i * 3.0))], [Vector2(0.012, 0.012), Vector2(0.016, 0.012), Vector2(0.014, 0.009), Vector2(0.002, 0.002)], Blocks.material("#4a3f38 r0.9"), 6), Vector3.ZERO, root)
	for i: int in 9:
		var x := (i - 4) * 0.008
		part(loft([Vector3(x * 0.5, 0.81, -0.44), Vector3(x, 0.83, -0.53), Vector3(x * 1.8, 0.7, -0.62 - 0.01 * (i % 3)), Vector3(x * 2.4, 0.48 - 0.02 * (i % 4), -0.66)], [Vector2(0.012, 0.012), Vector2(0.018, 0.016), Vector2(0.018, 0.014), Vector2(0.003, 0.003)], Blocks.material("#4a3f38 r0.9"), 7), Vector3.ZERO, root)
	part(loft([Vector3(0, 0.88, -0.27), Vector3(0, 0.885, -0.24), Vector3(0, 0.862, -0.12), Vector3(0, 0.862, 0.02), Vector3(0, 0.9, 0.1), Vector3(0, 0.915, 0.13)], [Vector2(0.09, 0.02), Vector2(0.135, 0.035), Vector2(0.14, 0.03), Vector2(0.13, 0.03), Vector2(0.08, 0.03), Vector2(0.03, 0.015)], Blocks.material("#5a2418 r0.35"), 16), Vector3.ZERO, root)
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.151, -0.02), Vector2(0.156, -0.02), Vector2(0.156, 0.02), Vector2(0.151, 0.02)]), Blocks.material("#3a1a14 r0.5"), 28), Vector3(0, 0.735, -0.02), root).rotation.x = PI / 2.0
	for ring: Array in [[Vector3(0, 1.13, 0.605), 0.045, 0.95], [Vector3(0, 1.225, 0.47), 0.062, 0.95]]:
		part(HauntedShapes.lathe(PackedVector2Array([Vector2(float(ring[1]), -0.007), Vector2(float(ring[1]) + 0.004, -0.007), Vector2(float(ring[1]) + 0.004, 0.007), Vector2(float(ring[1]), 0.007)]), Blocks.material("#6e1a1a r0.4"), 24, Vector2(1, 1.3)), ring[0], root).rotation.x = float(ring[2])
	var rein: Array[Vector3] = [Vector3(0.052, 1.12, 0.6), Vector3(0.1, 0.98, 0.42), Vector3(0.08, 0.95, 0.2), Vector3(0, 0.96, 0.15), Vector3(-0.08, 0.95, 0.2), Vector3(-0.1, 0.98, 0.42), Vector3(-0.052, 1.12, 0.6)]
	tube(rein, 0.005, "#6e1a1a r0.4", root)
	for i: int in 34: # Dapples.
		var angle := lerpf(-1.1, 1.1, fmod(i * 0.618, 1.0)) + (0.0 if i % 2 == 0 else PI)
		var z := lerpf(-0.38, 0.24, fmod(i * 0.377, 1.0))
		var wide := lerpf(0.138, 0.15, absf(z))
		part(HauntedShapes.sphere(Vector3(0.008, 0.035 + 0.02 * sin(i), 0.04), Blocks.material("#8a857c r0.5"), 8), Vector3(cos(angle) * wide, 0.74 + sin(angle) * wide * 0.98, z), root).rotation.z = angle
	fuse(root)
