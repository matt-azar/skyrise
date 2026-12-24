class_name PierRollingRace
extends PierRollingGame
## The Squirt Regatta. Four water pistols, four clowns with open mouths and four
## tin boats that climb while water goes in. Seats that nobody takes play too.

enum Phase { IDLE, READY, RACE, OVER }

const SEATS := 4
const GAP := 0.9 # Between seats.
const GUN := Vector3(0, 1.08, -0.2)
const MUZZLE := 0.19 # From the grip's pivot to the nozzle.
const MOUTH := Vector3(0, 1.235, -1.735)
const PACE := 6.6 # Of the water, m/s.
const DROPS := 22 # In each jet.
const LOW := 1.6 # Where the boats start.
const HIGH := 2.44
const BOARD := -2.09
const FASTEST := 13.0 # Seconds of a perfect aim to the top.
const G := 9.8
const HINT := "[Mouse]  Aim at the mouth     Hold [Click] or [Space]  Squirt"

class Lane:
	var seat: PropStation
	var gun: Node3D
	var boat: Node3D
	var yaw := 0.0
	var pitch := 0.1
	var wobble := 0.0 # How far off an empty seat aims.
	var skill := 0.7
	var flows := 0.0
	var climbed := 0.0
	var is_in := false # Water goes in the mouth.
	var place := 0
	var hit := Vector3.ZERO
	var bob := 0.0

var phase := Phase.IDLE
var mine := -1
var lanes: Array[Lane] = []

var _jets: MultiMeshInstance3D
var _heads: MultiMeshInstance3D
var _hats: MultiMeshInstance3D
var _clock := 0.0
var _finished := 0
var _spray: AudioStreamPlayer3D
var _gurgle: AudioStreamPlayer3D
var _bells: MultiMeshInstance3D
var _rung := -1
var _is_press_new := false


func _ready() -> void:
	remember()
	picture("regatta", Vector2(3.6, 1.3), Vector3(0, 2.06, BOARD))
	var gun := _make_gun()
	var boats := _make_boat()
	for i: int in SEATS:
		var lane := Lane.new()
		var over := (i - 1.5) * GAP
		lane.gun = pivot(GUN + Vector3(over, 0, 0))
		part(gun, Vector3.ZERO, lane.gun)
		lane.boat = pivot(Vector3(over, LOW, BOARD + 0.05))
		part(boats[i], Vector3.ZERO, lane.boat)
		lane.seat = station("Race a boat", "", Vector3(0.8, 0.7, 0.5), Vector3(over, 1.15, -0.05), Vector3(over, 1.4, 0.55), Vector3(over, 1.44, -1.9))
		lane.seat.name = "Station%d" % (i + 1)
		lane.seat.hint = HINT
		lane.seat.field_of_view = 62.0
		lane.seat.began.connect(_sit.bind(i))
		lane.seat.finished.connect(_stop)
		lane.seat.pressed.connect(_on_pressed)
		lanes.append(lane)
	desk = lanes[1].seat
	_make_heads()
	_jets = PierRollingMold.crowd(_make_drop(), DROPS * SEATS)
	_jets.custom_aabb = AABB(Vector3(-2, 0.8, -2.2), Vector3(4, 1.4, 2.4))
	add_child(_jets)
	_bells = PierRollingMold.crowd(PierRollingMold.new().lathe([Vector2(0.034, 0), Vector2(0.029, 0.008), Vector2(0.022, 0.034), Vector2(0.009, 0.045), Vector2(0, 0.047)], Vector3.ZERO, "#a8874a r0.35 m0.75").ball(Vector3.ONE * 0.012, Vector3(0, 0.0, 0), "#5a4a2a").mesh(), SEATS)
	add_child(_bells)
	_spray = loop("loop_pier_rolling_spray", Vector3(0, 1.1, -0.6), -13.0, 10.0)
	_gurgle = loop("loop_pier_rolling_gurgle", Vector3(0, 1.2, -1.6), -11.0, 10.0)
	add_voice(Vector3(1.6, 2.6, -1.9))
	_draw(0.0)
	set_process(false)


