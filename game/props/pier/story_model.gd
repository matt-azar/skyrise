extends Prop
## The model Mr. Marchbanks showed to the bank: the pier as he meant it, over
## water. A switch lights it and sets it going.

const DECK := 0.93
const CREAM := "#d8c79c r0.8"
const CORAL := "#a8503f r0.8"
const TEAL := "#4b7f79 r0.8"
const WOOD := "#8a6a42 r0.9"

var is_on := false

var _wheel: Node3D
var _carousel: Node3D
var _train: Node3D
var _bulbs: PierBulbs
var _knob: Node3D
var _light: OmniLight3D
var _track := Curve3D.new()
var _speed := 0.0
var _ran := 0.0


func _ready() -> void:
	remember()
	var art := BowlingAssembly.new()
	art.box(Vector3(1.24, 0.016, 0.3), Vector3(0.08, DECK - 0.008, 0), WOOD)
	art.box(Vector3(0.26, 0.02, 0.62), Vector3(-0.64, 0.852, 0), "#b9a878 r1")
	for i: int in 15: # Boards and piles
		art.box(Vector3(0.002, 0.001, 0.3), Vector3(-0.52 + i * 0.085, DECK + 0.0005, 0), "#5f4429 r0.9")
		for z: float in [-0.13, 0.0, 0.13]:
			art.cylinder(0.005, 0.085, Vector3(-0.46 + i * 0.08, 0.882, z), "#5b4a36 r1", Vector3.ZERO, 6)
	for side: float in [-1.0, 1.0]: # Rails
		art.box(Vector3(1.22, 0.003, 0.003), Vector3(0.08, DECK + 0.024, side * 0.146), CREAM)
		for i: int in 25:
			art.box(Vector3(0.002, 0.024, 0.002), Vector3(-0.52 + i * 0.05, DECK + 0.012, side * 0.146), CREAM)
	# The gate, the booth, a hall and the lighthouse slide
	for z: float in [-0.1, 0.1]:
		art.box(Vector3(0.03, 0.15, 0.03), Vector3(-0.5, DECK + 0.075, z), CREAM)
		art.lathe([Vector2(0.024, 0), Vector2(0.012, 0.03), Vector2(0, 0.05)], Vector3(-0.5, DECK + 0.15, z), CORAL, Vector3.ZERO, 10)
	art.box(Vector3(0.012, 0.035, 0.2), Vector3(-0.5, DECK + 0.13, 0), TEAL)
	art.text("CLOUD PIER", 0.024, Vector3(-0.508, DECK + 0.13, 0), CREAM, "deco", Vector3(0, -90, 0))
	art.box(Vector3(0.2, 0.09, 0.1), Vector3(-0.32, DECK + 0.045, -0.085), CREAM)
	art.prism(PackedVector2Array([Vector2(-0.056, 0), Vector2(0.056, 0), Vector2(0.03, 0.035), Vector2(-0.03, 0.035)]), 0.21, Vector3(-0.32, DECK + 0.09, -0.085), CORAL, Vector3(0, 90, 0))
	for i: int in 5:
		art.box(Vector3(0.022, 0.05, 0.002), Vector3(-0.4 + i * 0.04, DECK + 0.03, -0.034), "#3b2a1c r0.6")
	art.lathe([Vector2(0.034, 0), Vector2(0.022, 0.16), Vector2(0.03, 0.163), Vector2(0.03, 0.17), Vector2(0.018, 0.172), Vector2(0.018, 0.195), Vector2(0.024, 0.197), Vector2(0, 0.22)], Vector3(0.62, DECK, 0.03), CREAM, Vector3.ZERO, 14)
	var spiral: Array[Vector3] = []
	for i: int in 41:
		var a := i / 40.0 * TAU * 2.2
		spiral.append(Vector3(0.62 + cos(a) * (0.036 + i * 0.0006), DECK + 0.155 - i * 0.0036, 0.03 + sin(a) * (0.036 + i * 0.0006)))
	art.tube(spiral, 0.005, CORAL, 6)
	# The coaster runs along the back and out over the water
	var points: Array[Vector3] = [Vector3(-0.2, 0.05, -0.11), Vector3(-0.02, 0.21, -0.12), Vector3(0.1, 0.07, -0.13), Vector3(0.24, 0.17, -0.2), Vector3(0.4, 0.06, -0.24), Vector3(0.58, 0.13, -0.21), Vector3(0.7, 0.08, -0.12), Vector3(0.66, 0.05, -0.06), Vector3(0.4, 0.04, -0.1), Vector3(0.1, 0.035, -0.08)]
	for i: int in points.size():
		var way := (points[(i + 1) % points.size()] - points[i - 1]) * 0.17
		_track.add_point(points[i] + Vector3(0, DECK, 0), -way, way)
	_track.add_point(points[0] + Vector3(0, DECK, 0), -(points[1] - points[-1]) * 0.17, Vector3.ZERO)
	var rail: Array[Vector3] = []
	var long := _track.get_baked_length()
	for i: int in 121:
		var at := _track.sample_baked(long * i / 120.0)
		rail.append(at)
		if i % 4 == 0:
			var foot := 0.85 if absf(at.z) > 0.15 else DECK
			art.box(Vector3(0.0025, at.y - foot, 0.012), Vector3(at.x, (at.y + foot) / 2.0, at.z), CREAM)
	art.tube(rail, 0.003, CORAL, 5)
	# The stand of the wheel, the ground of the carousel, and people
	for z: float in [0.04, 0.12]:
		for side: float in [-1.0, 1.0]:
			art.tube([Vector3(0.36 + side * 0.07, DECK, z), Vector3(0.36, DECK + 0.17, z)], 0.003, TEAL, 5)
	art.cylinder(0.078, 0.01, Vector3(-0.08, DECK + 0.005, 0.045), TEAL)
	for i: int in 30:
		var at := Vector3(-0.45 + fmod(i * 0.377, 1.1), DECK + 0.009, -0.02 + fmod(i * 0.213, 0.15))
		if Vector2(at.x + 0.08, at.z - 0.045).length() > 0.09:
			art.cylinder(0.003, 0.018, at, ["#2a3752 r0.9", CORAL, "#3b2a1c r0.9", CREAM][i % 4], Vector3.ZERO, 6)
	art.text("AS IT WILL BE", 0.022, Vector3(0, 0.787, 0.3915), "#2a1c12 r0.6", "sign")
	part(art.build(), Vector3.ZERO)
	_wheel = pivot(Vector3(0.36, DECK + 0.17, 0.08))
	var round_ := BowlingAssembly.new()
	for z: float in [-0.018, 0.018]:
		var hoop: Array[Vector3] = []
		for i: int in 33:
			hoop.append(Vector3(cos(TAU * i / 32.0) * 0.14, sin(TAU * i / 32.0) * 0.14, z))
		round_.tube(hoop, 0.0025, TEAL, 5)
		for i: int in 6:
			round_.box(Vector3(0.28, 0.002, 0.002), Vector3(0, 0, z), CREAM, Vector3(0, 0, i * 30))
	for i: int in 12:
		round_.ball(Vector3(0.024, 0.024, 0.022), Vector3(cos(TAU * i / 12.0), sin(TAU * i / 12.0), 0) * 0.14, CORAL if i % 2 == 0 else CREAM, Vector3.ZERO, 8)
	round_.cylinder(0.008, 0.09, Vector3.ZERO, "#a8874a r0.4 m0.8", Vector3(90, 0, 0), 10)
	part(round_.build(), Vector3.ZERO, _wheel)
	_carousel = pivot(Vector3(-0.08, DECK + 0.01, 0.045))
	var horses := BowlingAssembly.new()
	horses.cylinder(0.07, 0.005, Vector3(0, 0.0025, 0), WOOD)
	horses.cylinder(0.014, 0.07, Vector3(0, 0.035, 0), CREAM)
	for i: int in 12: # A canopy in stripes
		horses.prism(PackedVector2Array([Vector2(-0.0205, 0), Vector2(0.0205, 0), Vector2(0, 0.082)]), 0.002, Basis(Vector3.UP, TAU * i / 12.0) * Vector3(0, 0.068, 0.076), CORAL if i % 2 == 0 else CREAM, Vector3(-66, i * 30, 0))
	for i: int in 9:
		var way := Vector3(sin(TAU * i / 9.0), 0, cos(TAU * i / 9.0)) * 0.054
		horses.cylinder(0.001, 0.066, way + Vector3(0, 0.035, 0), "#a8874a r0.4 m0.8", Vector3.ZERO, 5)
		horses.ball(Vector3(0.022, 0.011, 0.007), way + Vector3(0, 0.024 + (i % 3) * 0.006, 0), [CREAM, "#3b2a1c r0.7", TEAL][i % 3], Vector3(0, rad_to_deg(TAU * i / 9.0), 0), 8)
	part(horses.build(), Vector3.ZERO, _carousel)
	_train = pivot(Vector3.ZERO)
	for i: int in 3:
		var car := rounded(Vector3(0.022, 0.012, 0.012), 0.004, Vector3.ZERO, "#2a3752 r0.4", _train)
		car.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var places := PackedVector3Array()
	for i: int in 31:
		for side: float in [-1.0, 1.0]:
			places.append(Vector3(-0.5 + i * 0.039, DECK + 0.03, side * 0.146))
	for i: int in 24:
		places.append(_track.sample_baked(long * i / 24.0) + Vector3(0, 0.01, 0))
	places.append(Vector3(0.62, DECK + 0.185, 0.03))
	_bulbs = PierBulbs.at(self, places, Color("ffcf86"), 3.0, 0.004)
	_light = lamp(Vector3(0.05, DECK + 0.32, 0.12), Color("ffc981"), 0.0, 1.3)
	_knob = pivot(Vector3(0.6, 0.79, 0.385))
	cylinder(0.03, 0.01, Vector3.ZERO, "#17130f r0.4", _knob).rotation.x = PI / 2.0
	box(Vector3(0.01, 0.035, 0.014), Vector3(0, 0, 0.01), "#a8874a r0.35 m0.85", _knob)
	handle("Switch the model on", Vector3(1.6, 0.42, 0.7), Vector3(0, 0.98, 0.03), func(_player: Player) -> void:
		is_on = not is_on
		sound("pier_story_switch", _knob.position, -8.0, 1.3)
		if is_on:
			sound("pier_story_far_1", Vector3(0, 1.0, 0), -20.0, 1.9)
		_set_on()).name = "Switch"
	_place(0.0)
	_set_on()
	set_process(false)
	PierStoryModels.fade(self, 14.0)


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	is_on = bool(state)
	_set_on()


