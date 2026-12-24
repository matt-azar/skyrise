class_name HauntedHearse
extends HauntedProp
## The Merrows' hearse. The lamps light, the back opens, and there is room on the
## box or inside. With the reins in hand it goes for a drive without leaving the
## house: the wheels turn, and somebody is between the shafts.
##
## Tells the house &"hearse" {"driving"}.

const WHEELS: Array[Array] = [[Vector3(-0.8, 0.58, -1.25), 0.58, 14], [Vector3(0.8, 0.58, -1.25), 0.58, 14], [Vector3(-0.76, 0.42, 0.85), 0.42, 12], [Vector3(0.76, 0.42, 0.85), 0.42, 12]]
const SPEED := 1.35 # Meters each second.
const DRIVE := 26.0

var is_driving := false

var _wheels: Array[Node3D] = []
var _flames: Array[HauntedFlame] = []
var _lamps: Array[Interactable] = []
var _doors: Array[Node3D] = []
var _door: Interactable
var _is_open := false
var _seat: Seat
var _bed: PropStation
var _hooves: AudioStreamPlayer3D
var _left := 0.0
var _pace := 0.0
var _clock := 0.0
var _seat_home := Vector3(0, 1.47, 1.12)
var _view_home := Transform3D.IDENTITY


func _ready() -> void:
	remember()
	for wheel: Array in WHEELS:
		_wheels.append(_wheel(wheel[0], wheel[1], wheel[2]))
	for i: int in 2:
		_lamp_at(i, Vector3((-1.0 if i == 0 else 1.0) * 0.7, 1.5, 0.96))
	for way: float in [-1.0, 1.0]:
		var door := pivot(Vector3(way * 0.56, 1.0, -1.86))
		for part_: Array in [[Vector3(0.04, 0.92, 0.03), Vector3(-0.02, 0.4, 0)], [Vector3(0.04, 0.92, 0.03), Vector3(-0.53, 0.4, 0)], [Vector3(0.55, 0.06, 0.03), Vector3(-0.275, -0.05, 0)], [Vector3(0.55, 0.06, 0.03), Vector3(-0.275, 0.85, 0)]]:
			rounded(part_[0], 0.008, (part_[1] as Vector3) * Vector3(way, 1, 1), "#0b0a0b r0.14", door)
		box(Vector3(0.5, 0.86, 0.006), Vector3(-0.275 * way, 0.4, 0), "#a9c0cc r0.02 a0.13", door)
		cylinder(0.012, 0.03, Vector3(-0.52 * way, 0.35, -0.03), "haunted_silver", door).rotation.x = PI / 2.0
		_doors.append(door)
	_door = handle("Open the back", Vector3(1.1, 1.0, 0.1), Vector3(0, 1.4, -1.9), func(_by: Player) -> void: open_back(not _is_open))
	_seat = Seat.new()
	_seat.name = "DriversSeat"
	_seat.position = _seat_home
	_seat.size = Vector3(1.0, 1.9, 0.6)
	_seat.prompt = "Climb up to the driver's seat"
	add_child(_seat)
	for i: int in 2: # The reins, over the dashboard and on toward the shafts.
		var x := -0.05 + i * 0.1
		tube([Vector3(x, 1.5, 1.42), Vector3(x, 1.34, 1.7), Vector3(x * 1.6, 1.25, 1.95), Vector3(x * 3.0, 1.35, 3.0), Vector3(x * 3.0, 1.62, 3.55)], 0.006, "#241610 r0.45")
	handle("Take the reins", Vector3(0.3, 0.3, 0.4), Vector3(0, 1.44, 1.55), func(_by: Player) -> void: drive(not is_driving))
	_bed = station("Lie down in the back", "[Space]  Knock, to drive on      [Esc]  Climb out", Vector3(0.9, 0.3, 1.9), Vector3(0, 1.02, -0.9), Vector3(0, 1.12, -1.35), Vector3(0.0, 1.42, 0.6))
	_bed.field_of_view = 82.0
	_view_home = _bed.view.transform
	_bed.collision_layer = 0
	_bed.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			sound("haunted_trade_knock", Vector3(0, 1.4, 0.8), -6.0)
			drive(not is_driving))
	_bed.began.connect(func() -> void: open_back(false))
	_bed.finished.connect(func() -> void: open_back(true), CONNECT_DEFERRED)
	_hooves = loop("loop_haunted_trade_hooves", Vector3(0, 0.6, 1.8), -60.0, 22.0)
	set_process(false)


func _wheel(at: Vector3, radius: float, spokes: int) -> Node3D:
	var wheel := pivot(at)
	var rim: Array[Vector3] = []
	for i: int in 33:
		rim.append(Vector3(0, cos(TAU * i / 32.0), sin(TAU * i / 32.0)) * (radius - 0.03))
	tube(rim, 0.026, "#0b0a0b r0.14", wheel)
	var tyre: Array[Vector3] = []
	for point: Vector3 in rim:
		tyre.append(point.normalized() * (radius - 0.008))
	tube(tyre, 0.012, "haunted_iron", wheel)
	for i: int in spokes:
		var way := Vector3(0, cos(TAU * i / spokes), sin(TAU * i / spokes))
		tube([way * 0.05 + Vector3(0.01, 0, 0), way * (radius - 0.04)], 0.013, "#0b0a0b r0.14", wheel)
	var hub := lathe([Vector2(0, -0.09), Vector2(0.045, -0.09), Vector2(0.06, -0.05), Vector2(0.07, 0), Vector2(0.06, 0.05), Vector2(0.045, 0.09), Vector2(0, 0.09)], Vector3.ZERO, "#1a1717 r0.2", wheel)
	hub.rotation.z = PI / 2.0
	for way: float in [-1.0, 1.0]:
		var cap := lathe([Vector2(0.046, 0), Vector2(0.044, 0.02), Vector2(0.02, 0.035), Vector2(0, 0.037)], Vector3(way * 0.088, 0, 0), "haunted_silver", wheel)
		cap.rotation.z = -way * PI / 2.0
	HauntedJoin.merge(wheel)
	return wheel


