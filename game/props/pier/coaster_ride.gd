class_name PierCoasterRide
extends Prop
## The Nor'easter: its rails, its train, and the two seats people ask for.
##
## The train rolls on real sums: gravity on every car, friction and air, a chain up
## the lift, and brakes. Its seats, the operator's levers and the camera at the drop
## all go through here.

## The train changed what it is doing, or a lever moved.
signal changed
## The front car is at the camera on the first drop.
signal passed_camera

enum State { READY, BOARDING, OUT }

const GROUP := &"pier_coaster"
const GRAVITY := 9.81
const TICK := 1.0 / 90.0
const DECK := 0.54
const PASSING := 3.0 # Metres a second through the station while the brake is off.
const HELD_FOR := 25.0 # Seconds a stopped chain waits before it starts again by itself.
const BAR_OPEN := -1.25 # Radians.
const GATE_OPEN := 1.35
const ROWS: Array[float] = [-0.24, 0.62] # Where each car's two rows are.
const FRONT_GATE := Vector3(2.5, 0, 7.85) # From the prop's origin.
const BACK_GATE := Vector3(2.5, 0, 3.3)
const LEAVES_AFTER := 3.4
const ALONE_AFTER := Vector2(240, 560) # Seconds between the trips nobody asked for.

var state := State.READY
## How far the front car has come since it left the station, and how fast it goes.
var distance := 0.0
var speed := 0.0
var brake_on := true
var chain_held := false
## Set while it goes round by itself.
var is_alone := false
var laps := 0
var line: PierCoasterLine
var cars: Array[Node3D] = []
var front_seat: PierSeat
var back_seat: PierSeat

var _bars: Array[Node3D] = []
var _bars_down: Array[bool] = []
var _gates: Array[Node3D] = []
var _clock := 0.0
var _held := 0.0
var _owed := 0.0
var _creak_in := 2.0
var _was := 0.0
var _jolt := 0.0
var _roar: AudioStreamPlayer3D
var _clank: AudioStreamPlayer3D
var _wind: AudioStreamPlayer3D
var _restless := Timer.new()


static func of(node: Node) -> PierCoasterRide:
	return node.get_tree().get_first_node_in_group(GROUP) as PierCoasterRide if node.is_inside_tree() else null


func _ready() -> void:
	add_to_group(GROUP)
	process_priority = -2 # Before the riders' eyes.
	line = PierCoasterLine.new()
	line.lay(self)
	for i: int in int(line.data.cars):
		var scene := load("res://game/props/generated/pier_coaster_car_%s.tscn" % "abc"[mini(i, 2)]) as PackedScene # Loaded late, as it is made from data.
		var car := scene.instantiate() as Node3D
		Blocks.light_from_probes(car)
		add_child(car)
		cars.append(car)
		for row: float in ROWS:
			_add_bar(car, row)
	_paint_front()
	_add_gate(FRONT_GATE)
	_add_gate(BACK_GATE)
	var hint := "Look around        Esc  Get off"
	front_seat = _add_seat("FrontSeat", "Ride in front", hint, FRONT_GATE, cars[0], ROWS[0])
	back_seat = _add_seat("BackSeat", "Ride in back", hint, BACK_GATE, cars[-1], ROWS[1])
	_roar = loop("loop_pier_coaster_roar", Vector3(0, 0.2, 0), -60.0, 34.0, cars[1])
	_clank = loop("loop_pier_coaster_chain", Vector3(0, 0.1, 0), -4.0, 26.0, cars[1])
	_wind = loop("loop_pier_coaster_wind", Vector3(0, 1.4, -0.4), -60.0, 8.0, cars[0])
	_add_bulbs()
	_place()
	set_process(false)
	_restless.one_shot = true
	_restless.timeout.connect(_go_alone)
	add_child(_restless)
	_rest()


func is_on_lift() -> bool:
	return state == State.OUT and distance > line.mark("lift") and distance < line.mark("lift", 1)


func has_rider() -> bool:
	return front_seat.in_use() or back_seat.in_use()


## Sends the train round with nobody in it.
func send() -> bool:
	if state != State.READY:
		return false
	_leave_station([])
	return true


func set_brake(on: bool) -> void:
	brake_on = on
	sound("pier_coaster_lever", cars[0].position, -4.0)
	changed.emit()


func hold_chain(on: bool) -> void:
	if on and not is_on_lift():
		return
	chain_held = on
	_held = 0.0
	sound("pier_coaster_dog", cars[0].position)
	changed.emit()


# --- Leaving and coming back

func _board(_seat: PierSeat) -> void:
	if state == State.READY:
		var all: Array[int] = []
		all.assign(range(_bars.size()))
		_leave_station(all)


## `down` lists the lap bars that close.
func _leave_station(down: Array) -> void:
	state = State.BOARDING
	_clock = 0.0
	_restless.stop()
	for i: int in _bars.size():
		_bars_down[i] = i in down
	sound("pier_bell", BACK_GATE + Vector3(0.3, 2.0, 2.0), -3.0)
	for seat: PierSeat in [front_seat, back_seat]:
		seat.enabled = seat.in_use()
	set_process(true)
	changed.emit()


