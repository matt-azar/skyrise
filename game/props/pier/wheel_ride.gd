class_name PierWheelRide
extends Prop
## The Skyline Wheel. The towers and machinery are its boxes, and everything that moves
## is made here. Its cars hang freely, so they swing whenever the wheel changes speed.
##
## With the lever at stop it still goes round by itself now and then, and always rests
## with car 9 at the gate. That car's bar is down before anybody sits in it.

enum Stage { FREE, COMING, SITTING, RIDING, HOLDING }

const CARS := PierWheelBuild.CARS
const AXLE := Vector3(0, 7.9, 0)
const STEP := TAU / CARS
const SPEEDS: Array[float] = [0.0, 0.16, 0.3] # Radians a second, for each notch of the lever.
const RIDE_SPEED := 0.2
const WANDER_SPEED := 0.1
const GRIP := 0.055 # How fast it gains and loses speed.
const SWING := 1.15 # Metres from a car's rod down to its weight.
const EYE := Vector3(0, PierWheelBuild.SEAT + 0.7, -0.22)
const ODD := 8 # Car 9.
const MENDED := 3 # Car 4.
const PAINT: Array[String] = ["4f8580", "a65a48", "c0a066", "", "7d8f6a", "4a5a74", "b38a78", "86a39c", "8d4a42", "b9ad8c", "5f7f8c", "a98242"]

var stage := Stage.FREE
## How far the wheel has gone round, and how fast it goes.
var turned := 0.0
var speed := 0.0
## Which notch the lever is in.
var lever := 0
var lit := true
## The car the player is in or waiting for, or -1.
var riding := -1
## Each car's swing from hanging straight.
var sway := PackedFloat32Array()
var seat: PierSeat

var _stop_at := NAN
var _wanders := false
var _cord := false # The rider has asked to stop here.
var _legs: Array[Vector2] = [] # Where to stop, and for how long.
var _clock := 0.0
var _aboard := 0.0
var _punched := false
var _scolded := false
var _empty := -1 # A car whose rider got off high up.
var _swinging := PackedFloat32Array()
var _bars := PackedFloat32Array() # 0 is down and 1 is up.
var _creaked := 0.0

var _wheel: Node3D
var _cars: Array[Node3D] = []
var _bar_nodes: Array[Node3D] = []
var _tires: Array[Node3D] = []
var _gate: Node3D
var _rider: Node3D
var _lever: Node3D
var _knife: Node3D
var _lever_handle: Interactable
var _light_handle: Interactable
var _bulbs: Array[PierBulbs] = []
var _lamps: Array[OmniLight3D] = []
var _motor: AudioStreamPlayer3D
var _groan: AudioStreamPlayer3D
var _wind: AudioStreamPlayer3D
var _voice: Voice
var _rest := Timer.new()


func _ready() -> void:
	process_priority = -2
	_build()
	remember()
	_rest.one_shot = true
	_rest.timeout.connect(_wander)
	add_child(_rest)
	for i: int in CARS:
		_bars[i] = _bar_goal(i)
	turned = -ODD * STEP
	_wander()
	_place()


func capture() -> Variant:
	return {"turned": fposmod(turned, TAU), "lever": lever, "lit": lit}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	turned = snappedf(float(saved.get("turned", turned)), STEP)
	_stop_at = NAN
	speed = 0.0
	_wanders = false
	_set_lever(int(saved.get("lever", 0)))
	_set_lit(bool(saved.get("lit", true)))
	if lever == 0:
		_wander()
	_place()


## The car at the bottom, if the wheel stands still with one there. Otherwise -1.
func car_at_gate() -> int:
	if absf(speed) > 0.001 or absf(turned / STEP - roundf(turned / STEP)) > 0.01:
		return -1
	return posmod(-roundi(turned / STEP), CARS)


## How far round from the bottom a car is.
func angle_of(car: int) -> float:
	return fposmod(turned + car * STEP, TAU)


# --- What the player does


func _board(_by: Player = null) -> void:
	_rest.stop()
	_wanders = false
	_cord = false
	_punched = false
	_scolded = false
	_aboard = 0.0
	_clock = 0.0
	stage = Stage.COMING
	riding = car_at_gate()
	if riding < 0:
		if is_nan(_stop_at) or _stop_at - turned > STEP * 1.6:
			_stop_at = _next_stop()
		riding = posmod(-roundi(_stop_at / STEP), CARS)
	set_process(true)
	_ride_along(0.0)


