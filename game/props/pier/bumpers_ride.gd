class_name PierBumpersRide
extends Prop
## Little Lightning, the bumper cars: eight cars that drive themselves, and a gate to
## get into one. The still parts are pier_bumpers_rink in tools/floors/pier_bumpers.py.
## The origin is on the ground under the middle of the steel floor.

signal changed ## Hits, the best, the clock or the lights.

const GROUP := &"pier_bumpers"
const GROUND := 0.1 # The steel floor's height.
const NET := 3.0
const ROUND := 90.0
const FAIR_RIDE := 30.0 # Leaving after this long still gets the card punched.
const WARM_UP := 1.4
const HIT_REST := 0.35 # Seconds before another hit on the same car counts.
const LAST_CALL := 10 # Seconds left when the bell rings.
const SHY := 7 # Number 44.
const COLORS: Array[Array] = [
	["8f4a3c", "c4b694"], ["47746f", "c4b694"], ["b8954f", "a05244"], ["31435f", "b9ac8c"],
	["c2b592", "47746f"], ["7f8d86", "c4b694"], ["9c6a5c", "31435f"], ["b9c0ae", "8f4a3c"],
]
## Where the cars stand the first time: x, y and yaw in degrees.
const PARKED: Array[Vector3] = [
	Vector3(-0.6, 1.9, 82), Vector3(-3.3, 1.7, 65), Vector3(2.6, 1.6, 104), Vector3(-5.0, -1.1, 12),
	Vector3(-1.9, -0.8, 40), Vector3(1.6, -1.4, 150), Vector3(5.0, 1.0, 20), Vector3(4.6, -1.8, 215),
]

var rink := PierBumpersRink.new()
var cars: Array[PierBumpersCar] = []
var seat: PierSeat
var time_left := 0.0
var hits := 0
var best := 0
var is_lit := true
## The car the player sits in, or -1.
var mine := -1

var _drivers: Array[PierBumpersDriver] = []
var _warming := 0.0
var _ridden := 0.0
var _counted: Array[float] = []
var _steer := 0.0
var _power := 0.0
var _next_spark := 0.0
var _sparks: Array[GPUParticles3D] = []
var _flash: OmniLight3D
var _hum: AudioStreamPlayer3D
var _own: AudioStreamPlayer3D
var _dash: Label3D
var _bulbs: Array[PierBulbs] = []
var _quiet_until := 0


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	process_priority = -2
	for i: int in 8:
		var car := PierBumpersCar.new(Color(String(COLORS[i][0])), Color(String(COLORS[i][1])), i, NET - GROUND)
		car.name = "Car%d" % (i + 1)
		add_child(car)
		cars.append(car)
		rink.add(Vector2(PARKED[i].x, PARKED[i].y), deg_to_rad(PARKED[i].z))
		_drivers.append(PierBumpersDriver.new([0.8, 0.35, 0.6, 0.15, 0.5, 0.25, 0.7, 0.0][i], i == SHY))
		_counted.append(0.0)
		car.follow(rink.cars[i], GROUND)
	rink.tune(rink.cars[SHY])
	rink.bumped.connect(_on_bumped)
	_hang_net()
	_make_sparks()
	seat = PierSeat.add(self, "Drive a bumper car", "", Vector3(1.0, 1.3, 0.4), Vector3(0, 0.65, 3.42), cars[0].body, PierBumpersCar.EYE)
	seat.turn_limit = Vector2(150, 60)
	seat.began.connect(_get_in)
	seat.finished.connect(_get_out)
	seat.pressed.connect(_on_pressed)
	_hum = loop("loop_pier_bumpers_cars", Vector3(0, 0.6, 0), -7.0, 22.0)
	_own = loop("loop_pier_bumpers_own", Vector3.ZERO, -14.0, 8.0)
	_dash = words("000", 0.046, PierBumpersCar.COUNTER + Vector3(0, 0.0125, 0.0365), Color("e9d9a8"), "sign", cars[0].body)
	_dash.rotation.x = -0.35
	_dash.hide()
	set_process(false)


func capture() -> Variant:
	var places: Array[Array] = []
	for car: PierBumpersRink.Car in rink.cars:
		places.append([snappedf(car.at.x, 0.001), snappedf(car.at.y, 0.001), snappedf(car.yaw, 0.001)])
	return {"best": best, "lit": is_lit, "cars": places}


func restore(state: Variant) -> void:
	var saved: Dictionary = state
	best = int(saved.get("best", 0))
	set_lit(bool(saved.get("lit", true)))
	var places: Array = saved.get("cars", [])
	for i: int in mini(places.size(), cars.size()):
		rink.cars[i].at = Vector2(places[i][0], places[i][1])
		rink.cars[i].yaw = places[i][2]
		cars[i].follow(rink.cars[i], GROUND)
	changed.emit()


func is_running() -> bool:
	return time_left > 0.0