func _lamp_at(i: int, at: Vector3) -> void:
	var home := pivot(at)
	var silver := "haunted_silver"
	box(Vector3(0.16, 0.02, 0.16), Vector3(0, -0.14, 0), silver, home)
	box(Vector3(0.16, 0.02, 0.16), Vector3(0, 0.14, 0), silver, home)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			box(Vector3(0.012, 0.27, 0.012), Vector3(x * 0.07, 0, z * 0.07), silver, home)
	lathe([Vector2(0.1, 0), Vector2(0.08, 0.04), Vector2(0.035, 0.08), Vector2(0.03, 0.12), Vector2(0.045, 0.13), Vector2(0, 0.17)], Vector3(0, 0.15, 0), silver, home)
	lathe([Vector2(0, -0.12), Vector2(0.012, -0.11), Vector2(0.03, -0.04), Vector2(0.06, 0)], Vector3(0, -0.15, 0), silver, home)
	tube([Vector3(0, -0.2, 0), Vector3((0.12 if i == 0 else -0.12), -0.2, 0), Vector3((0.14 if i == 0 else -0.14), -0.1, 0)], 0.01, silver, home)
	cylinder(0.014, 0.1, Vector3(0, -0.08, 0), "haunted_wax", home)
	HauntedJoin.merge(home)
	for side: int in 4: # Bevelled panes.
		var pane := box(Vector3(0.128, 0.26, 0.003), Vector3(0, 0, 0.07).rotated(Vector3.UP, side * PI / 2.0), "#c8d4d8 r0.03 a0.16", home)
		pane.rotation.y = side * PI / 2.0
	var flame := HauntedFlame.add_to(home, Vector3(0, -0.028, 0), 1.5, 0.9, 4.5)
	_flames.append(flame)
	_lamps.append(handle("Snuff the lamp", Vector3(0.22, 0.44, 0.22), at, func(_by: Player) -> void: light_lamp(i, not _flames[i].lit)))


func light_lamp(i: int, now: bool, heard := true) -> void:
	_flames[i].lit = now
	_lamps[i].prompt = "Snuff the lamp" if now else "Light the lamp"
	if heard:
		sound("hotel_match" if now else "hotel_snuff", _lamps[i].position, -14.0)


func open_back(now: bool, heard := true) -> void:
	_is_open = now
	_door.prompt = "Close the back" if now else "Open the back"
	_door.position = Vector3(0.0, 1.4, -1.9) if not now else Vector3(1.0, 1.4, -2.05)
	(_door.get_node(^"Shape") as CollisionShape3D).disabled = false
	_bed.collision_layer = Interactable.LAYER if now else 0
	for i: int in 2:
		var turn := (-1.0 if i == 0 else 1.0) * (1.85 if now else 0.0) * -1.0
		if heard:
			create_tween().tween_property(_doors[i], ^"rotation:y", turn, 0.7).set_trans(Tween.TRANS_SINE)
		else:
			_doors[i].rotation.y = turn
	if heard:
		sound("haunted_trade_latch", Vector3(0, 1.3, -1.9), -8.0)


func drive(now: bool) -> void:
	is_driving = now
	_left = DRIVE
	var house := HauntedHouse.of(self)
	if house != null:
		house.tell(&"hearse", {"driving": now})
		if now:
			house.gutter(to_global(Vector3(0, 1.5, 1.5)), 7.0, 2.0)
	if now:
		sound("haunted_trade_bells", Vector3(0, 1.4, 2.6), -12.0)
		Captions.say(self, "Walk on.", 1.6)
		if not _hooves.playing:
			_hooves.play()
		set_process(true)
	else:
		Captions.say(self, "Whoa.", 1.4)


func _process(delta: float) -> void:
	_left -= delta
	if is_driving and _left <= 0.0:
		drive(false)
	_pace = move_toward(_pace, 1.0 if is_driving else 0.0, delta * 0.45)
	_clock += delta
	_hooves.volume_db = linear_to_db(maxf(_pace, 0.001)) - 5.0
	_hooves.pitch_scale = lerpf(0.75, 1.0, _pace)
	for i: int in _wheels.size():
		_wheels[i].rotate_x(SPEED * _pace * delta / float(WHEELS[i][1]))
	# The box and the bed sway on their springs.
	var sway := Vector3(sin(_clock * 2.3) * 0.012, absf(sin(_clock * 7.85)) * 0.008 + sin(_clock * 3.1) * 0.006, 0) * _pace
	_seat.position = _seat_home + sway
	_bed.view.transform = _view_home.translated(sway * 0.8)
	if _pace <= 0.0 and not is_driving:
		_hooves.stop()
		set_process(false)


func capture() -> Variant:
	return [_flames[0].lit, _flames[1].lit]


func restore(state: Variant) -> void:
	for i: int in 2:
		light_lamp(i, bool(state[i]), false)