func _get_off() -> void:
	if riding >= 0 and _punched:
		Pier.punch(self, "wheel")
	if car_at_gate() != riding:
		_empty = riding
	riding = -1
	stage = Stage.FREE
	_legs.clear()
	_cord = false
	_wind.stop()
	if lever == 0:
		# Bring the empty car down again.
		_stop_at = _bottom_for(_empty, 0.3) if _empty >= 0 else turned
	else:
		_stop_at = NAN
	set_process(true)


func _keys(event: InputEvent) -> void:
	if not event.is_action_pressed(&"fire") or stage < Stage.RIDING:
		return
	sound("pier_bell", _rider.position, -12.0, 1.3)
	if stage == Stage.HOLDING:
		_clock = 0.0
	else:
		_cord = not _cord


func _pull_lever(_by: Player = null) -> void:
	_set_lever((lever + 1) % SPEEDS.size())
	sound("pier_wheel_lever", _lever.position, -4.0)
	if lever == 1:
		sound("pier_rusty_start", _motor.position, -2.0)
	elif lever == 0:
		sound("pier_wheel_brake", _motor.position, -5.0)


func _set_lever(notch: int) -> void:
	lever = clampi(notch, 0, SPEEDS.size() - 1)
	_wanders = false
	_rest.stop()
	_lever_handle.prompt = ["Start the wheel", "Make it go faster", "Stop the wheel"][lever]
	var goal := deg_to_rad([48.0, 0.0, -48.0][lever])
	if is_inside_tree():
		create_tween().tween_property(_lever, "rotation:x", goal, 0.25).set_trans(Tween.TRANS_BACK)
	else:
		_lever.rotation.x = goal
	_stop_at = _next_stop() if lever == 0 and absf(speed) > 0.001 else NAN
	set_process(true)


func _set_lit(now: bool) -> void:
	lit = now
	_light_handle.prompt = "Turn the lights off" if lit else "Turn the lights on"
	_knife.rotation.z = 0.0 if lit else deg_to_rad(65)
	for row: PierBulbs in _bulbs:
		row.dim(1.0 if lit else 0.0)
	for light: OmniLight3D in _lamps:
		light.visible = lit


# --- Turning


func _wander() -> void:
	if stage != Stage.FREE or lever != 0:
		return
	_wanders = true
	_stop_at = _bottom_for(ODD, TAU * 0.7)
	set_process(true)


## The first place ahead with a car at the gate that it can still stop at.
func _next_stop() -> float:
	return ceilf((turned + speed * speed / (2.0 * GRIP) + 0.01) / STEP) * STEP


## The next time a car is at the bottom, at least `ahead` from now.
func _bottom_for(car: int, ahead: float) -> float:
	var from := turned + maxf(ahead, speed * speed / (2.0 * GRIP) + 0.01)
	return from + fposmod(-car * STEP - from, TAU)


func _wanted_speed() -> float:
	match stage:
		Stage.COMING:
			return RIDE_SPEED if not is_nan(_stop_at) else 0.0
		Stage.RIDING:
			return 0.0 if _cord else RIDE_SPEED
		Stage.FREE:
			if lever > 0:
				return SPEEDS[lever]
			return 0.0 if is_nan(_stop_at) else WANDER_SPEED if _wanders else maxf(RIDE_SPEED, speed)
	return 0.0


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	var steps := ceili(delta * 60.0)
	for i: int in steps:
		_step(delta / steps)
	_run_ride(delta)
	_place()
	_ride_along(delta)
	_hear()
	if stage == Stage.FREE and speed == 0.0 and is_nan(_stop_at) and _is_calm():
		set_process(false)
		if lever == 0 and _rest.is_stopped():
			_rest.start(randf_range(30.0, 70.0))


func _step(delta: float) -> void:
	var before := speed
	var goal := _wanted_speed()
	if not is_nan(_stop_at):
		goal = minf(goal, maxf(sqrt(2.0 * GRIP * maxf(_stop_at - turned, 0.0)), 0.004))
	speed = move_toward(speed, goal, GRIP * delta * (1.0 if goal > speed else 3.0))
	turned += speed * delta
	if not is_nan(_stop_at) and turned >= _stop_at - 0.0004:
		turned = _stop_at
		speed = 0.0
		_stop_at = NAN
		_arrived()
	var push := (speed - before) / delta
	for car: int in CARS:
		_swing(car, push, delta)