## Starts a round, or gives a running one its whole time again.
func start() -> void:
	if not is_running():
		sound("pier_bumpers_power", Vector3(0, 2.6, 0), 0.0)
		_warming = WARM_UP
	sound("pier_bell", Vector3(5.2, 2.2, 5.6), -2.0)
	time_left = ROUND
	if not _hum.playing:
		_hum.play()
	_shine()
	set_process(true)
	changed.emit()


## Ends the round now. The cars coast to a stop where they are.
func stop() -> void:
	if not is_running():
		return
	time_left = 0.0
	sound("pier_bell", Vector3(5.2, 2.2, 5.6), -2.0)
	sound("pier_bumpers_power", Vector3(0, 2.6, 0), -8.0, 0.7)
	if mine >= 0:
		Pier.punch(self, "bumpers")
		_ridden = -INF # Once is enough for this ride.
		_say_score()
		seat.say_hint("[Space]  Go again      [Q]  Another car      [Esc]  Get out")
	_shine()
	changed.emit()


func set_lit(on: bool) -> void:
	is_lit = on
	_shine()
	changed.emit()


## The net's bulbs and lamps, which are props of their own.
func add_bulbs(row: PierBulbs) -> void:
	_bulbs.append(row)
	_shine()


func _shine() -> void:
	for row: PierBulbs in _bulbs:
		row.dim(1.0 if is_lit else 0.0)
		row.chase(2.4 if is_running() else 0.0)


# Driving

func _get_in() -> void:
	mine = _nearest(Vector2(0, 3.0))
	_steer = 0.0
	_ridden = 0.0
	hits = 0
	_take_seat()
	seat._turn(Vector2(0, -0.14)) # A little down, to see the wheel
	start()
	seat.say_hint("[W] [S]  Drive      [A] [D]  Steer      Mouse  Look      [Q]  Another car      [Esc]  Get out")
	Captions.say(self, "Drive into the other cars. Only the hits you make count.", 5.0)


func _take_seat() -> void:
	seat.view.reparent(cars[mine].body, false)
	seat.view.position = PierBumpersCar.EYE
	_dash.reparent(cars[mine].body, false)
	_dash.show()
	_own.reparent(cars[mine], false)
	_own.volume_db = -40.0
	_own.play()
	_show_hits()


func _get_out() -> void:
	if _ridden > FAIR_RIDE and is_running():
		Pier.punch(self, "bumpers")
	if hits > 0 and is_running():
		_say_score()
	mine = -1
	_dash.hide()
	_own.stop()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		var next := (mine + 1) % cars.size()
		if next == SHY: # Somebody has that one.
			next = (next + 1) % cars.size()
		rink.cars[mine].throttle = 0.0
		mine = next
		_take_seat()
		sound("pier_bumpers_wheel", cars[mine].position, -8.0)
	elif event.is_action_pressed(&"fire") and not is_running() and seat.is_held():
		hits = 0
		_ridden = 0.0
		_show_hits()
		start()
		seat.say_hint("[W] [S]  Drive      [A] [D]  Steer      [Esc]  Get out")


func _nearest(to: Vector2) -> int:
	var found := 0
	for i: int in cars.size():
		if i != SHY and rink.cars[i].at.distance_to(to) < rink.cars[found].at.distance_to(to):
			found = i
	return found


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_warming = maxf(_warming - delta, 0.0)
	var before := ceili(time_left)
	if is_running() and _warming == 0.0:
		_ridden += delta if mine >= 0 else 0.0
		if time_left <= delta:
			stop()
		else:
			time_left -= delta
			if ceili(time_left) != before:
				if before == LAST_CALL + 1 and mine >= 0:
					sound("pier_bell", Vector3(5.2, 2.2, 5.6), -8.0, 1.15)
					Captions.say(self, "%d seconds left." % LAST_CALL, 2.5)
				changed.emit()
	var live := is_running() and _warming == 0.0
	for i: int in cars.size():
		var car := rink.cars[i]
		if not live:
			car.throttle = 0.0
			car.steer = move_toward(car.steer, 0.0, delta * 3.0)
		elif i == mine:
			var stick := seat.stick()
			_steer = move_toward(_steer, stick.x, delta * 5.0)
			car.throttle = -stick.y
			car.steer = _steer
		else:
			_drivers[i].drive(rink, i, mine, delta)
	rink.advance(delta)
	_power = move_toward(_power, 1.0 if live else 0.0, delta * 2.0)
	for i: int in cars.size():
		cars[i].follow(rink.cars[i], GROUND)
		cars[i].sway(delta, rink.cars[i].steer)
		cars[i].light(_power * (0.45 + 0.55 * minf(rink.cars[i].speed.length() / 1.5, 1.0)))
		_counted[i] = maxf(_counted[i] - delta, 0.0)
	_hum.volume_db = lerpf(-40.0, -7.0, sqrt(_power))
	_hum.pitch_scale = lerpf(0.5, 1.0, _power)
	if mine >= 0:
		var pace := minf(rink.cars[mine].speed.length() / PierBumpersRink.TOP, 1.2)
		_own.volume_db = lerpf(-40.0, -13.0, sqrt(clampf(pace + absf(rink.cars[mine].throttle) * 0.3, 0.0, 1.0)) * _power)
		_own.pitch_scale = 0.55 + 0.65 * pace
	_flash.light_energy = move_toward(_flash.light_energy, 0.0, delta * 22.0)
	if live:
		_next_spark -= delta
		if _next_spark <= 0.0:
			_next_spark = randf_range(0.25, 1.1)
			var i := randi() % cars.size()
			if rink.cars[i].speed.length() > 0.8:
				_spark(i, 0.5)
	elif not is_running() and rink.is_still() and _power == 0.0:
		_rest()