func _set_on() -> void:
	(get_node("Switch") as Interactable).prompt = "Switch the model off" if is_on else "Switch the model on"
	_knob.rotation.z = -0.8 if is_on else 0.0
	_bulbs.dim(1.0 if is_on else 0.0)
	_light.visible = is_on
	_light.light_energy = 0.5 if is_on else 0.0
	set_process(true)


func _process(delta: float) -> void:
	if is_on and Engine.get_process_frames() % 30 == 0 and not PierStoryModels.is_near(self, 14.0):
		return
	_speed = move_toward(_speed, 1.0 if is_on else 0.0, delta * 0.6)
	_ran += delta * _speed
	_wheel.rotation.z = -_ran * 0.35
	_carousel.rotation.y = _ran * 0.9
	_place(_ran * 0.28)
	if not is_on and _speed <= 0.0:
		set_process(false)


func _place(along: float) -> void:
	var long := _track.get_baked_length()
	for i: int in _train.get_child_count():
		var at := fposmod(along - i * 0.026, long)
		var here := _track.sample_baked(at) + Vector3(0, 0.009, 0)
		var next := _track.sample_baked(fposmod(at + 0.01, long)) + Vector3(0, 0.009, 0)
		var car := _train.get_child(i) as Node3D
		car.position = here
		var way := (next - here).normalized()
		car.basis = Basis(way, Vector3.UP, way.cross(Vector3.UP)).orthonormalized()
