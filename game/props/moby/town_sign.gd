class_name MobyTownSign
extends Prop
## Something that hangs and swings: the inn's sign, the Try Pots' two black pots, their red lamp.
## The wind moves it a little, and a snowball a good deal.

## "spouter", "pots" or "lamp".
@export var what := "spouter"

const IRON := "#26282a r0.6 m0.6"

var _hung: Array[Node3D] = []
var _angles := PackedFloat32Array()
var _speeds := PackedFloat32Array()
var _drop := 0.6
var _clock := 0.0
var _creak := 0.0


func _ready() -> void:
	match what:
		"spouter":
			_spouter()
		"pots":
			_pots()
		"lamp":
			_lamp()
	for i: int in _hung.size():
		_angles.append(0.0)
		_speeds.append(0.0)
	_clock = position.x * 3.0
	Blocks.light_from_probes(self)
	PierFood.only_near(self, 18.0)


## A snowball hit it, moving this way.
func struck(at: Vector3, speed: Vector3) -> void:
	var nearest := 0
	for i: int in _hung.size():
		if _hung[i].global_position.distance_to(at) < _hung[nearest].global_position.distance_to(at):
			nearest = i
	var push := (global_basis.inverse() * speed).x
	_speeds[nearest] += signf(push if absf(push) > 0.5 else 1.0) * 2.2
	sound({"spouter": "moby_town_board", "pots": "moby_town_pot", "lamp": "moby_town_rattle"}[what] as String, to_local(at), -2.0, randf_range(0.94, 1.06))
	set_process(true)


func swing() -> float:
	var most := 0.0
	for speed: float in _speeds:
		most = maxf(most, absf(speed))
	return most


func _process(delta: float) -> void:
	_clock += delta
	_creak -= delta
	for i: int in _hung.size():
		var wind := sin(_clock * 0.9 + i * 1.7) * 0.22 + sin(_clock * 0.37 + i) * 0.3
		_speeds[i] += (-9.8 / _drop * sin(_angles[i]) + wind) * delta
		_speeds[i] *= exp(-0.42 * delta)
		var before := _angles[i]
		_angles[i] = clampf(_angles[i] + _speeds[i] * delta, -1.1, 1.1)
		if before < 0.0 and _angles[i] >= 0.0 and _speeds[i] > 0.12 and _creak <= 0.0:
			_creak = randf_range(2.5, 6.0) if _speeds[i] < 0.8 else 0.6
			sound("moby_town_sign_%d" % (randi() % 2), Vector3.ZERO, -17.0 + 8.0 * minf(_speeds[i], 1.0), randf_range(0.9, 1.1))
		_hung[i].rotation.z = _angles[i]


## A board with a white painting on it, hung out over the door from an iron arm. The wall is at -Z.
func _spouter() -> void:
	const WIDE := 0.66
	var tall := WIDE * MobyTownPrint.shape("spouter")
	var arm := BowlingAssembly.new()
	arm.tube([Vector3(0, 0, -0.02), Vector3(0, 0, 0.98)], 0.014, IRON)
	arm.tube([Vector3(0, -0.42, 0.0), Vector3(0, -0.36, 0.2), Vector3(0, -0.12, 0.34), Vector3(0, -0.02, 0.62)], 0.011, IRON)
	arm.tube([Vector3(0, 0.02, 0.98), Vector3(0, 0.08, 1.02), Vector3(0, 0.1, 0.97), Vector3(0, 0.06, 0.94)], 0.009, IRON)
	arm.rounded(Vector3(0.07, 0.62, 0.02), 0.008, Vector3(0, -0.2, -0.01), IRON)
	part(arm.build(), Vector3.ZERO)
	var hung := pivot(Vector3(0, 0, 0.55))
	var board := BowlingAssembly.new()
	board.box(Vector3(0.028, tall, WIDE), Vector3(0, -0.1 - tall / 2.0, 0), "#1a1512 r0.8")
	board.box(Vector3(0.05, 0.035, WIDE + 0.06), Vector3(0, -0.085, 0), "#26201a r0.8")
	board.box(Vector3(0.05, 0.035, WIDE + 0.06), Vector3(0, -0.115 - tall, 0), "#26201a r0.8")
	board.rounded(Vector3(0.06, 0.035, WIDE * 0.9), 0.016, Vector3(0, -0.055, 0), "moby_snow_loose")
	for side: float in [-1.0, 1.0]:
		board.tube([Vector3(0, 0.012, side * 0.24), Vector3(0, -0.075, side * 0.24)], 0.006, IRON)
	part(board.build(), Vector3.ZERO, hung)
	for side: float in [-1.0, 1.0]:
		part(MobyTownPrint.sheet("spouter", WIDE), Vector3(side * 0.0155, -0.1 - tall / 2.0, 0), hung).rotation.y = side * PI / 2.0
	_drop = 0.75
	_hung.append(hung)
	Blocks.add_shape(self, "Hit", Vector3(0.06, tall, WIDE), Vector3(0, -0.1 - tall / 2.0, 0.55))