func _sit(i: int) -> void:
	mine = i
	desk = lanes[i].seat
	disarm()
	lanes[i].yaw = 0.05
	lanes[i].pitch = 0.1
	_line_up()
	set_process(true)


## The race goes on to its end without the player, and pays nobody.
func _stop() -> void:
	mine = -1
	if phase == Phase.READY or phase == Phase.OVER:
		phase = Phase.IDLE


func _line_up() -> void:
	phase = Phase.READY
	_clock = 0.0
	_finished = 0
	_rung = -1
	for lane: Lane in lanes:
		lane.place = 0
		lane.skill = randf_range(0.4, 0.72)
		lane.wobble = randf() * TAU
	desk.say_hint(HINT + "     The bell starts the race")


func _on_pressed(event: InputEvent) -> void:
	if mine < 0:
		return
	var moved := steady(event) * 0.85
	lanes[mine].yaw = clampf(lanes[mine].yaw - moved.x, -0.45, 0.45)
	lanes[mine].pitch = clampf(lanes[mine].pitch - moved.y, -0.25, 0.4)
	if phase == Phase.OVER and _clock > 1.2 and is_press(event):
		disarm()
		_line_up()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_clock += delta
	match phase:
		Phase.READY:
			for lane: Lane in lanes: # The boats run back down.
				if lane.climbed > 0.0:
					lane.climbed = move_toward(lane.climbed, 0.0, delta * 0.9)
			if _clock > 2.2:
				phase = Phase.RACE
				_clock = 0.0
				sound("pier_bell", Vector3(0, 2.5, -1.9), -8.0)
				say("race_start")
		Phase.RACE:
			if _clock > 45.0: # Nobody could be that slow, but no race goes on forever.
				_end()
	for i: int in SEATS:
		_work(i, delta)
	_draw(delta)
	_make_noise()
	if phase == Phase.IDLE and _clock > 3.0:
		var at_rest := true
		for lane: Lane in lanes:
			lane.climbed = move_toward(lane.climbed, 0.0, delta * 0.9)
			at_rest = at_rest and lane.climbed == 0.0 and lane.flows <= 0.0
		if at_rest:
			_draw(delta)
			set_process(false)


func _work(i: int, delta: float) -> void:
	var lane := lanes[i]
	var squirts := false
	if i == mine:
		var stick := desk.stick()
		lane.yaw = clampf(lane.yaw - stick.x * 0.35 * delta, -0.45, 0.45)
		lane.pitch = clampf(lane.pitch - stick.y * 0.3 * delta, -0.25, 0.4)
		squirts = is_firing() and phase != Phase.OVER
	else:
		squirts = phase == Phase.RACE and _clock > 0.25 + 0.2 * i
		lane.wobble += delta * (1.3 + 0.3 * i)
		var best_aim := aim_for(i)
		var off := (1.0 - lane.skill) * 0.055
		var goal := best_aim + Vector2(sin(lane.wobble * 1.7), cos(lane.wobble * 1.13)) * off
		var turned := Vector2(lane.yaw, lane.pitch).lerp(goal, 1.0 - exp(-3.0 * delta))
		lane.yaw = turned.x
		lane.pitch = turned.y
	lane.flows = move_toward(lane.flows, 1.0 if squirts else 0.0, delta * 5.0)
	lane.hit = _landing(i)
	var mouth := mouth_of(i)
	var miss := Vector2(lane.hit.x - mouth.x, lane.hit.y - mouth.y).length()
	lane.is_in = lane.flows > 0.7 and miss < 0.05
	if phase == Phase.RACE and lane.is_in and lane.place == 0:
		lane.climbed += delta / FASTEST * (1.0 if miss < 0.024 else remap(miss, 0.024, 0.05, 1.0, 0.35))
		if lane.climbed >= 1.0:
			lane.climbed = 1.0
			_come_in(i)