## A car is a pendulum whose rod is carried round. Its pin drags it along a little.
func _swing(car: int, push: float, delta: float) -> void:
	var turn := turned + car * STEP
	var pull_z := PierWheelBuild.RADIUS * (-cos(turn) * push + sin(turn) * speed * speed)
	var pull_y := PierWheelBuild.RADIUS * (sin(turn) * push + cos(turn) * speed * speed)
	var at := sway[car]
	var rate := _swinging[car]
	var gain := (-(9.8 + pull_y) * sin(at) + pull_z * cos(at)) / SWING
	gain -= rate * (0.16 + (3.0 if absf(at) > 0.5 and at * rate > 0.0 else 0.0)) + (rate - speed) * 0.09
	if car == riding and stage >= Stage.RIDING:
		gain += seat.stick().y * 1.3 # The rider throws their weight.
	rate += gain * delta
	sway[car] = at + rate * delta
	_swinging[car] = rate
	if signf(rate) != signf(rate - gain * delta) and absf(at) > 0.05 and car == riding and _creaked <= 0.0:
		_creaked = 0.55
		sound("pier_creak_%d" % (randi() % 3) if randf() < 0.6 else "pier_wheel_squeak", _cars[car].position, lerpf(-22.0, -6.0, minf(absf(at) * 2.5, 1.0)), randf_range(0.85, 1.15))


func _is_calm() -> bool:
	for car: int in CARS:
		if absf(sway[car]) + absf(_swinging[car]) > 0.006 or _bars[car] != _bar_goal(car):
			return false
	return true


## The wheel has stopped where it was meant to.
func _arrived() -> void:
	if stage == Stage.RIDING:
		var leg := _legs.pop_front() as Vector2
		if _legs.is_empty():
			_voice.speak("pier_wheel/done")
			seat.leave()
			return
		stage = Stage.HOLDING
		_clock = leg.y
		sound("pier_wheel_brake", _motor.position, -8.0)
		_voice.speak("pier_wheel/top_again" if _punched else "pier_wheel/top")
		_punched = true
	elif stage == Stage.FREE:
		_empty = -1
		_wanders = false


func _run_ride(delta: float) -> void:
	_creaked -= delta
	for car: int in CARS:
		var goal := _bar_goal(car)
		if _bars[car] != goal:
			_bars[car] = move_toward(_bars[car], goal, delta * 1.3)
			if _bars[car] == goal and goal == 0.0:
				sound("pier_wheel_bar", _cars[car].position, -3.0)
	match stage:
		Stage.COMING:
			if car_at_gate() == riding:
				stage = Stage.SITTING
				_clock = 3.1
				_voice.speak("pier_wheel/warm" if riding == ODD else "pier_wheel/board")
		Stage.SITTING:
			_clock -= delta
			_aboard = clampf((3.1 - _clock - 0.5) / 1.4, 0.0, 1.0)
			if _clock <= 0.0:
				_depart()
		Stage.HOLDING:
			_clock -= delta
			if _clock <= 0.0:
				stage = Stage.RIDING
				_stop_at = _legs[0].x
				sound("pier_rusty_start", _motor.position, -8.0)
		Stage.RIDING:
			if absf(sway[riding]) > 0.3 and not _scolded:
				_scolded = true
				_voice.speak("pier_wheel/rocking")


func _depart() -> void:
	stage = Stage.RIDING
	_legs = [Vector2(turned + PI, 13.0), Vector2(turned + TAU * 1.5, 11.0), Vector2(turned + TAU * 3.0, 0.0)]
	_stop_at = _legs[0].x
	sound("pier_bell", Vector3(-2.4, 2.2, 1.2), -4.0)
	sound("pier_rusty_start", _motor.position, -2.0)
	_wind.play()


## Bars hang open while cars are empty, except on car 9.
func _bar_goal(car: int) -> float:
	if car == riding and stage == Stage.SITTING:
		return 1.0 if _clock > 1.3 else 0.0
	if car == riding and stage == Stage.COMING:
		return 0.0 if car == ODD else 1.0
	return 0.0 if car == riding or car == ODD or car == _empty else 1.0


