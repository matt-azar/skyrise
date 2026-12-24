class_name SuburbKitchen
extends Prop
## A run of kitchen counter, the same in both houses except for one thing. The
## one thing is in one house or the other, and changes after both have been
## visited. Nobody is told.

## clock, kettle, fruit, towel, calendar, mug and the letters on the fridge.
const THINGS := 7

@export var house := "w"

var _odd: Array[Node3D] = [] ## How each thing is in the odd house.
var _even: Array[Node3D] = []
var _kettle_at: Array[Node3D] = []
var _coils: Array[StandardMaterial3D] = []
var _lit: Array[bool] = [false, false]
var _heat := 0.0
var _steam: GPUParticles3D
var _whistle: AudioStreamPlayer3D
var _stove: Array[Interactable] = []


func _ready() -> void:
	for i: int in THINGS:
		_even.append(pivot(Vector3.ZERO))
		_odd.append(pivot(Vector3.ZERO))
	_make_things()
	_make_stove()
	_whistle = loop("loop_suburb_tone", Vector3(0.3, 1.0, 0.1), -30.0, 14.0)
	_whistle.pitch_scale = 2.35
	var town := SuburbTown.of(self)
	if not town.memory.has("odd"):
		town.memory["odd"] = [0, "e"]
		town.memory["seen"] = []
	town.whenever_unseen(self, 3.0, Vector3(0, 1.2, 0.3), _look_round)
	town.news.connect(func(what: StringName, _about: Dictionary) -> void:
		if what == &"odd":
			show_things())
	FloorManager.when_complete(_after_restore)


func _after_restore() -> void:
	show_things()


## Whether this kitchen is the one with something different about it.
func is_odd() -> bool:
	return String(SuburbTown.of(self).memory.odd[1]) == house


func show_things() -> void:
	for i: int in THINGS:
		var odd := is_odd() and int(SuburbTown.of(self).memory.odd[0]) == i
		_even[i].visible = not odd
		_odd[i].visible = odd
	for i: int in 2:
		_kettle_at[i].visible = i == (1 if _odd[1].visible else 0)


func _look_round() -> void:
	var town := SuburbTown.of(self)
	var seen: Array = town.memory.get("seen", [])
	if seen.size() >= 2 and town.distance_to_player(self) > 7.0:
		town.memory["seen"] = []
		town.memory["odd"] = [(int(town.memory.odd[0]) + 1 + randi() % (THINGS - 1)) % THINGS, "w" if randf() < 0.5 else "e"]
		town.tell(&"odd")


func _process(delta: float) -> void:
	var town := SuburbTown.of(self)
	if town.distance_to_player(self) < 2.6 and not house in (town.memory.get("seen", []) as Array):
		(town.memory.seen as Array).append(house)
	for i: int in 2:
		_coils[i].emission_energy_multiplier = move_toward(_coils[i].emission_energy_multiplier, 2.4 if _lit[i] else 0.0, delta * 0.5)
	var under := _lit[1 if _odd[1].visible else 0]
	_heat = move_toward(_heat, 1.0 if under else 0.0, delta / (14.0 if under else 6.0))
	_steam.emitting = _heat > 0.85
	_steam.position.x = 0.13 if not _odd[1].visible else 0.45
	if (_heat >= 1.0) != _whistle.playing:
		_whistle.playing = _heat >= 1.0


func is_boiling() -> bool:
	return _heat >= 1.0


func _make_stove() -> void:
	for i: int in 2:
		var x := 0.14 + 0.32 * i
		var coil := StandardMaterial3D.new()
		coil.albedo_color = Color("#2a2826")
		coil.roughness = 0.5
		coil.emission_enabled = true
		coil.emission = Color("#ff4a18")
		coil.emission_energy_multiplier = 0.0
		var spiral: Array[Vector3] = []
		for k: int in 50:
			spiral.append(Vector3(cos(k * 0.4), 0, sin(k * 0.4)) * (0.02 + 0.0017 * k) + Vector3(x, 0.925, 0.12))
		tube(spiral, 0.005, "#2a2826").material_override = coil
		_coils.append(coil)
		var knob := pivot(Vector3(x, 0.8, 0.315))
		cylinder(0.022, 0.025, Vector3(0, 0, 0.01), "#22242a r0.4", knob).rotation.x = PI / 2.0
		box(Vector3(0.006, 0.036, 0.008), Vector3(0, 0, 0.024), "#e8e4d6 r0.4", knob)
		var made := handle("Turn on the burner", Vector3(0.1, 0.09, 0.08), Vector3(0, 0, 0.02), func(_player: Player) -> void:
			_lit[i] = not _lit[i]
			sound("suburb_key", Vector3(x, 0.8, 0.3), -12.0, 1.3)
			create_tween().tween_property(knob, ^"rotation:z", -2.2 if _lit[i] else 0.0, 0.15)
			_stove[i].prompt = "Turn off the burner" if _lit[i] else "Turn on the burner", knob)
		made.name = "Burner%d" % (i + 1)
		_stove.append(made)
	_steam = GPUParticles3D.new()
	_steam.position = Vector3(0.13, 1.09, 0.16)
	_steam.amount = 22
	_steam.lifetime = 1.4
	_steam.emitting = false
	var motion := ParticleProcessMaterial.new()
	motion.direction = Vector3(0.3, 1, 0.3)
	motion.spread = 14.0
	motion.initial_velocity_min = 0.25
	motion.initial_velocity_max = 0.45
	motion.gravity = Vector3(0, 0.15, 0)
	motion.scale_min = 0.5
	motion.scale_max = 1.6
	_steam.process_material = motion
	var puff := QuadMesh.new()
	puff.size = Vector2(0.09, 0.09)
	puff.material = SuburbDinner.steam_material()
	_steam.draw_pass_1 = puff
	add_child(_steam)


