class_name DinerCarThings
extends RefCounted
## What people left in their cars at the drive-in at 10:26. Each owner has a few
## things to look at and something in the glove box.

const PICTURES := "res://art/textures/diner_cars/things.webp"
## Which corner of the picture sheet lies in the glove box.
const PAPERS: Dictionary[String, int] = {"family": 0, "yours": 1, "skip": 0, "sweet": 3, "letterman": 3, "ivy": 2}
const SEEN := 16.0


static func furnish(car: DinerCar, whose: String) -> void:
	match whose:
		"family":
			_family(car)
		"yours":
			_yours(car)
		"skip":
			_skip(car)
		"sweet":
			_sweet(car)
		"letterman":
			_letterman(car)
		"ivy":
			_ivy(car)


## The papers inside the glove box, seen when its lid is down.
static func fill_glove(car: DinerCar, hole: Node3D, whose: String) -> void:
	if not PAPERS.has(whose):
		return
	_picture(car, PAPERS[whose], Vector2(0.15, 0.10), Vector3(-0.06, -0.002, 0.003), hole).rotation.z = 0.09
	_picture(car, (PAPERS[whose] + 2) % 4, Vector2(0.12, 0.085), Vector3(0.09, -0.008, 0.0035), hole).rotation.z = -0.12


static func _picture(car: DinerCar, cell: int, size: Vector2, at: Vector3, parent: Node3D) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load(PICTURES)
	paper.uv1_scale = Vector3(0.5, 0.5, 1)
	paper.uv1_offset = Vector3(0.5 * (cell % 2), 0.5 * (cell / 2), 0)
	paper.roughness = 0.9
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = paper
	var made := car.part(quad, at, parent)
	made.visibility_range_end = 5.0
	return made


## Something to look at from a seat.
static func _look(car: DinerCar, prompt: String, size: Vector3, at: Vector3, words: String) -> void:
	car._reach(prompt, size, at, func(_player: Player) -> void: Captions.say(car, words))


static func _place(car: DinerCar, at: Vector3, yaw := 0.0) -> Node3D:
	var made := car.pivot(at, car._shell)
	made.rotation.y = deg_to_rad(yaw)
	return made


static func _hang(car: DinerCar) -> Vector3:
	var mirror: Array = car.spec.mirror
	return Vector3(mirror[0], float(mirror[1]) - 0.02, mirror[2])


## On the passenger's side of the seat, toward the door.
static func _seat(car: DinerCar, x := -0.62) -> Vector3:
	return Vector3(x, car.spec.cushion, car.spec.seat)


static func _back_seat(car: DinerCar, x := 0.0) -> Vector3:
	return Vector3(x, car.spec.rear_cushion, float(car.spec.rear[2]) + 0.08)


static func _dash(car: DinerCar, x: float) -> Vector3:
	return Vector3(x, car.spec.dash[0], float(car.spec.dash[1]) + 0.13)


static func _blanket(car: DinerCar, at: Vector3, yaw: float, color: String, stripe: String) -> void:
	var pile := _place(car, at, yaw)
	for i: int in 3:
		car.rounded(Vector3(0.40 - 0.012 * i, 0.034, 0.30 - 0.01 * i), 0.016, Vector3(0.004 * i, 0.017 + 0.032 * i, 0), color, pile).visibility_range_end = SEEN
	for x: float in [-0.12, 0.0, 0.12]:
		car.box(Vector3(0.022, 0.0015, 0.275), Vector3(x + 0.008, 0.1005, 0), stripe, pile).visibility_range_end = 9.0
		car.box(Vector3(0.022, 0.09, 0.0015), Vector3(x + 0.004, 0.05, 0.1505), stripe, pile).visibility_range_end = 9.0


static func _family(car: DinerCar) -> void:
	_blanket(car, _back_seat(car, 0.42), 8.0, "#8a3b2c r0.98", "#e2d3a2 r0.98")
	_look(car, "Plaid blanket", Vector3(0.42, 0.14, 0.32), _back_seat(car, 0.42) + Vector3(0, 0.06, 0), "Still warm on one side. Popcorn in the folds.")
	var bear := _place(car, _back_seat(car, -0.10) + Vector3(0, 0.0, -0.10), -14.0)
	car.ball(0.075, Vector3(0, 0.08, 0), "#9a6a3c r0.98", bear)
	car.ball(0.055, Vector3(0, 0.19, 0.01), "#9a6a3c r0.98", bear)
	for side: float in [-1.0, 1.0]:
		car.ball(0.021, Vector3(0.042 * side, 0.235, 0.0), "#8a5c32 r0.98", bear)
		car.ball(0.030, Vector3(0.055 * side, 0.03, 0.075), "#8a5c32 r0.98", bear)
		car.ball(0.026, Vector3(0.078 * side, 0.11, 0.03), "#8a5c32 r0.98", bear)
		car.ball(0.0055, Vector3(0.02 * side, 0.20, 0.06), "#17120e r0.2", bear)
	car.ball(0.024, Vector3(0, 0.178, 0.052), "#c39a66 r0.98", bear)
	_look(car, "Bear", Vector3(0.2, 0.28, 0.2), _back_seat(car, -0.10) + Vector3(0, 0.12, -0.08), "He has the best seat. His name is Major.")
	var cooler := _place(car, Vector3(0.25, 0.575, -2.0), 4.0)
	car.rounded(Vector3(0.52, 0.30, 0.34), 0.03, Vector3(0, 0.15, 0), "#b9322a r0.35 m0.2", cooler).visibility_range_end = SEEN
	car.rounded(Vector3(0.53, 0.05, 0.35), 0.02, Vector3(0, 0.325, 0), "#efe8d6 r0.4", cooler).visibility_range_end = SEEN


