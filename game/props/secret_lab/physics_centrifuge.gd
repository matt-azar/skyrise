class_name LabPhysicsCentrifuge
extends Prop
## The human centrifuge. Sit in the cab at the gate and choose how heavy to be, or
## run it empty from the desk at the window (LabPhysicsSpinDesk).
##
## The numbers are real: the cab hangs from trunnions and swings out until its floor
## points along the pull, which is gravity and the turning added up. The rider's body
## waits at the gate, so nobody is ever inside the rail. The arm always comes to rest
## with the cab at the gate.

signal stirred ## It began to turn, or somebody got in.
signal settled ## It has stopped at the gate.

const GROUP := &"lab_physics_centrifuge"
const HUB := 1.35 # Height of the arm.
const REACH := 1.72 # From the hub to the trunnions.
const RADIUS := 2.0 # From the hub to the rider.
const LOW := 0.95 # From the trunnions to the cab's floor.
const EYE := Vector3(0, 0.21, 0.24) # From the trunnions.
const MOST := 5.5 # G
const CREEP := 0.8
const LAMPS := 7
const LINES: Array[Array] = [[3.95, "four"], [5.4, "five"]]
const STAMP_FROM := 2.95

## How far the lever is pushed, 0 to 1.
var lever := 0.0
## Radians a second.
var speed := 0.0
var best := 1.0
var rides := 0
## The last ride or run, one number of G for each half second.
var trace: PackedFloat32Array = []
var seat: PierSeat
var lamps_lit := 0
var lamps_seen := 0

var _angle := 0.0
var _arm: Node3D
var _cab: Node3D
var _tilt := 0.0
var _tilting := 0.0
var _door: Node3D
var _bucket: Node3D
var _g_needle: Node3D
var _speed_needle: Node3D
var _amp_needle: Node3D
var _spring: Node3D
var _weight: Node3D
var _bob: Node3D
var _stick: Node3D
var _balls: Array[MeshInstance3D] = []
var _lamp := -1
var _lamp_left := 0.0
var _next_lamp := 0.0
var _peak := 1.0
var _said := 0
var _blood := 0.0 # How gray the edges are, 0 to 1.
var _tunnel: Tunnel
var _since_sample := 0.0
var _voice: Voice
var _motor: AudioStreamPlayer3D
var _wind: AudioStreamPlayer3D
var _breath: AudioStreamPlayer3D
var _beacon: MeshInstance3D
var _on_beacon: Material
var _off_beacon: Material
var _clock := 0.0
var _is_posed := false


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	process_priority = -2
	_arm = pivot(Vector3(0, HUB, 0))
	LabPhysicsKit.piece(_arm, "lab_physics_arm", Vector3(0, -HUB, 0))
	_cab = pivot(Vector3(REACH, 0, 0), _arm)
	LabPhysicsKit.piece(_cab, "lab_physics_cab", Vector3(0, -LOW, 0))
	_door = pivot(Vector3(0.485, -LOW, -0.42), _cab)
	LabPhysicsKit.piece(_door, "lab_physics_cab_door")
	_bucket = pivot(Vector3(-1.02, -0.02, 0.3), _arm)
	LabPhysicsKit.piece(_bucket, "lab_physics_bucket", Vector3(0, -0.42, 0))
	_fit_out()
	_beacon = ball(0.05, Vector3(2.95, 1.36, 0.72), "#4a3412 r0.3")
	_on_beacon = Blocks.material("#ffb347 g2.5")
	_off_beacon = Blocks.material("#4a3412 r0.3")
	seat = PierSeat.add(self, "Sit in the centrifuge", "", Vector3(1.05, 1.5, 0.3), Vector3(2.92, 0.95, 0), _cab, EYE, 90.0)
	seat.turn_limit = Vector2(110, 55)
	seat.began.connect(_get_in)
	seat.finished.connect(_get_out)
	seat.pressed.connect(_on_pressed)
	var button := handle("Stop the arm", Vector3(0.16, 0.16, 0.16), Vector3(3.02, 1.13, -0.72), func(_by: Player) -> void:
		sound("lab_physics_switch", Vector3(3.0, 1.1, -0.72), -4.0)
		stop())
	button.name = "Stop"
	_voice = Voice.add_to(_cab, Vector3(0, 0.35, -0.5))
	_motor = loop("loop_lab_physics_motor", Vector3(0, 0.6, 0), -60.0, 22.0)
	_wind = loop("loop_lab_physics_wind", Vector3(0, 0.3, 0.3), -60.0, 9.0, _cab)
	_breath = loop("loop_lab_physics_breath", Vector3(0, 0, 0.35), -60.0, 6.0, _cab)
	Blocks.light_from_probes(_cab)
	_open_door(1.0)
	_show()
	set_process(false)