func _make_things() -> void:
	# The clock: ten past eight, or a quarter to.
	cylinder(0.13, 0.03, Vector3(-0.45, 2.02, -0.28), "#b5483c r0.4").rotation.x = PI / 2.0
	cylinder(0.112, 0.004, Vector3(-0.45, 2.02, -0.263), "#f6f1e2 r0.5").rotation.x = PI / 2.0
	for i: int in 12:
		var a := TAU * i / 12.0
		box(Vector3(0.005, 0.016, 0.003), Vector3(-0.45 + sin(a) * 0.098, 2.02 + cos(a) * 0.098, -0.259), "#2b2d33 r0.5").rotation.z = -a
	for pair: Array in [[_even[0], 245.0, 60.0], [_odd[0], 232.5, 270.0]]:
		for hand: Array in [[pair[1], 0.055, 0.008], [pair[2], 0.085, 0.005]]:
			var arm := pivot(Vector3(-0.45, 2.02, -0.257), pair[0])
			arm.rotation.z = -deg_to_rad(hand[0])
			box(Vector3(hand[2], hand[1], 0.003), Vector3(0, float(hand[1]) / 2.0, 0), "#2b2d33 r0.5", arm)
	# The kettle, on one burner or the other.
	for i: int in 2:
		var kettle := pivot(Vector3(0.14 + 0.32 * i, 0.93, 0.12))
		lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.092, 0.03), Vector2(0.075, 0.1), Vector2(0.03, 0.13), Vector2(0, 0.135)], Vector3.ZERO, "#5f9a8c r0.25 m0.1", kettle)
		tube([Vector3(-0.07, 0.09, 0), Vector3(-0.05, 0.19, 0), Vector3(0.05, 0.19, 0), Vector3(0.07, 0.09, 0)], 0.008, "#22242a r0.5", kettle)
		tube([Vector3(0, 0.06, 0.07), Vector3(0, 0.1, 0.12), Vector3(0, 0.125, 0.135)], 0.012, "#5f9a8c r0.25 m0.1", kettle)
		_kettle_at.append(kettle)
	# Fruit: four apples, or three and a lemon.
	lathe([Vector2(0.05, 0), Vector2(0.055, 0.012), Vector2(0.14, 0.07), Vector2(0.135, 0.075), Vector2(0.05, 0.02), Vector2(0, 0.02)], Vector3(-0.78, 0.92, 0.05), "#e8e4d6 r0.3")
	for i: int in 4:
		var at := Vector3(-0.78, 0.985, 0.05) + Vector3(cos(i * PI / 2.0), 0.0, sin(i * PI / 2.0)) * 0.055
		if i > 0:
			ball(0.037, at, "#b5382c r0.3")
			tube([at + Vector3(0, 0.03, 0), at + Vector3(0.004, 0.047, 0)], 0.002, "#4a3a28 r0.8")
	ball(0.037, Vector3(-0.725, 0.985, 0.05), "#b5382c r0.3", _even[2])
	ball(0.034, Vector3(-0.725, 0.985, 0.05), "#ecd04a r0.4", _odd[2]).scale = Vector3(1, 0.9, 1.25)
	# The towel over the oven rail.
	for pair: Array in [[_even[3], "#6f93b5 r0.95"], [_odd[3], "#b5564a r0.95"]]:
		box(Vector3(0.2, 0.3, 0.012), Vector3(0.3, 0.56, 0.352), pair[1], pair[0])
		box(Vector3(0.2, 0.03, 0.013), Vector3(0.3, 0.46, 0.353), "#efe9dc r0.95", pair[0])
	# The calendar. It is October, or it is still October.
	for pair: Array in [[_even[4], "OCTOBER", "#8fa67c"], [_odd[4], "OCTOBER II", "#c98a7d"]]:
		box(Vector3(0.24, 0.17, 0.004), Vector3(-1.02, 1.62, -0.296), String(pair[2]) + " r0.7", pair[0])
		box(Vector3(0.24, 0.19, 0.004), Vector3(-1.02, 1.44, -0.296), "#f4f0e4 r0.7", pair[0])
		words(pair[1], 0.026, Vector3(-1.02, 1.51, -0.292), Color("#7a2a22"), "sign", pair[0])
		for i: int in 28:
			box(Vector3(0.012, 0.01, 0.002), Vector3(-1.11 + 0.03 * (i % 7), 1.475 - 0.028 * (i / 7), -0.293), "#8c8f86 r0.7", pair[0])
	# Mugs on hooks: four, or five.
	for i: int in 5:
		var parent: Node3D = self if i < 4 else _odd[5]
		var x := -0.95 + 0.11 * i
		lathe([Vector2(0.034, 0), Vector2(0.036, 0.075), Vector2(0.032, 0.075), Vector2(0.03, 0.006), Vector2(0, 0.006)], Vector3(x, 1.19, -0.2), "#a9c0d9 r0.3", parent)
		tube([Vector3(x, 1.265, -0.2), Vector3(x, 1.285, -0.2), Vector3(x, 1.29, -0.29)], 0.003, "brass", parent)
	# Letters on the fridge.
	for pair: Array in [[_even[6], "MILK EGGS"], [_odd[6], "MILK LEGS"]]:
		for i: int in String(pair[1]).length():
			if String(pair[1])[i] != " ":
				var letter := words(String(pair[1])[i], 0.055, Vector3(1.29 + 0.062 * (i % 5), 1.42 - 0.08 * (i / 5), 0.358), Color(["#b5382c", "#d8a824", "#4d7ab5", "#5b9a55"][(i * 3) % 4]), "round", pair[0])
				letter.rotation.z = sin(i * 2.7) * 0.18