func _come_in(i: int) -> void:
	_finished += 1
	lanes[i].place = _finished
	_rung = i
	sound("pier_bell", Vector3((i - 1.5) * GAP, 2.5, -2.0), -4.0 if _finished == 1 else -12.0, 1.0 + 0.06 * _finished)
	if i == mine or _finished == SEATS - (1 if mine >= 0 and lanes[mine].place == 0 else 0):
		if i != mine and mine >= 0:
			_finished += 1
			lanes[mine].place = _finished
		_end()


func _end() -> void:
	phase = Phase.OVER
	var took := _clock
	_clock = 0.0
	if mine < 0:
		phase = Phase.IDLE
		return
	var place := lanes[mine].place if lanes[mine].place > 0 else SEATS
	var tickets: int = [0, 8, 4, 2, 1][place]
	if place == 1 and took < FASTEST * 1.2:
		tickets = 11
	var wins := best + (1 if place == 1 else 0)
	best = wins
	Pier.pay(self, "water_race", tickets)
	desk.say_hint("%s place. Races won: %d.     [Click]  Race again     [Esc]  Leave" % [["", "First", "Second", "Third", "Last"][place], wins])
	say("race_win" if place == 1 else "race_lose")


## Where a clown's mouth is now. The heads turn a little from side to side.
func mouth_of(i: int) -> Vector3:
	return MOUTH + Vector3((i - 1.5) * GAP + _sway(i) * 0.115, 0, 0)


func _sway(i: int) -> float:
	return sin(Time.get_ticks_msec() * 0.0009 * (1.0 + 0.12 * i) + i * 1.9) * 0.33


## The way to hold a pistol so that its water lands in the mouth: yaw and pitch.
func aim_for(i: int) -> Vector2:
	var from := lanes[i].gun.position
	var to := mouth_of(i) - from
	var yaw := atan2(-to.x, -to.z)
	var flat := Vector2(to.x, to.z).length() - MUZZLE
	var fall := G * flat * flat / (2.0 * PACE * PACE)
	# Near enough, since the angle is small.
	return Vector2(yaw, atan2(to.y + fall, flat + MUZZLE))


## Where the water crosses the plane of the mouths.
func _landing(i: int) -> Vector3:
	var lane := lanes[i]
	var way := Basis.from_euler(Vector3(lane.pitch, lane.yaw, 0)) * Vector3.FORWARD
	var from := lane.gun.position + way * MUZZLE
	var time := (MOUTH.z - from.z) / (way.z * PACE)
	return from + way * PACE * time + Vector3.DOWN * G * time * time / 2.0


func _make_noise() -> void:
	var flow := 0.0
	var into := false
	for lane: Lane in lanes:
		flow = maxf(flow, lane.flows)
		into = into or lane.is_in
	if flow > 0.3 and not _spray.playing:
		_spray.play()
	elif flow <= 0.3 and _spray.playing:
		_spray.stop()
	if into and not _gurgle.playing:
		_gurgle.play()
	elif not into and _gurgle.playing:
		_gurgle.stop()


func _draw(delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	for i: int in SEATS:
		var lane := lanes[i]
		lane.gun.rotation = Vector3(lane.pitch, lane.yaw, 0)
		lane.bob += delta * (7.0 if lane.is_in and phase == Phase.RACE else 1.0)
		var y := lerpf(LOW, HIGH, lane.climbed)
		lane.boat.position.y = lerpf(lane.boat.position.y, y, 1.0 - exp(-14.0 * delta)) if delta > 0.0 else y
		lane.boat.rotation.z = sin(lane.bob) * (0.13 if lane.is_in else 0.04)
		var over := (i - 1.5) * GAP
		var turned := Basis(Vector3.UP, _sway(i))
		_heads.multimesh.set_instance_transform(i, Transform3D(turned, Vector3(over, 1.28, -1.85)))
		_hats.multimesh.set_instance_transform(i, Transform3D(turned, Vector3(over, 1.28, -1.85)))
		var ringing := sin(time * 34.0) * 0.5 * maxf(1.0 - _clock, 0.0) if _rung == i else 0.0
		_bells.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, ringing), Vector3(over + 0.13, HIGH + 0.1, BOARD + 0.05)))
		_draw_jet(i, time)