## The panel, the lamps and the two things that hang.
func _fit_out() -> void:
	var board := pivot(Vector3(0, 0.07, -0.585), _cab)
	board.rotation.x = -0.1
	_g_needle = LabPhysicsKit.dial(self, "g", 0.125, Vector3(0, 0.02, 0), board, true)
	_speed_needle = LabPhysicsKit.dial(self, "rpm", 0.072, Vector3(-0.235, 0.05, 0), board, true)
	_amp_needle = LabPhysicsKit.dial(self, "amps", 0.072, Vector3(0.235, 0.05, 0), board, true)
	LabPhysicsKit.label(self, "PRESS WHEN A LAMP LIGHTS", 0.017, Vector3(0, -0.195, 0.004), board, Color("e9e4d2"))
	var button := cylinder(0.022, 0.02, Vector3(0, -0.235, 0.008), "#e0b01c r0.35", board)
	button.rotation.x = PI / 2.0
	for i: int in LAMPS: # From edge to edge of what a rider can see.
		var a := deg_to_rad(-66.0 + 22.0 * i)
		_balls.append(ball(0.016, Vector3(sin(a) * 0.45, 0.3, EYE.z - 0.1 - cos(a) * 0.68), "#4a3412 r0.3", _cab))
	# A pound of brass on a spring, to the left
	_spring = pivot(Vector3(-0.36, 0.2, -0.4), _cab)
	var coil: Array[Vector3] = []
	for i: int in 73:
		coil.append(Vector3(cos(i * TAU / 9.0) * 0.014, -i / 72.0, sin(i * TAU / 9.0) * 0.014))
	tube(coil, 0.0016, "#b9bcbd r0.35 m0.85", _spring)
	_weight = pivot(Vector3.ZERO, _cab)
	lathe([Vector2(0, -0.06), Vector2(0.026, -0.06), Vector2(0.026, -0.018), Vector2(0.008, -0.01), Vector2(0.008, 0), Vector2(0, 0)] as Array[Vector2], Vector3.ZERO, "#b08a45 r0.28 m0.95", _weight)
	for g: int in range(1, 7):
		var mark := Vector3(-0.41, 0.2 - _stretch(g) - 0.04, -0.4)
		box(Vector3(0.018, 0.002, 0.002), mark, "#e9e4d2 r0.6", _cab)
		LabPhysicsKit.label(self, str(g), 0.018, mark + Vector3(-0.02, 0, 0.001), _cab, Color("e9e4d2"))
	# A plumb bob to the right. It shows where down has gone.
	_bob = pivot(Vector3(0.35, 0.28, -0.42), _cab)
	cylinder(0.0012, 0.2, Vector3(0, -0.1, 0), "#d8d2c0 r0.8", _bob)
	lathe([Vector2(0, -0.255), Vector2(0.013, -0.225), Vector2(0.013, -0.21), Vector2(0.004, -0.2), Vector2(0, -0.2)] as Array[Vector2], Vector3.ZERO, "#b08a45 r0.28 m0.95", _bob)
	LabPhysicsKit.panel(self, "expect", 0.25, Vector3(0.08, -0.33, -0.565), _cab, true)
	_stick = pivot(Vector3(0.3, -0.44, -0.26), _cab)
	cylinder(0.009, 0.24, Vector3(0, 0.12, 0), "#b9bcbd r0.3 m0.9", _stick)
	ball(0.028, Vector3(0, 0.25, 0), "#17130f r0.3", _stick)