static func _yours(car: DinerCar) -> void:
	# The mirror stands too low on an open car to hang anything from it, so the dice lie on the dash.
	var dice := _place(car, _dash(car, 0.02), 0.0)
	car.box(Vector3(0.09, 0.0015, 0.0015), Vector3(0, 0.002, 0.03), "#f0e6d0 r0.8", dice)
	for i: int in 2:
		var die := car.rounded(Vector3.ONE * 0.050, 0.009, Vector3(-0.045 + 0.09 * i, 0.025, 0.0), "#f3ead6 r0.95", dice)
		die.rotation.y = 0.3 + i
		for dot: Vector2 in [Vector2(-0.013, -0.013), Vector2(0.013, 0.013), Vector2.ZERO]:
			car.cylinder(0.005, 0.001, Vector3(dot.x, dot.y, -0.0254), "#1f7f78 r0.9", die).rotation.x = PI / 2.0
			car.cylinder(0.005, 0.001, Vector3(dot.x, 0.0254, dot.y), "#1f7f78 r0.9", die)
	_look(car, "Plush dice", Vector3(0.16, 0.07, 0.08), _dash(car, 0.02) + Vector3(0, 0.03, 0), "Three and three. They always stop on three and three.")
	var glasses := _place(car, _dash(car, -0.18), 24.0)
	for side: float in [-1.0, 1.0]:
		var lens := car.cylinder(0.024, 0.003, Vector3(0.032 * side, 0.022, 0), "#0f1c1c r0.08", glasses)
		lens.rotation.x = PI / 2.0 - 0.15
		car.box(Vector3(0.003, 0.004, 0.10), Vector3(0.058 * side, 0.028, 0.05), "#e9dfc6 r0.3", glasses)
	car.box(Vector3(0.118, 0.007, 0.004), Vector3(0, 0.040, 0), "#e9dfc6 r0.3", glasses)
	_look(car, "Sunglasses", Vector3(0.14, 0.07, 0.14), _dash(car, -0.18) + Vector3(0, 0.03, 0.02), "For the drive west. It is a quarter past ten at night.")


static func _skip(car: DinerCar) -> void:
	var flask := _place(car, _seat(car, -0.58) + Vector3(0, 0, -0.10), 0.0)
	car.cylinder(0.042, 0.20, Vector3(0, 0.10, 0), "#7c2320 r0.35 m0.3", flask)
	car.cylinder(0.043, 0.012, Vector3(0, 0.20, 0), "#cfd2d6 r0.2 m1", flask)
	car.cylinder(0.036, 0.065, Vector3(0, 0.235, 0), "#cfc7b4 r0.3 m0.4", flask)
	_look(car, "Thermos", Vector3(0.12, 0.28, 0.12), _seat(car, -0.58) + Vector3(0, 0.13, -0.10), "Coffee. A cook who drinks somebody else's coffee is not to be trusted, it says on the tape.")
	var hat := _place(car, _dash(car, -0.42), -20.0)
	car.lathe([Vector2(0.115, 0.0), Vector2(0.118, 0.006), Vector2(0.074, 0.016), Vector2(0.066, 0.06), Vector2(0.045, 0.072), Vector2(0.0, 0.07)], Vector3.ZERO, "#c9c0a4 r0.95", hat)
	car.cylinder(0.071, 0.012, Vector3(0, 0.022, 0), "#4a5a3c r0.95", hat)
	_look(car, "Fishing hat", Vector3(0.24, 0.09, 0.24), _dash(car, -0.42) + Vector3(0, 0.04, 0), "Three flies in the band. Saturday was going to be the day.")