func _pots() -> void:
	for side: float in [-1.0, 1.0]:
		var hung := pivot(Vector3(0, 0, side * 0.42))
		var pot := BowlingAssembly.new()
		pot.tube([Vector3(0, 0.12, 0), Vector3(0, -0.12, 0)], 0.011, "#8f7a55 r0.95")
		pot.tube([Vector3(0, -0.1, 0), Vector3(0, -0.24, 0.17), Vector3(0, -0.4, 0.3)], 0.009, "#8f7a55 r0.95")
		pot.tube([Vector3(0, -0.1, 0), Vector3(0, -0.24, -0.17), Vector3(0, -0.4, -0.3)], 0.009, "#8f7a55 r0.95")
		pot.lathe([Vector2(0, -0.86), Vector2(0.17, -0.84), Vector2(0.28, -0.72), Vector2(0.315, -0.56), Vector2(0.295, -0.42), Vector2(0.27, -0.37), Vector2(0.305, -0.34), Vector2(0.31, -0.31), Vector2(0.27, -0.31), Vector2(0.25, -0.38), Vector2(0, -0.4)], Vector3.ZERO, "#100f0e r0.42", Vector3.ZERO, 22)
		for ear: float in [-1.0, 1.0]: # The asses' ears.
			pot.ball(Vector3(0.05, 0.2, 0.09), Vector3(0, -0.38, ear * 0.315), "#100f0e r0.42", Vector3(-ear * 18.0, 0, 0))
		for leg: int in 3:
			pot.cylinder(0.022, 0.09, Vector3(sin(leg * TAU / 3.0) * 0.17, -0.87, cos(leg * TAU / 3.0) * 0.17), "#100f0e r0.42")
		pot.lathe([Vector2(0.24, -0.4), Vector2(0.2, -0.33), Vector2(0.08, -0.29), Vector2(0, -0.28)], Vector3.ZERO, "moby_snow_loose", Vector3.ZERO, 16)
		part(pot.build(), Vector3.ZERO, hung)
		_hung.append(hung)
		Blocks.add_shape(self, "Hit%d" % int(side), Vector3(0.6, 0.6, 0.6), Vector3(0, -0.6, side * 0.42))
	_drop = 0.65


## "A dull red lamp swinging there, that looked much like an injured eye."
func _lamp() -> void:
	var hung := pivot(Vector3.ZERO)
	var lantern := BowlingAssembly.new()
	lantern.tube([Vector3.ZERO, Vector3(0, -0.12, 0)], 0.005, IRON)
	lantern.lathe([Vector2(0.09, -0.2), Vector2(0.095, -0.19), Vector2(0.035, -0.13), Vector2(0, -0.12)], Vector3.ZERO, IRON, Vector3.ZERO, 12)
	lantern.lathe([Vector2(0, -0.42), Vector2(0.095, -0.41), Vector2(0.095, -0.38), Vector2(0, -0.38)], Vector3.ZERO, IRON, Vector3.ZERO, 12)
	lantern.lathe([Vector2(0.06, -0.38), Vector2(0.088, -0.32), Vector2(0.088, -0.26), Vector2(0.06, -0.2)], Vector3.ZERO, "#c23a26 g1.3", Vector3.ZERO, 16)
	lantern.ball(Vector3(0.04, 0.06, 0.04), Vector3(0, -0.29, 0), "#ffb45e g3")
	for i: int in 4:
		lantern.cylinder(0.005, 0.2, Vector3(sin(i * TAU / 4.0) * 0.092, -0.29, cos(i * TAU / 4.0) * 0.092), IRON)
	part(lantern.build(), Vector3.ZERO, hung)
	_hung.append(hung)
	_drop = 0.3
	Blocks.add_shape(self, "Hit", Vector3(0.2, 0.3, 0.2), Vector3(0, -0.28, 0))