## Drops along the water's path. They stretch the way they fly, so they make a
## rope of water. The last few splash off the plaster or go down the throat.
func _draw_jet(i: int, time: float) -> void:
	var lane := lanes[i]
	var way := Basis.from_euler(Vector3(lane.pitch, lane.yaw, 0)) * Vector3.FORWARD
	var from := lane.gun.position + way * MUZZLE
	var whole := (MOUTH.z - from.z) / (way.z * PACE)
	const SPLASH := 6
	for j: int in DROPS:
		var index := i * DROPS + j
		if lane.flows <= 0.02:
			_jets.multimesh.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), from))
			continue
		if j < DROPS - SPLASH:
			var t := fposmod(float(j) / (DROPS - SPLASH) + time / whole, 1.0) * whole * lane.flows
			var place := from + way * PACE * t + Vector3.DOWN * G * t * t / 2.0
			var going := way * PACE + Vector3.DOWN * G * t
			var long := 0.062 + 0.012 * sin(j * 5.0)
			var wide := 0.75 + 0.35 * sin(j * 2.7) + t * 1.4
			_jets.multimesh.set_instance_transform(index, Transform3D(Basis.looking_at(going, Vector3.UP) * Basis.from_scale(Vector3(wide, wide, long / 0.008)), place))
		else:
			var age := fposmod(time * 3.1 + j * 0.37, 1.0)
			var spread := Vector3(sin(j * 9.1 + floorf(time * 3.1 + j * 0.37)), 0.5 + 0.5 * sin(j * 4.7), 0.9) * (0.05 if lane.is_in else 0.17)
			var place := lane.hit + spread * age + Vector3.DOWN * 0.3 * age * age
			_jets.multimesh.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * (1.0 - age) * lane.flows * 1.3), place))


static func _make_drop() -> ArrayMesh:
	var mesh := PierRollingMold.new().ball(Vector3.ONE * 0.008, Vector3.ZERO, "#ffffff", Vector3.ZERO, 7).mesh()
	mesh.surface_set_material(0, Blocks.material("#b9d3d6 r0.05 a0.55"))
	return mesh


func _make_heads() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/pier/rolling_clown.gdshader")
	paint.set_shader_parameter(&"face", load("res://art/textures/pier_rolling/clown.png"))
	_heads = PierRollingMold.crowd(Shapes.sphere(Vector3(0.24, 0.27, 0.23), paint, 24), SEATS)
	_hats = PierRollingMold.crowd(null, SEATS)
	var mold := PierRollingMold.new()
	mold.ball(Vector3.ONE * 0.046, Vector3(0, 0.0, 0.122), "#a03b2c r0.4") # A nose, just over the mouth.
	mold.lathe([Vector2(0.078, 0), Vector2(0.074, 0.004), Vector2(0.034, 0.1), Vector2(0, 0.165)], Vector3(0.018, 0.105, 0), "#4b7f79 r0.8", Vector3(0, 0, -11))
	mold.ring(0.077, 0.009, Vector3(0.018, 0.108, 0), "#cfc0a0 r0.95", Vector3(0, 0, -11))
	for y: float in [0.05, 0.1]:
		mold.ball(Vector3.ONE * 0.021, Vector3(0.026 + y * 0.25, 0.115 + y, 0.062 - y * 0.42), "#c9a05a r0.8", Vector3.ZERO, 8)
	mold.ball(Vector3.ONE * 0.034, Vector3(0.05, 0.268, 0), "#cfc0a0 r0.95", Vector3.ZERO, 10)
	for side: float in [-1.0, 1.0]:
		for i: int in 6: # Tufts of hair, a bit moth-eaten.
			if side > 0.0 and i == 4:
				continue
			mold.ball(Vector3.ONE * (0.06 + 0.012 * sin(i * 2.3)), Vector3((0.122 + 0.014 * cos(i * 1.9)) * side, 0.06 - 0.026 * i, -0.02 + 0.026 * sin(i * 2.1)), "#9a5238 r1", Vector3.ZERO, 9)
		mold.ball(Vector3(0.02, 0.05, 0.034), Vector3(0.118 * side, 0.0, 0.022), "#cfbf9f r0.8", Vector3(0, 20 * side, 0), 9)
	for i: int in 9: # A ruff.
		var way := TAU * i / 9.0
		mold.ball(Vector3(0.09, 0.03, 0.075), Vector3(sin(way) * 0.075, -0.145, cos(way) * 0.075), "#c4b796 r0.95" if i % 2 == 0 else "#a8503f r0.95", Vector3(0, rad_to_deg(way), 0), 9)
	_hats.multimesh.mesh = mold.mesh()
	add_child(_heads)
	add_child(_hats)