# --- Putting things in place


func _place() -> void:
	_wheel.rotation.x = turned
	for car: int in CARS:
		_cars[car].transform = Transform3D(Basis(Vector3.RIGHT, sway[car]), AXLE + PierWheelBuild.at(0, PierWheelBuild.RADIUS, turned + car * STEP))
		_bar_nodes[car].rotation.x = deg_to_rad(-104.0) * smoothstep(0.0, 1.0, _bars[car])
	for tire: Node3D in _tires:
		tire.rotation.x = -turned * PierWheelBuild.RADIUS / 0.34


## The rider's head: first on the platform watching their car come, then in it.
func _ride_along(delta: float) -> void:
	var open := 1.0 if stage == Stage.SITTING and _aboard < 0.8 else 0.0
	_gate.rotation.y = lerp_angle(_gate.rotation.y, deg_to_rad(82.0) * open, 1.0 - exp(-5.0 * delta))
	if riding < 0:
		return
	var car := _cars[riding].transform
	var waiting := Vector3(-1.75, 1.75, 0.25)
	var look := (car * Vector3(0, -0.9, 0) - waiting).normalized()
	var stand := Transform3D(Basis.looking_at(look), waiting)
	# Riders face south, turned a little to the window.
	var sit := car * Transform3D(Basis(Vector3.UP, deg_to_rad(218.0)), EYE)
	var goal := stand.interpolate_with(sit, smoothstep(0.0, 1.0, _aboard))
	goal.origin.y -= sin(_aboard * PI) * 0.18 # Ducking under the rim.
	if stage == Stage.COMING and delta > 0.0:
		goal = _rider.transform.interpolate_with(goal, 1.0 - exp(-4.0 * delta))
	_rider.transform = goal


func _hear() -> void:
	var share := clampf(speed / SPEEDS[2], 0.0, 1.0)
	for player: AudioStreamPlayer3D in [_motor, _groan]:
		if share > 0.02 and not player.playing:
			player.play()
		elif share <= 0.02 and player.playing:
			player.stop()
	_motor.volume_db = linear_to_db(maxf(share, 0.001)) - 9.0
	_motor.pitch_scale = 0.75 + share * 0.4
	_groan.volume_db = linear_to_db(maxf(share, 0.001)) - 4.0
	_groan.pitch_scale = 0.7 + share * 0.5
	if _wind.playing:
		_wind.volume_db = lerpf(-40.0, -14.0, clampf((_rider.position.y - 1.0) / 10.0, 0.0, 1.0))


# --- Making it


func _build() -> void:
	sway.resize(CARS)
	_swinging.resize(CARS)
	_bars.resize(CARS)
	_wheel = part(PierWheelBuild.wheel(), AXLE)
	var car_mold := PierWheelBuild.car()
	var car_mesh := car_mold.made()
	var bar_mesh := PierWheelBuild.lap_bar()
	for i: int in CARS:
		var car := pivot(Vector3.ZERO)
		car.name = "Car%d" % (i + 1)
		var body := part(car_mesh if i != MENDED else PierWheelBuild.homemade().made(), Vector3.ZERO, car)
		if i != MENDED:
			for skin: Array in [[PierWheelBuild.TINT, "pier_wall_cream"], [PierWheelBuild.CLOTH, "pier_car_cream"]]:
				var paint := (Blocks.material(skin[1]) as StandardMaterial3D).duplicate() as StandardMaterial3D
				paint.albedo_color = Color(PAINT[i])
				paint.uv1_world_triplanar = false # Or the paint would slide over the car as it moves.
				body.set_surface_override_material(car_mold.materials.find(String(skin[0])), paint)
		_cars.append(car)
		_bar_nodes.append(part(bar_mesh, Vector3(0, PierWheelBuild.BAR.y, PierWheelBuild.BAR.z), car))
		var number := words(str(i + 1), 0.17, Vector3(-0.724, PierWheelBuild.FLOOR + 0.4, -0.38), Color("4a2f26"), "sign", car)
		number.rotation.y = -PI / 2.0
		number.visibility_range_end = SMALL_REACH
	for way: float in [-1.0, 1.0]:
		var turn := deg_to_rad(38.0) * way
		_tires.append(part(PierWheelBuild.tire(), AXLE + PierWheelBuild.at(PierWheelBuild.RIM, 6.42, turn)))
	_gate = part(PierWheelBuild.gate(), Vector3(-2.4, 0, -0.6))
	Blocks.add_shape(self, "GateShape", Vector3(0.08, 1.1, 1.3), Vector3(-2.4, 0.55, 0))
	_build_lights()
	_build_post()
	var drive := AXLE + PierWheelBuild.at(1.9, 6.42, deg_to_rad(38.0))
	_motor = loop("loop_pier_motor", drive, -40.0, 24.0)
	_groan = loop("loop_pier_wheel_turn", AXLE, -40.0, 30.0)
	_rider = pivot(Vector3(-1.75, 1.75, 0.25))
	_wind = loop("loop_pier_wheel_wind", Vector3.ZERO, -40.0, 20.0, _rider)
	_voice = Voice.add_to(self, Vector3(-2.3, 3.0, 1.2), 2.0)
	_voice.max_distance = 60.0
	_voice.unit_size = 9.0
	seat = PierSeat.add(self, "Ride the wheel", "W S  Rock the car     Space  Pull the cord to stop or go on     Esc  Get off", Vector3(0.3, 1.1, 1.16), Vector3(-2.52, 0.75, 0), _rider, Vector3.ZERO, -90.0)
	seat.turn_limit = Vector2(170, 75)
	seat.began.connect(_board)
	seat.finished.connect(_get_off)
	seat.pressed.connect(_keys)