func capture() -> Variant:
	return {"best": snappedf(best, 0.01), "rides": rides, "trace": Array(trace).map(func(g: float) -> float: return snappedf(g, 0.01))}


func restore(state: Variant) -> void:
	var kept: Dictionary = state
	best = float(kept.get("best", 1.0))
	rides = int(kept.get("rides", 0))
	trace = PackedFloat32Array(kept.get("trace", []) as Array)
	settled.emit()


func is_moving() -> bool:
	return speed > 0.0


func is_ridden() -> bool:
	return seat.in_use()


## All that the rider feels, in G: gravity and the turning together.
func pull() -> float:
	return sqrt(1.0 + pow(_outward(speed), 2.0))


static func _outward(at_speed: float) -> float:
	return at_speed * at_speed * RADIUS / 9.81


func rpm() -> float:
	return speed * 60.0 / TAU


## How fast the arm turns for a number of G.
static func speed_for(g: float) -> float:
	return sqrt(sqrt(maxf(g * g - 1.0, 0.0)) * 9.81 / RADIUS)


## Pushes or pulls the lever.
func push(by: float) -> void:
	set_lever(lever + by)


func set_lever(to: float) -> void:
	var before := lever
	lever = clampf(to, 0.0, 1.0)
	if lever > 0.0 and before == 0.0 and not is_moving():
		trace.clear()
		_since_sample = 0.0
		sound("lab_physics_switch", Vector3(0, 0.8, 0), -6.0)
	if lever > 0.0 and not is_processing():
		_wake()


func stop() -> void:
	if lever > 0.0:
		_squeal.call_deferred()
	lever = 0.0


## A moment late, because the floor may be closing with somebody in the cab.
func _squeal() -> void:
	if is_inside_tree():
		sound("lab_physics_brake", Vector3(0, 0.8, 0), -10.0)


## For pictures: turning already, at so many G.
func hold(g: float, angle := 0.0) -> void:
	set_lever((g - 1.0) / (MOST - 1.0))
	speed = speed_for(g)
	_angle = deg_to_rad(angle)
	_tilt = atan(_outward(speed))
	_open_door(0.0)
	_wake()
	_blood = clampf((g - 3.1) / 2.4, 0.0, 1.0)
	_ride(g, 0.0)
	_show()
	_is_posed = true


func _wake() -> void:
	set_process(true)
	if not _motor.playing:
		_motor.play()
	stirred.emit()


# --- Riding