static func _sweet(car: DinerCar) -> void:
	var from := _hang(car)
	var shoe := _place(car, from + Vector3(0, -0.12, -0.012), 35.0)
	car.box(Vector3(0.0015, 0.12, 0.0015), Vector3(0, 0.06, 0), "#d8c49a r0.9", shoe)
	car.rounded(Vector3(0.036, 0.012, 0.078), 0.005, Vector3(0, -0.044, 0.008), "#b98a4a r0.35 m0.7", shoe)
	car.rounded(Vector3(0.034, 0.030, 0.040), 0.012, Vector3(0, -0.024, -0.010), "#b98a4a r0.35 m0.7", shoe)
	car.ball(0.0185, Vector3(0, -0.032, 0.028), "#b98a4a r0.35 m0.7", shoe)
	_look(car, "Baby shoe", Vector3(0.07, 0.09, 0.1), from + Vector3(0, -0.15, -0.012), "Dipped in bronze. On the sole, in tiny letters: first steps, March 3.")
	_blanket(car, _back_seat(car, -0.30), -6.0, "#e7dcc0 r0.98", "#7fa6b8 r0.98")
	_look(car, "Knitted blanket", Vector3(0.42, 0.14, 0.32), _back_seat(car, -0.30) + Vector3(0, 0.06, 0), "Somebody small slept through the first feature here.")


static func _letterman(car: DinerCar) -> void:
	var at := _back_seat(car, 0.34)
	var jacket := _place(car, at + Vector3(0, 0.0, -0.06), -10.0)
	car.rounded(Vector3(0.44, 0.07, 0.34), 0.03, Vector3(0, 0.035, 0), "#1f3f78 r0.98", jacket).visibility_range_end = SEEN
	for side: float in [-1.0, 1.0]:
		var sleeve := car.rounded(Vector3(0.12, 0.065, 0.36), 0.03, Vector3(0.17 * side, 0.082, 0.03), "#efe4c8 r0.6", jacket)
		sleeve.rotation = Vector3(0, 0.55 * side, 0)
		sleeve.visibility_range_end = SEEN
	car.rounded(Vector3(0.30, 0.03, 0.045), 0.012, Vector3(0, 0.078, -0.155), "#c9a23a r0.98", jacket).visibility_range_end = 10.0
	var letter := car.words("C", 0.17, Vector3(0, 0.0755, 0.02), Color("f0d06a"), "bold", jacket)
	letter.rotation = Vector3(-PI / 2.0, PI, 0)
	letter.outline_size = 10
	letter.outline_modulate = Color("f4ecd4")
	letter.visibility_range_end = 9.0
	_look(car, "Letter jacket", Vector3(0.46, 0.18, 0.40), at + Vector3(0, 0.09, -0.04), "Track and field. The name tag says Dale, and under it, in lipstick, mine.")
	var from := _hang(car)
	var tassel := _place(car, from + Vector3(0, -0.05, -0.012), 0.0)
	car.box(Vector3(0.002, 0.05, 0.002), Vector3(0, 0.02, 0), "#e2bd4c r0.9", tassel)
	car.cylinder(0.007, 0.012, Vector3(0, -0.008, 0), "#e2bd4c r0.9", tassel)
	car.cylinder(0.010, 0.07, Vector3(0, -0.048, 0), "#1f3f78 r0.98", tassel)
	_look(car, "Tassel", Vector3(0.06, 0.12, 0.05), from + Vector3(0, -0.07, -0.012), "Class of 1957.")


static func _ivy(car: DinerCar) -> void:
	var vase := _place(car, _dash(car, 0.0), 0.0)
	car.lathe([Vector2(0.018, 0.0), Vector2(0.026, 0.02), Vector2(0.024, 0.05), Vector2(0.012, 0.075), Vector2(0.015, 0.085)], Vector3.ZERO, "#f4efe0 r0.2", vase)
	car.tube([Vector3(0, 0.07, 0), Vector3(0.004, 0.12, 0.004), Vector3(0.018, 0.155, -0.012)], 0.0038, "#3f6a38 r0.8", vase)
	for i: int in 7:
		var turn := TAU * i / 7.0
		car.ball(0.010, Vector3(0.018 + cos(turn) * 0.014, 0.158 + sin(turn) * 0.014, -0.016), "#f6f2e6 r0.8", vase)
	car.ball(0.008, Vector3(0.018, 0.158, -0.020), "#e8b93a r0.8", vase)
	_look(car, "Daisy", Vector3(0.09, 0.2, 0.09), _dash(car, 0.0) + Vector3(0, 0.09, 0), "Fresh this morning. It is fresh every morning.")
	_blanket(car, _back_seat(car, 0.0), 0.0, "#5d7f86 r0.98", "#f1e7d0 r0.98")
	_look(car, "Folded blanket", Vector3(0.42, 0.14, 0.32), _back_seat(car, 0.0) + Vector3(0, 0.06, 0), "Folded for two. It has never been unfolded.")