func _build_lights() -> void:
	for side: float in [-1.0, 1.0]:
		var ring := PackedVector3Array()
		for i: int in 120:
			ring.append(PierWheelBuild.at(side * 1.1, 6.0, TAU * i / 120.0))
		_bulbs.append(PierBulbs.at(_wheel, ring, Color("ffb860"), 1.0, 0.03))
	var spokes := PackedVector3Array()
	for i: int in CARS:
		for j: int in 12:
			spokes.append(PierWheelBuild.at(-1.05, 1.5 + j * 0.36, TAU * i / CARS))
	_bulbs.append(PierBulbs.at(_wheel, spokes, Color("ff9a5c"), 1.5, 0.026))
	_lamps = [lamp(AXLE + Vector3(-2.2, 0, 0), Color("ffb070"), 1.1, 8.0), lamp(Vector3(-1.9, 2.9, 0), Color("ffc58a"), 0.8, 5.0)]


func _build_post() -> void:
	_lever = pivot(Vector3(-2.64, 0.94, 1.04))
	tube([Vector3.ZERO, Vector3(0, 0.36, 0)], 0.014, "#5b5752 r0.45 m0.7", _lever)
	ball(0.034, Vector3(0, 0.38, 0), "#6d2a22 r0.45", _lever)
	_lever_handle = handle("", Vector3(0.26, 0.5, 0.5), Vector3(-2.66, 1.2, 1.04), _pull_lever)
	for i: int in 3:
		var label := words(["STOP", "SLOW", "FAST"][i], 0.035, Vector3(-2.655, 0.98 + 0.29 * sin(deg_to_rad(42.0 + 48.0 * i)), 1.04 + 0.29 * cos(deg_to_rad(42.0 + 48.0 * i))), Color("d8c79c"), "sign")
		label.rotation.y = -PI / 2.0
	_knife = pivot(Vector3(-2.64, 1.4, 1.29))
	box(Vector3(0.012, 0.13, 0.015), Vector3(-0.012, 0.065, -0.04), "#a86a3c r0.4 m0.8", _knife)
	box(Vector3(0.012, 0.13, 0.015), Vector3(-0.012, 0.065, 0.04), "#a86a3c r0.4 m0.8", _knife)
	rounded(Vector3(0.03, 0.03, 0.13), 0.01, Vector3(-0.015, 0.14, 0), "#171615 r0.4", _knife)
	_light_handle = handle("", Vector3(0.18, 0.38, 0.24), Vector3(-2.62, 1.49, 1.4), func(_by: Player) -> void:
		_set_lit(not lit)
		sound("pier_wheel_lever", _knife.position, -10.0, 1.7))
	var plate := words("LIGHTS", 0.03, Vector3(-2.632, 1.6, 1.29), Color("d8c79c"), "sign")
	plate.rotation.y = -PI / 2.0
	_set_lever(0)
	_set_lit(true)