func _get_in() -> void:
	_said = 0
	_peak = 1.0
	lamps_lit = 0
	lamps_seen = 0
	_next_lamp = 5.0
	set_lever(0.0)
	seat._turn(Vector2(0, -0.12))
	sound("lab_physics_gate", Vector3(2.4, 1.2, 0), -4.0)
	create_tween().tween_method(_open_door, 1.0, 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	_wind.play()
	_breath.play()
	_voice.speak("lab_physics/seat")
	seat.say_hint("[W] [S]  Faster, slower      [Space]  Report a lamp      Mouse  Look      [Esc]  Get out")
	_wake()


func _get_out() -> void:
	if _lamp >= 0: # They got out before they could report it.
		lamps_lit -= 1
	if _peak > 1.5:
		rides += 1
		best = maxf(best, _peak)
		var line := "Maximum: %.1f G." % _peak
		if lamps_lit > 0:
			line += " Lamps reported: %d of %d." % [lamps_seen, lamps_lit]
		Captions.say(self, line, 4.0)
	elif _voice.is_speaking():
		_voice.quiet()
	stop()
	_light_lamp(-1)
	_wind.stop()
	_breath.stop()
	_blood = 0.0
	if _tunnel != null:
		_tunnel.queue_free()
		_tunnel = null
	if not is_moving():
		_open_door(1.0)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and seat._armed:
		if _lamp >= 0:
			lamps_seen += 1
			sound("lab_physics_lamp", _cab.position + Vector3.UP * HUB, -10.0)
			_light_lamp(-1)
		else:
			sound("lab_physics_miss", _cab.position + Vector3.UP * HUB, -20.0)


func _light_lamp(which: int) -> void:
	if _lamp >= 0:
		_balls[_lamp].material_override = null
	_lamp = which
	if which >= 0:
		_balls[which].material_override = _on_beacon
		_lamp_left = 1.5
		lamps_lit += 1


# --- Every moment

func _process(delta: float) -> void:
	if _is_posed:
		return
	delta = minf(delta, 0.1)
	_clock += delta
	if not is_ridden() and lever > 0.0 and not LabPhysicsKit.is_near(self, 13.0):
		stop() # Nobody runs it from down the hall.
	if is_ridden() and seat.stick().y != 0.0:
		push(-seat.stick().y * delta * 0.32)
	var before := speed
	_turn(delta)
	var g := pull()
	# The cab swings like the pendulum it is, a little behind the pull.
	var wanted := atan(_outward(speed))
	_tilting += ((wanted - _tilt) * 26.0 - _tilting * 7.0) * delta
	_tilt += _tilting * delta
	_since_sample += delta
	if _since_sample >= 0.5 and (is_moving() or lever > 0.0):
		_since_sample = 0.0
		trace.append(g)
		if trace.size() > 400: # A long ride: keep every second number.
			var half := PackedFloat32Array()
			for i: int in range(0, trace.size(), 2):
				half.append(trace[i])
			trace = half
	_show((speed - before) / maxf(delta, 0.001))
	var loud := clampf(speed / 5.0, 0.0, 1.0)
	_motor.volume_db = lerpf(-34.0, -7.0, sqrt(loud)) if loud > 0.0 else -60.0
	_motor.pitch_scale = 0.35 + 0.75 * loud
	if is_ridden():
		_ride(g, delta)
	elif not is_moving() and lever == 0.0 and absf(_tilting) < 0.002 and absf(_tilt) < 0.002:
		_tilt = 0.0
		_rest()


func _turn(delta: float) -> void:
	if lever > 0.0:
		var wanted := speed_for(lerpf(1.0, MOST, lever))
		speed = move_toward(speed, wanted, delta * (0.5 if wanted > speed else 0.7))
	elif speed > CREEP:
		speed = maxf(speed - delta * 0.75, CREEP)
	elif speed > 0.0: # The last part of a turn, up to the gate.
		var left := TAU - fposmod(_angle, TAU)
		speed = minf(speed, sqrt(2.0 * 0.32 * left) + 0.012)
		if left <= speed * delta or left < 0.004:
			_angle = 0.0
			speed = 0.0
			sound("lab_physics_tap", Vector3(2.0, 1.0, 0), -8.0, 0.6)
			if is_ridden() and _peak > 1.5:
				_voice.speak("lab_physics/down")
			else:
				_open_door(1.0)
			return
	_angle = fposmod(_angle + speed * delta, TAU)


func _ride(g: float, delta: float) -> void:
	_peak = maxf(_peak, g)
	while _said < LINES.size() and g >= float(LINES[_said][0]):
		_voice.speak("lab_physics/" + String(LINES[_said][1]))
		_said += 1
	if g >= STAMP_FROM:
		SecretLab.stamp(self, "spin")
	_blood = lerpf(_blood, clampf((g - 3.1) / 2.4, 0.0, 1.0), 1.0 - exp(-delta * 0.7))
	if _blood > 0.02 and _tunnel == null:
		_tunnel = Tunnel.new()
		add_child(_tunnel)
	if _tunnel != null:
		_tunnel.close(_blood)
	seat.field_of_view = Settings.field_of_view * (1.0 - 0.2 * _blood)
	var shake := clampf(speed / 5.0, 0.0, 1.0) * 0.0016
	seat.view.position = EYE + Vector3(sin(_clock * 41.0), sin(_clock * 57.0) - _blood * 6.0, 0) * shake
	var air := clampf(speed / 5.0, 0.0, 1.0)
	_wind.volume_db = lerpf(-46.0, -9.0, sqrt(air))
	_wind.pitch_scale = 0.6 + 0.6 * air
	_breath.volume_db = lerpf(-50.0, -14.0, sqrt(clampf((g - 2.2) / 2.0, 0.0, 1.0)))
	# The lamps
	if _lamp >= 0:
		_lamp_left -= delta
		if _lamp_left <= 0.0:
			_light_lamp(-1)
	if g > 1.4 and _lamp < 0:
		_next_lamp -= delta
		if _next_lamp <= 0.0:
			_next_lamp = randf_range(1.6, 3.6)
			_light_lamp(randi() % LAMPS)


static func _stretch(g: float) -> float:
	return 0.05 + 0.034 * g


func _show(gaining := 0.0) -> void:
	var g := pull()
	_arm.rotation.y = _angle
	_cab.rotation.z = _tilt
	# The bucket on the short side swings out too, by less, and the water stays in.
	_bucket.rotation.z = -atan(speed * speed * 1.1 / 9.81)
	LabPhysicsKit.point(_g_needle, g / 6.0)
	LabPhysicsKit.point(_speed_needle, rpm() / 60.0)
	LabPhysicsKit.point(_amp_needle, clampf(speed * 0.09 + maxf(gaining, 0.0) * 0.7, 0.0, 1.0))
	_spring.scale.y = _stretch(g)
	_weight.position = _spring.position + Vector3.DOWN * _stretch(g)
	_bob.rotation = Vector3(-clampf(gaining * RADIUS / 9.81, -0.4, 0.4), 0, atan(_outward(speed)) - _tilt)
	_stick.rotation.x = lerpf(0.45, -0.45, lever)
	_beacon.material_override = _on_beacon if is_moving() and fmod(_clock, 0.8) < 0.4 else _off_beacon
	var free := not is_moving()
	if seat != null and not is_ridden():
		seat.enabled = free
		seat.prompt = "Sit in the centrifuge" if free else "Wait for the arm to stop"


## 1 is open.
func _open_door(part: float) -> void:
	_door.rotation.y = part * deg_to_rad(-115.0)


func _rest() -> void:
	_motor.stop()
	_show()
	set_process(false)
	settled.emit()


## Gray that closes in from the edges. It only covers the edges, so it costs little.
class Tunnel extends CanvasLayer:
	const SIDES := 40

	var _part := 0.0
	var _page := Control.new()

	func _init() -> void:
		layer = 1
		_page.set_anchors_preset(Control.PRESET_FULL_RECT)
		_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_page.draw.connect(_paint)
		add_child(_page)

	func close(part: float) -> void:
		if absf(part - _part) > 0.004:
			_part = part
			_page.queue_redraw()

	func _paint() -> void:
		var half := _page.size / 2.0
		var rings: Array[Vector2] = [half * lerpf(1.25, 0.5, _part), half * lerpf(1.45, 0.95, _part), half * 1.6]
		var gray := Color(0.36, 0.35, 0.34)
		var tints: Array[Color] = [Color(gray, 0.0), Color(gray.darkened(0.3 * _part), 0.72 * _part), Color(gray.darkened(0.5 * _part), 0.9 * _part)]
		for ring: int in 2:
			for i: int in SIDES:
				var a := Vector2.from_angle(TAU * i / SIDES)
				var b := Vector2.from_angle(TAU * (i + 1) / SIDES)
				_page.draw_polygon(PackedVector2Array([half + a * rings[ring], half + b * rings[ring], half + b * rings[ring + 1], half + a * rings[ring + 1]]),
						PackedColorArray([tints[ring], tints[ring], tints[ring + 1], tints[ring + 1]]))