## Brass, with a red grip, on a swivel. It points along -Z.
static func _make_gun() -> ArrayMesh:
	const BRASS := "#a8874a r0.35 m0.75"
	var mold := PierRollingMold.new()
	mold.lathe([Vector2(0, 0), Vector2(0.021, 0), Vector2(0.023, 0.012), Vector2(0.019, 0.03), Vector2(0.018, 0.12), Vector2(0.012, 0.135), Vector2(0.0095, 0.175), Vector2(0.011, 0.19), Vector2(0.006, 0.19), Vector2(0.006, 0.17)], Vector3(0, 0, 0.0), BRASS, Vector3(-90, 0, 0))
	mold.ball(Vector3(0.05, 0.05, 0.05), Vector3(0, 0, 0.0), BRASS)
	mold.tube([Vector3(0, -0.005, 0.012), Vector3(0, -0.05, 0.034), Vector3(0, -0.09, 0.045)], 0.015, "#8f3d31 r0.6", 9)
	mold.tube([Vector3(0, -0.02, -0.03), Vector3(0, -0.055, -0.03), Vector3(0, -0.062, 0.005), Vector3(0, -0.05, 0.03)], 0.003, BRASS, 6)
	mold.tube([Vector3(0, -0.02, -0.012), Vector3(0, -0.04, -0.018)], 0.004, "#2c2a28 r0.5 m0.5", 6)
	mold.box(Vector3(0.004, 0.014, 0.008), Vector3(0, 0.024, -0.115), BRASS, Vector3.ZERO, 0.001) # The sight.
	return mold.mesh()


static func _make_boat() -> Array[ArrayMesh]:
	var made: Array[ArrayMesh] = []
	for i: int in SEATS:
		var sail := ["#a8503f r0.6 m0.2", "#4b7f79 r0.6 m0.2", "#c9a05a r0.6 m0.2", "#8d97a5 r0.6 m0.2"][i] as String
		var mold := PierRollingMold.new()
		mold.prism([Vector2(-0.1, 0.045), Vector2(-0.075, 0.0), Vector2(0.06, 0.0), Vector2(0.12, 0.05)], 0.036, Vector3(0, -0.02, 0), "#6d4a30 r0.5 m0.2")
		mold.box(Vector3(0.2, 0.006, 0.04), Vector3(0.005, 0.022, 0), "#cfc0a0 r0.6 m0.2")
		mold.rod(0.0035, 0.2, Vector3(0.012, 0.02, 0), "#5a4634 r0.6", Vector3.ZERO, 7)
		mold.prism([Vector2(0.018, 0.034), Vector2(0.1, 0.034), Vector2(0.018, 0.21)], 0.003, Vector3(0, 0, 0.004), "#cfc0a0 r0.6 m0.2", Vector3(0, -14, 0))
		mold.prism([Vector2(0.004, 0.034), Vector2(-0.085, 0.034), Vector2(0.004, 0.2)], 0.003, Vector3(0, 0, 0.004), sail, Vector3(0, 12, 0))
		mold.prism([Vector2(0.012, 0.2), Vector2(0.012, 0.228), Vector2(-0.03, 0.214)], 0.002, Vector3.ZERO, sail)
		mold.box(Vector3(0.012, 0.02, 0.07), Vector3(0, 0, -0.04), "#2c2a28 r0.5 m0.5")
		made.append(mold.mesh())
	return made