func _rest() -> void:
	_hum.stop()
	_own.stop()
	_flash.light_energy = 0.0
	for i: int in cars.size():
		rink.cars[i].speed = Vector2.ZERO
		rink.cars[i].spin = 0.0
		rink.cars[i].loose = 0.0
	set_process(false)


func _on_bumped(a: int, b: int, speed: float, at: Vector2, by_a: bool, by_b: bool) -> void:
	var way := (rink.cars[b].at - rink.cars[a].at).normalized() if b >= 0 else (at - rink.cars[a].at).normalized()
	cars[a].knock(-way * speed)
	_drivers[a].satisfied()
	if b >= 0:
		cars[b].knock(way * speed)
		_drivers[b].satisfied()
	if mine >= 0 and b >= 0 and mine in [a, b] and (by_a if mine == a else by_b):
		var other := b if mine == a else a
		if _counted[other] == 0.0 and is_running():
			hits += 1
			_show_hits()
			sound("pier_bumpers_flip", cars[mine].position + Vector3.UP, -4.0) # The counter on the dash
			if hits > best:
				best = hits
			changed.emit()
		_counted[other] = HIT_REST
	var here := Vector3(at.x, 0.4, at.y)
	var ours := mine >= 0 and mine in [a, b]
	var now := Time.get_ticks_msec()
	if not ours and now < _quiet_until: # Eight cars can meet at once, and one thud is enough.
		return
	_quiet_until = now + 90
	var loud := linear_to_db(clampf(speed / 3.5, 0.08, 1.0)) - (0.0 if ours else 5.0)
	if b < 0:
		sound("pier_bumpers_curb", here, loud, randf_range(0.9, 1.1))
	else:
		sound("pier_bumpers_thud_%d" % (randi() % 3), here, loud + 2.0, randf_range(0.92, 1.1))
	if speed > 1.7 and (ours or randf() < 0.4):
		sound("pier_bumpers_squeal", here, loud - 9.0, randf_range(0.85, 1.2))
	if speed > 1.2 and is_running():
		_spark(a, minf(speed / 3.0, 1.0))


func _show_hits() -> void:
	_dash.text = "%03d" % hits


func _say_score() -> void:
	var line := "%d hit%s." % [hits, "" if hits == 1 else "s"]
	if hits > 0 and hits >= best:
		line += " The best yet."
	Captions.say(self, line, 3.5)


# The net

func _hang_net() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/pier_bumpers/wire.png")
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.8
	paint.uv1_scale = Vector3(12.6 / 0.24, 6.3 / 0.139, 1)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(12.6, 6.3)
	sheet.material = paint
	part(sheet, Vector3(0, NET, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _make_sparks() -> void:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(2.6, 2.3, 1.7)
	var fleck := BoxMesh.new()
	fleck.size = Vector3(0.005, 0.034, 0.005)
	fleck.material = paint
	var way := ParticleProcessMaterial.new()
	way.direction = Vector3(0, -0.4, 0)
	way.spread = 85.0
	way.initial_velocity_min = 0.6
	way.initial_velocity_max = 2.8
	way.gravity = Vector3(0, -6.5, 0)
	way.scale_min = 0.4
	way.particle_flag_align_y = true
	for i: int in 3:
		var spray := GPUParticles3D.new()
		spray.amount = 26
		spray.lifetime = 0.65
		spray.one_shot = true
		spray.explosiveness = 0.9
		spray.emitting = false
		spray.process_material = way
		spray.draw_pass_1 = fleck
		spray.visibility_aabb = AABB(Vector3(-2, -3, -2), Vector3(4, 4, 4))
		spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(spray)
		_sparks.append(spray)
	_flash = lamp(Vector3(0, NET - 0.15, 0), Color("b4ccff"), 0.0, 5.0)


func _spark(i: int, strength: float) -> void:
	var at := cars[i].position + cars[i].basis * cars[i].tip
	at.y = NET - 0.02
	var spray: GPUParticles3D = _sparks.pop_front()
	_sparks.append(spray)
	spray.position = at
	spray.amount_ratio = 0.35 + 0.65 * strength
	spray.restart()
	_flash.position = at + Vector3.DOWN * 0.12
	_flash.light_energy = 1.2 + 2.2 * strength
	sound("pier_bumpers_spark", at, -16.0 + 7.0 * strength, randf_range(0.85, 1.25))
