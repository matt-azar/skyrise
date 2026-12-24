class_name GymBike
extends Prop
## An exercise bicycle whose front wheel is a fan: the harder it is pedaled, the
## harder the wind. The lamp on the bars runs off the wheel.

const HUB := Vector3(0, 0.46, -0.52)
const CRANK := Vector3(0, 0.4, 0.02)
const EYE := Vector3(0, 1.62, 0.12)
const TOP := 27.0

var speed := 0.0 # Miles an hour.
var miles := 0.0
var tension := 2

var _station: PropStation
var _board: GymBulbs
var _wheel: Node3D
var _cranks: Node3D
var _pedals: Array[Node3D] = []
var _wind: AudioStreamPlayer3D
var _light: OmniLight3D
var _bulb: MeshInstance3D
var _turn := 0.0
var _tick := 0.0
var _said := false


func _ready() -> void:
	_wheel = pivot(HUB)
	var fan := BowlingAssembly.new()
	fan.cylinder(0.05, 0.07, Vector3.ZERO, "#e4572e r0.5", Vector3(0, 0, 90))
	for i: int in 10:
		var turn := TAU * i / 10.0
		fan.box(Vector3(0.085, 0.155, 0.004), Vector3(0, cos(turn), sin(turn)) * 0.13, "#f2b632 r0.5" if i % 2 == 0 else "#f1ece0 r0.5", Vector3(rad_to_deg(turn) , 0, 0))
	fan.lathe([Vector2(0.21, -0.006), Vector2(0.222, -0.006), Vector2(0.222, 0.006), Vector2(0.21, 0.006)] as Array[Vector2], Vector3.ZERO, "#cfd2d6 r0.26 m0.5", Vector3(0, 0, 90), 32)
	part(fan.build(), Vector3.ZERO, _wheel)
	_cranks = pivot(CRANK)
	var arms := BowlingAssembly.new()
	arms.cylinder(0.085, 0.006, Vector3(0.05, 0, 0), "#cfd2d6 r0.26 m0.5", Vector3(0, 0, 90), 28)
	arms.cylinder(0.06, 0.007, Vector3(0.05, 0, 0), "#1c2b4a r0.5", Vector3(0, 0, 90), 24)
	arms.cylinder(0.014, 0.2, Vector3.ZERO, "#cfd2d6 r0.26 m0.5", Vector3(0, 0, 90))
	for side: float in [-1.0, 1.0]:
		arms.rounded(Vector3(0.014, 0.18, 0.026), 0.006, Vector3(side * 0.1, side * 0.08, 0), "#cfd2d6 r0.26 m0.5")
	part(arms.build(), Vector3.ZERO, _cranks)
	for side: float in [-1.0, 1.0]:
		var pedal := pivot(Vector3.ZERO)
		var tread := BowlingAssembly.new()
		tread.rounded(Vector3(0.09, 0.022, 0.08), 0.008, Vector3(side * 0.055, 0, 0), "#1d1f24 r0.8")
		tread.box(Vector3(0.014, 0.05, 0.1), Vector3(side * 0.06, 0.03, -0.01), "#f1ece0 r0.7")
		part(tread.build(), Vector3.ZERO, pedal)
		_pedals.append(pedal)
	_board = GymBulbs.new(Vector2i(34, 17), 0.24)
	_board.position = Vector3(0, 1.235, -0.301)
	_board.rotation.x = -0.6
	add_child(_board)
	_bulb = ball(0.034, Vector3(0, 1.06, -0.455), "#fff3d0 r0.3 g0.0")
	var glass := Blocks.paint("#fff3d0 r0.3 g1").duplicate() as StandardMaterial3D
	_bulb.material_override = glass
	_light = lamp(Vector3(0, 1.06, -0.6), Color("ffe6b0"), 0.0, 3.0)
	_wind = loop("loop_gym_training_fan", HUB, -6.0, 14.0)
	_station = station("Ride", "[W]  Pedal      [S]  Brake      [A] [D]  Tension      [Esc]  Get off",
			Vector3(0.5, 0.9, 0.7), Vector3(0, 0.95, 0.2), EYE, EYE + Vector3(0, -0.42, -1))
	_station.began.connect(func() -> void:
		miles = 0.0
		_said = false
		set_process(true)
		fact("gym_bike"))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
		if step != 0:
			tension = clampi(tension + step, 1, 5)
			sound("gym_training_lever", CRANK + Vector3(0, 0.4, 0), -12.0, 0.9 + tension * 0.1)
			_station.say_hint("Tension %d of 5" % tension))
	_place()
	_show()
	set_process(false)


func _process(delta: float) -> void:
	var push := maxf(-_station.stick().y, 0.0)
	var pull := maxf(_station.stick().y, 0.0)
	var top := TOP - tension * 2.4
	if push > 0.0:
		speed += (top - speed) * push * delta * (0.75 - tension * 0.08)
	speed = maxf(speed - (0.35 + speed * 0.09 * (0.6 if push > 0.0 else 1.0) + pull * 9.0) * delta * (1.0 if push == 0.0 else 0.3), 0.0)
	var meters := speed * 0.44704 * delta
	_wheel.rotation.x = fposmod(_wheel.rotation.x - meters / 0.12, TAU)
	if push > 0.0:
		_turn = fposmod(_turn + meters / (0.52 + tension * 0.1) * 1.4, TAU)
	_place()
	var share := speed / TOP
	_light.light_energy = share * 1.6
	(_bulb.material_override as StandardMaterial3D).emission_energy_multiplier = share * 5.0
	if speed > 0.5:
		if not _wind.playing:
			_wind.play()
		_wind.pitch_scale = 0.55 + share * 0.9
		_wind.volume_db = lerpf(-26.0, -1.0, sqrt(share))
	else:
		_wind.stop()
	if _station.in_use():
		miles += meters / GymTreadmill.MILE
		var rock := sin(_turn) * 0.012 * float(push > 0.0 and Settings.head_bob)
		_station.aim(global_transform * Transform3D(Basis.from_euler(Vector3(-0.4, 0, rock * 0.8)), EYE + Vector3(rock, absf(rock) * 0.4, -share * 0.06)))
		if speed > 19.0 and not _said:
			_said = true
			Captions.say(self, "That is a real wind. Hold on to your towel.")
	elif speed <= 0.0:
		_show()
		set_process(false)
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.12
		_show()


func _place() -> void:
	_cranks.rotation.x = -_turn
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		_pedals[i].position = CRANK + Vector3(side * 0.11, cos(_turn) * side * 0.16, -sin(_turn) * side * 0.16)


func _show() -> void:
	if speed <= 0.0 and miles <= 0.0:
		_board.say(["PEDAL", "AWAY"], GymBulbs.DIM)
	else:
		_board.say(["%.0f MPH" % speed, "%.2f" % miles])