func _go_alone() -> void:
	var pier := Pier.of(self)
	if state != State.READY or has_rider() or (pier != null and not pier.has_ridden("coaster")):
		_rest()
		return
	is_alone = true
	_leave_station([0])


func _rest() -> void:
	_restless.start(randf_range(ALONE_AFTER.x, ALONE_AFTER.y))


func _arrive() -> void:
	state = State.READY
	speed = 0.0
	distance = 0.0
	is_alone = false
	_clock = 0.0
	for i: int in _bars.size():
		_bars_down[i] = false
	sound("pier_coaster_bar", cars[0].position + Vector3.UP * 0.7, -6.0)
	for speaker: AudioStreamPlayer3D in [_roar, _clank, _wind]:
		speaker.stop()
	for seat: PierSeat in [front_seat, back_seat]:
		seat.enabled = true
		if seat.in_use():
			seat.say_hint("Esc  Get off")
	_rest()
	changed.emit()


# --- Running

func _process(delta: float) -> void:
	_clock += delta
	match state:
		State.BOARDING:
			if _clock > LEAVES_AFTER:
				state = State.OUT
				speed = 0.0
				laps = 0
				sound("pier_coaster_release", cars[0].position)
				_roar.play()
				changed.emit()
		State.OUT:
			_owed = minf(_owed + delta, 1.5)
			while _owed >= TICK and state == State.OUT:
				_owed -= TICK
				_roll(TICK)
			_hear(delta)
		State.READY:
			if _clock > 1.5: # The bars and gates have finished moving.
				set_process(false)
	_move_bars(delta)
	_place()


func _roll(tick: float) -> void:
	var data := line.data
	var before := distance
	if distance < line.mark("lift"): # Pushed out by tires under the track.
		speed = move_toward(speed, float(data.push), 1.4 * tick)
	elif distance < line.mark("lift", 1): # The chain carries all the weight.
		if chain_held:
			_held += tick
			if _held > HELD_FOR:
				hold_chain(false)
		speed = move_toward(speed, 0.0 if chain_held else float(data.chain), 4.0 * tick)
	else:
		var pull := 0.0
		for i: int in cars.size():
			pull += line.climb(distance - i * float(data.spacing)) / cars.size()
		speed += (-GRAVITY * (pull + float(data.roll)) - float(data.air) * speed * speed) * tick
		if distance > line.mark("brake"):
			speed = maxf(speed - float(data.grip) * tick, float(data.creep) if brake_on else PASSING)
			if brake_on and line.length - distance < 0.6:
				speed = minf(speed, maxf((line.length - distance) * 1.6, 0.12))
		elif distance > line.mark("trim") and distance < line.mark("trim", 1):
			speed = maxf(speed - float(data.hold) * tick, minf(speed, float(data.hold_to)))
		speed = maxf(speed, 0.1 if distance > line.mark("brake") else 0.8) # Never stranded.
	distance += speed * tick
	for id: String in ["photo", "brake", "lift"]:
		if before < line.mark(id) and distance >= line.mark(id):
			_reach(id)
	if before < line.mark("lift", 1) and distance >= line.mark("lift", 1):
		_clank.stop()
		chain_held = false
		sound("pier_coaster_dog", cars[0].position, 2.0, 0.8)
		changed.emit()
	if distance >= line.length - 0.02:
		if brake_on:
			_arrive()
		else:
			distance -= line.length
			laps += 1


func _reach(id: String) -> void:
	match id:
		"lift":
			_clank.play()
			sound("pier_coaster_dog", cars[0].position)
		"photo":
			passed_camera.emit()
			if has_rider():
				Pier.punch(self, "coaster")
		"brake":
			sound("pier_coaster_brake", cars[1].position, 0.0 if brake_on else -8.0)
	changed.emit()


func _hear(delta: float) -> void:
	var share := clampf(speed / 12.0, 0.0, 1.0)
	_roar.volume_db = linear_to_db(maxf(share ** 1.2, 0.001)) + 5.0
	_roar.pitch_scale = lerpf(0.55, 1.2, share)
	_clank.volume_db = -4.0 if not chain_held else -60.0
	if has_rider() != _wind.playing:
		_wind.playing = has_rider()
	_wind.volume_db = linear_to_db(maxf(share * share, 0.001)) + 2.0
	_wind.pitch_scale = lerpf(0.8, 1.25, share)
	for seat: PierSeat in [front_seat, back_seat]:
		seat.field_of_view = Settings.field_of_view + 5.0 * smoothstep(0.3, 1.0, share)
	if is_on_lift() and not chain_held:
		line.chain_material.uv1_offset.x -= speed * delta / 0.32
	_creak_in -= delta * (0.4 + share + 0.6 * maxf(line.press(distance, speed) - 1.5, 0.0))
	if _creak_in < 0.0: # The timber takes the weight.
		_creak_in = randf_range(0.8, 2.2)
		sound("pier_coaster_creak_%d" % randi_range(0, 2), cars.pick_random().position + Vector3.DOWN, -5.0 + share * 4.0, randf_range(0.8, 1.15))


# --- Moving parts

func _place() -> void:
	var rough := clampf(speed / 12.0, 0.0, 1.0)
	for i: int in cars.size():
		var place := distance - i * float(line.data.spacing)
		# Between its two axles, so that a car cuts corners as a real one does.
		var ahead := line.frame(place + 0.62)
		var behind := line.frame(place - 0.62)
		var way := (ahead.origin - behind.origin).normalized()
		var right := way.cross(ahead.basis.y + behind.basis.y).normalized()
		var basis := Basis(right, right.cross(way), -way)
		var at := (ahead.origin + behind.origin) / 2.0
		# Joints and flat spots in old wood. They come from the place, so each lap has the same ones.
		at += basis.y * (sin(place * 5.1) + sin(place * 11.7 + 1.0)) * 0.006 * rough + right * sin(place * 3.3) * 0.006 * rough
		basis = basis.rotated(way, (sin(place * 2.3) + sin(place * 7.9)) * 0.005 * rough)
		cars[i].transform = Transform3D(basis, at)


func _move_bars(delta: float) -> void:
	for i: int in _bars.size():
		var goal := 0.0 if _bars_down[i] and (state != State.BOARDING or _clock > 0.7) else BAR_OPEN
		if _bars[i].rotation.x != goal:
			_bars[i].rotation.x = move_toward(_bars[i].rotation.x, goal, delta * 2.2)
			if _bars[i].rotation.x == goal and goal == 0.0 and i in [0, _bars.size() - 1]:
				sound("pier_coaster_bar", _bars[i].get_parent_node_3d().position + Vector3.UP * 0.7)
	for gate: Node3D in _gates:
		gate.rotation.y = move_toward(gate.rotation.y, GATE_OPEN if state == State.READY else 0.0, delta * 1.6)


func _add_bar(car: Node3D, row: float) -> void:
	var bar := pivot(Vector3(0, 0.56, row - 0.45), car)
	var path: Array[Vector3] = [Vector3(-0.49, 0, 0), Vector3(-0.49, 0.13, 0.13), Vector3(-0.46, 0.17, 0.2), Vector3(-0.42, 0.18, 0.22),
			Vector3(0.42, 0.18, 0.22), Vector3(0.46, 0.17, 0.2), Vector3(0.49, 0.13, 0.13), Vector3(0.49, 0, 0)]
	tube(path, 0.019, "#5d5750 r0.45 m0.7", bar)
	var pad: Array[Vector3] = [Vector3(-0.38, 0.18, 0.22), Vector3(0.38, 0.18, 0.22)]
	tube(pad, 0.034, "#3a2420 r0.7", bar)
	bar.rotation.x = BAR_OPEN
	_bars.append(bar)
	_bars_down.append(false)


func _paint_front() -> void:
	var face := QuadMesh.new()
	face.size = Vector2(1.04, 0.42)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/pier_coaster_face/color.jpg")
	paint.roughness = 0.65
	face.material = paint
	var made := part(face, Vector3(0, 0.455, -1.066), cars[0])
	made.rotation.y = PI


func _add_gate(at: Vector3) -> void:
	var hinge := pivot(at + Vector3(0, DECK, 0.48))
	for y: float in [0.16, 0.92]:
		box(Vector3(0.035, 0.05, 0.94), Vector3(0, y, -0.48), "pier_car_coral", hinge)
	for i: int in 6:
		box(Vector3(0.022, 0.74, 0.022), Vector3(0, 0.54, -0.08 - 0.16 * i), "pier_car_coral", hinge)
	hinge.rotation.y = GATE_OPEN
	_gates.append(hinge)
	Blocks.add_shape(self, "GateShape", Vector3(0.05, 1.0, 1.0), at + Vector3(0, DECK + 0.5, 0))


func _add_seat(id: String, words_: String, hint: String, gate: Vector3, car: Node3D, row: float) -> PierSeat:
	var seat := PierSeat.add(self, words_, hint, Vector3(0.95, 1.2, 0.4), gate + Vector3(0, DECK + 0.75, 0), car, Vector3(-0.25, 1.28, row - 0.02), 90.0)
	seat.name = id
	seat.began.connect(_board.bind(seat))
	return seat


## Bulbs beside the rails, from the foot of the lift to the end of the high turn.
func _add_bulbs() -> void:
	var places := PackedVector3Array()
	var from := line.mark("lift") + 4.0
	while from < line.length * 0.54:
		var frame := line.frame(from)
		places.append(frame.origin + frame.basis.x * 1.02 - frame.basis.y * 0.2)
		from += 0.5
	PierBulbs.at(self, places, Color("ffb860"), 7.0, 0.055)
