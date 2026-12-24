class_name VaultDoor
extends Prop
## The bank's round door. Work out or feel out three numbers on the dial, spin the
## wheel to draw the bolts, then pull. It weighs twenty-two tons and moves like it.
##
## The origin is on the ground in the middle of the opening, on the hall's side,
## which is +Z. The hinge is at -X. The wall around it is the prop's boxes.

enum State { LOCKED, FREE, DRAWN, OPEN }

const NUMBERS: Array[int] = [87, 34, 62]
## Numbers that scrape and mean nothing, for each of the three.
const FALSE_GATES: Array[Array] = [[71, 12], [48, 21], [55, 90]]
const MIDDLE := Vector3(0, 1.56, 0)
const HINGE := Vector3(-2.02, 0, 0.3)
const DIAL := Vector3(0.52, 0.12, 0.3) # From the middle.
const WHEEL := Vector3(0.46, -0.52, 0.36)
const OPEN_ANGLE := deg_to_rad(113.0)
const SECONDS := 10.0
const BOLTS := 16
const RODS := 12
const TURNS := 2.25 # Of the wheel, to draw the bolts.
const SLOW := 8.0 # Numbers a second.
const FAST := 42.0
const REST := 0.8
const STEEL := "vault_steel"
const BRONZE := "vault_bronze"

var state := State.LOCKED
## What the dial points at.
var number := 0
## 0 when the bolts are out, 1 when they are drawn.
var drawn := 0.0
var moving := false

var _swing: AnimatableBody3D
var _shape: CollisionShape3D
var _dial_station: PropStation
var _wheel_station: PropStation
var _pull: Interactable
var _push: Interactable
var _time_lock: Interactable
var _dial: Node3D
var _wheel: Node3D
var _bolts: MultiMeshInstance3D
var _rods: MultiMeshInstance3D
var _wheels: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _bridge: Node3D
var _bridge_shapes: Array[CollisionShape3D] = []
var _groan: AudioStreamPlayer3D
var _ticking: AudioStreamPlayer3D
var _tween: Tween
var _way := 0
var _stops: Array[int] = []
var _held := 0.0
var _part := 0.0
var _rest := 0.0
var _ratchet := 0
var _wound := 0


func _ready() -> void:
	remember()
	_swing = AnimatableBody3D.new()
	_swing.sync_to_physics = false
	_swing.position = HINGE
	add_child(_swing)
	_shape = CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = Vector3(2.9, 2.9, 0.9)
	_shape.shape = solid
	_shape.position = MIDDLE - HINGE + Vector3(0, 0, -0.28)
	_swing.add_child(_shape)
	var leaf := pivot(MIDDLE - HINGE, _swing)
	_build_front(leaf)
	_build_back(leaf)
	_bolts = _many(leaf, Blocks.cylinder_mesh(Vector3(0.105, 0.34, 0.105), STEEL), BOLTS)
	_rods = _many(leaf, Blocks.cylinder_mesh(Vector3(0.05, 0.62, 0.05), "#b9bcc0 r0.24 m0.45"), RODS)
	_build_bridge()
	_groan = loop("loop_vault_hinge", Vector3(-1.2, 1.2, 0.6), 0.0, 45.0)
	_groan.unit_size = 9.0
	_show_drawn()
	_show()


func capture() -> Variant:
	return {"state": state, "number": number, "drawn": drawn, "wound": _wound}


func restore(saved: Variant) -> void:
	var data := saved as Dictionary
	state = int(data.get("state", 0)) as State
	number = int(data.get("number", 0))
	drawn = float(data.get("drawn", 0.0))
	_wound = int(data.get("wound", 0))
	_swing.rotation.y = -OPEN_ANGLE if state == State.OPEN else 0.0
	_show_drawn()
	_show()


## Turns the dial one number: 1 clockwise, -1 the other way.
func turn(way: int) -> void:
	if state != State.LOCKED:
		return
	if way != _way:
		if _way != 0:
			_stops.append(number)
			_stops = _stops.slice(-2)
		_way = way
	number = posmod(number + way, 100)
	_rest = 0.0
	_dial.rotation.z = TAU * number / 100.0
	_drag_wheels()
	var fast := Input.is_action_pressed(&"sprint")
	var listening := Hands.has(self, "vault_stethoscope")
	var place := MIDDLE + DIAL
	var sought := found()
	if fast:
		sound("vault_tick", place, -16.0, randf_range(0.95, 1.05))
	elif number == NUMBERS[sought]:
		sound("vault_gate", place, 0.0 if listening else -17.0)
		if listening:
			Captions.say(self, ["Something drops.", "Something drops. That is two.", "Something drops, and waits."][sought], 1.4)
	elif listening and number in FALSE_GATES[sought]:
		sound("vault_false", place, -4.0)
		Captions.say(self, "A scrape. Nothing falls.", 1.0)
	else:
		sound("vault_tick", place, -9.0 if listening else -13.0, randf_range(0.97, 1.03))


## How many of the numbers have been set, from 0 to 2.
func found() -> int:
	if _stops.size() == 2 and _close(_stops[0], NUMBERS[0]) and _close(_stops[1], NUMBERS[1]):
		return 2
	return 1 if not _stops.is_empty() and _close(_stops[-1], NUMBERS[0]) else 0


## Spins the wheel by a part of its way. Positive draws the bolts.
func spin(amount: float) -> void:
	if state != State.FREE and state != State.DRAWN:
		return
	var before := drawn
	drawn = clampf(drawn + amount, 0.0, 1.0)
	_show_drawn()
	var tooth := floori(drawn * 26.0)
	if tooth != _ratchet:
		_ratchet = tooth
		sound("vault_ratchet", MIDDLE + WHEEL, -6.0, lerpf(1.1, 0.85, drawn))
	if drawn >= 1.0 and before < 1.0:
		sound("vault_bolts", MIDDLE, 2.0)
		state = State.DRAWN
		Captions.say(self, "Sixteen bolts, all at once.")
		_show()
	elif drawn < 1.0 and before >= 1.0:
		state = State.FREE
		_show()
	elif drawn <= 0.0 and before > 0.0:
		sound("vault_bolts", MIDDLE, 0.0, 0.9)
		_lock()


func open(instant := false) -> void:
	state = State.OPEN
	_go(-OPEN_ANGLE, instant)
	fact("vault_open")


func close(instant := false) -> void:
	state = State.DRAWN
	_go(0.0, instant)


func _process(delta: float) -> void:
	if _dial_station.in_use():
		var way := signi(roundi(_dial_station.stick().x))
		if way == 0:
			_held = 0.0
			_rest += delta
			if state == State.LOCKED and found() == 2 and _close(number, NUMBERS[2]) and _rest > REST:
				_release()
		else:
			if _held == 0.0:
				_part = 1.0
			_held += delta
			if _held > 0.22:
				_part += delta * (FAST if Input.is_action_pressed(&"sprint") else SLOW)
			while _part >= 1.0:
				_part -= 1.0
				turn(way)
	elif _wheel_station.in_use():
		var way := _wheel_station.stick().x + (1.0 if _wheel_station.is_held() else 0.0)
		if way != 0.0:
			spin(clampf(way, -1.0, 1.0) * delta / 4.5)
			if state == State.LOCKED or state == State.DRAWN:
				_wheel_station.leave()


func _exit_tree() -> void:
	_shake(0.0)


## The fence falls into all three gates.
func _release() -> void:
	state = State.FREE
	_stops.clear()
	_way = 0
	sound("vault_fence", MIDDLE, 3.0)
	Captions.say(self, "The dial stops dead. Inside, something heavy lets go.")
	_dial_station.leave()
	_show()


func _lock() -> void:
	state = State.LOCKED
	_stops.clear()
	_way = 0
	number = 0
	_wheel_station.leave()
	Captions.say(self, "Locked again. The dial runs free.")
	_show()


func _go(angle: float, instant: bool) -> void:
	_show()
	if _tween != null:
		_tween.kill()
	if instant:
		moving = false
		_swing.rotation.y = angle
		_shape.disabled = false
		_show()
		return
	moving = true
	_shape.disabled = true # It passes through anyone in the way instead of pushing them.
	_pull.enabled = false
	_push.enabled = false
	_groan.pitch_scale = 0.8
	_groan.volume_db = -14.0
	_groan.play()
	var share := absf(angle - _swing.rotation.y) / OPEN_ANGLE
	_tween = create_tween()
	_tween.tween_method(func(at: float) -> void:
		_swing.rotation.y = at
		var speed := sin(PI * clampf(1.0 - absf(angle - at) / OPEN_ANGLE, 0.03, 1.0))
		_groan.volume_db = lerpf(-14.0, 1.0, speed)
		_groan.pitch_scale = lerpf(0.72, 1.0, speed)
		_shake(0.0022 * speed), _swing.rotation.y, angle, maxf(SECONDS * share, 1.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func() -> void:
		_groan.stop()
		_shake(0.0)
		moving = false
		sound("vault_thud", MIDDLE, 4.0 if state == State.OPEN else 6.0)
		_show()
		_settle())


## Becomes solid again once nobody is standing in it.
func _settle() -> void:
	while is_inside_tree() and _blocked():
		await get_tree().create_timer(0.2, false, true).timeout
		if moving:
			return
	_shape.disabled = false


func _blocked() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := _swing.to_local(player.global_position) - _shape.position
	return absf(at.x) < 1.85 and absf(at.z) < 0.85 and absf(at.y) < 3.0


func _shake(amount: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		player.rumble = amount if player.global_position.distance_to(global_position) < 14.0 else 0.0


func _close(a: int, b: int) -> bool:
	var apart := absi(a - b)
	return mini(apart, 100 - apart) <= 1


func _show() -> void:
	_dial.rotation.z = TAU * number / 100.0
	_drag_wheels()
	_dial_station.enabled = state == State.LOCKED
	_wheel_station.enabled = state == State.FREE or state == State.DRAWN
	_wheel_station.prompt = "Spin the wheel" if state == State.FREE else "Throw the bolts"
	_wheel_station.hint = ("[D]  Draw the bolts" if state == State.FREE else "[A]  Throw the bolts and lock it") + "      [Esc]  Step back"
	_pull.enabled = not moving and state != State.OPEN
	_pull.prompt = "Pull the door open" if state == State.DRAWN else "Try the door"
	_push.enabled = not moving and state == State.OPEN
	_bridge.visible = state == State.OPEN
	for shape: CollisionShape3D in _bridge_shapes:
		shape.disabled = state != State.OPEN
	if _wound > 0 and not _ticking.playing:
		_ticking.play()
	for i: int in _hands.size():
		_hands[i].rotation.z = -TAU * mini(_wound, 9) / 12.0


func _show_drawn() -> void:
	for i: int in BOLTS:
		var angle := TAU * (i + 0.5) / BOLTS
		_bolts.multimesh.set_instance_transform(i, _spoke(angle, lerpf(1.36, 1.15, drawn), -0.42))
	for i: int in RODS:
		var angle := TAU * (i + 0.5) / RODS
		_rods.multimesh.set_instance_transform(i, _spoke(angle, lerpf(0.86, 0.72, drawn), 0.2))
	_wheel.rotation.z = -TAU * TURNS * drawn


## The wheels behind the glass follow the dial, each let go at its own gate.
func _drag_wheels() -> void:
	for i: int in _wheels.size():
		var at := number if i >= found() or state != State.LOCKED else NUMBERS[i]
		_wheels[i].rotation.z = TAU * (at - NUMBERS[i]) / 100.0 if state == State.LOCKED else 0.0


static func _spoke(angle: float, radius: float, z: float) -> Transform3D:
	var way := Vector3(sin(angle), cos(angle), 0)
	return Transform3D(Basis(way.cross(Vector3.BACK), way, Vector3.BACK), way * radius + Vector3(0, 0, z))


func _many(parent: Node3D, mesh: Mesh, count: int) -> MultiMeshInstance3D:
	var made := MultiMeshInstance3D.new()
	made.multimesh = MultiMesh.new()
	made.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	made.multimesh.mesh = mesh
	made.multimesh.instance_count = count
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(made)
	return made


## Something turned on a lathe whose axis points out of the door.
func _turned(outline: Array[Vector2], at: Vector3, material: String, parent: Node3D, sides := 72) -> void:
	var made := part(Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), sides), at, parent)
	made.rotation.x = PI / 2.0


func _build_front(leaf: Node3D) -> void:
	var still := pivot(Vector3.ZERO, leaf)
	_turned([Vector2(0, 0.2), Vector2(1.02, 0.2), Vector2(1.05, 0.17), Vector2(1.05, 0.14), Vector2(1.3, 0.14), Vector2(1.36, 0.1), Vector2(1.52, 0.1), Vector2(1.54, 0.08), Vector2(1.54, 0.0), Vector2(1.42, 0.0),
			Vector2(1.42, -0.26), Vector2(1.35, -0.26), Vector2(1.35, -0.54), Vector2(1.27, -0.54), Vector2(1.27, -0.76), Vector2(0.0, -0.76)], Vector3.ZERO, STEEL, still)
	_turned([Vector2(1.08, 0.14), Vector2(1.09, 0.165), Vector2(1.25, 0.165), Vector2(1.26, 0.14)], Vector3.ZERO, BRONZE, still)
	_turned([Vector2(0.0, 0.44), Vector2(0.14, 0.44), Vector2(0.2, 0.4), Vector2(0.22, 0.3), Vector2(0.44, 0.26), Vector2(0.48, 0.2)], Vector3.ZERO, BRONZE, still, 48)
	for i: int in 36: # Studs round the edge.
		var angle := TAU * i / 36.0
		var stud := cylinder(0.022, 0.03, Vector3(sin(angle) * 1.445, cos(angle) * 1.445, 0.108), BRONZE, still)
		stud.rotation.x = PI / 2.0
	for i: int in RODS: # The guides that the rods slide in.
		var angle := TAU * (i + 0.5) / RODS
		for radius: float in [0.62, 0.95]:
			var guide := box(Vector3(0.13, 0.07, 0.1), Vector3.ZERO, BRONZE, still)
			guide.transform = _spoke(angle, radius, 0.215)
	# The crane that carries it, from the hinge to the hub.
	var post := HINGE.x - MIDDLE.x
	for side: float in [-1.0, 1.0]:
		var from := Vector3(post, side * 0.95, 0.12)
		var to := Vector3(0, side * 0.06, 0.38)
		var arm := box(Vector3(from.distance_to(to), 0.2, 0.13), (from + to) / 2.0, STEEL, still)
		arm.basis = Basis(Vector3.BACK, atan2(to.y - from.y, to.x - from.x)) * Basis(Vector3.UP, -atan2(to.z - from.z, absf(to.x - from.x)))
		cylinder(0.15, 0.34, Vector3(post, side * 0.95, 0), BRONZE, still)
		cylinder(0.17, 0.03, Vector3(post, side * 0.95 + 0.17, 0), STEEL, still)
		cylinder(0.17, 0.03, Vector3(post, side * 0.95 - 0.17, 0), STEEL, still)
	# The dial's housing, and the shaft of the wheel.
	_turned([Vector2(0.21, -0.12), Vector2(0.21, -0.03), Vector2(0.19, 0.0), Vector2(0.148, 0.004), Vector2(0.145, -0.02), Vector2(0, -0.02)], DIAL, BRONZE, still, 48)
	_turned([Vector2(0.11, -0.2), Vector2(0.11, -0.05), Vector2(0.07, -0.03), Vector2(0.05, -0.03)], WHEEL, BRONZE, still, 32)
	box(Vector3(0.006, 0.026, 0.004), DIAL + Vector3(0, 0.163, 0.004), "#f0ead8 r0.4", still)
	# A bar to pull it by.
	tube([Vector3(1.2, 0.36, 0.14), Vector3(1.2, 0.36, 0.3), Vector3(1.2, -0.36, 0.3), Vector3(1.2, -0.36, 0.14)], 0.025, "#b9bcc0 r0.24 m0.45", still)
	BarMesh.merge(still)
	var name_plate := words("CORN & HARBOR TRUST", 0.062, Vector3(0, 0.82, 0.206), Color("4a321c"), "serif_bold", leaf)
	name_plate.pixel_size = 0.0011
	words("BELL & DAUGHTER   1887", 0.03, Vector3(0, 0.74, 0.206), Color("4a321c"), "serif_bold", leaf)

	_dial = pivot(DIAL, leaf)
	var face := part(QuadMesh.new(), Vector3(0, 0, 0.002), _dial)
	(face.mesh as QuadMesh).size = Vector2.ONE * 0.29
	var ink := VaultKit.paper("dial.jpg", Rect2(0, 0, 1, 1), 0.12).duplicate() as StandardMaterial3D
	ink.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	(face.mesh as QuadMesh).material = ink
	var knob := pivot(Vector3.ZERO, _dial)
	_turned([Vector2(0.074, 0.0), Vector2(0.074, 0.012), Vector2(0.05, 0.02), Vector2(0.046, 0.055), Vector2(0.04, 0.062), Vector2(0, 0.062)], Vector3.ZERO, "#16171a r0.3 m0.4", knob, 32)
	for i: int in 20:
		var ridge := box(Vector3(0.004, 0.008, 0.036), Vector3(sin(TAU * i / 20.0), cos(TAU * i / 20.0), 0) * 0.048 + Vector3(0, 0, 0.04), "#24262a r0.3 m0.5", knob)
		ridge.rotation.z = -TAU * i / 20.0
	BarMesh.merge(knob)

	_wheel = pivot(WHEEL, leaf)
	var ring_points: Array[Vector3] = []
	for i: int in 41:
		ring_points.append(Vector3(sin(TAU * i / 40.0), cos(TAU * i / 40.0), 0) * 0.3)
	tube(ring_points, 0.02, "#b9bcc0 r0.24 m0.45", _wheel)
	for i: int in 6:
		var way := Vector3(sin(TAU * i / 6.0), cos(TAU * i / 6.0), 0)
		tube([way * 0.04, way * 0.4], 0.013, "#b9bcc0 r0.24 m0.45", _wheel)
		ball(0.028, way * 0.41, BRONZE, _wheel)
	_turned([Vector2(0.07, -0.03), Vector2(0.075, 0.02), Vector2(0.05, 0.05), Vector2(0, 0.055)], Vector3.ZERO, BRONZE, _wheel, 32)
	BarMesh.merge(_wheel)

	var face_at := MIDDLE + DIAL
	_dial_station = station("Turn the dial", "[A] [D]  Turn      [Shift]  Faster      [Esc]  Step back", Vector3(0.42, 0.42, 0.12), face_at, face_at + Vector3(0.0, 0.05, 0.62), face_at)
	_dial_station.name = "Dial"
	var wheel_at := MIDDLE + WHEEL
	_wheel_station = station("Spin the wheel", "", Vector3(0.8, 0.8, 0.14), wheel_at + Vector3(0, 0, 0.02), wheel_at + Vector3(-0.35, 0.75, 1.75), wheel_at + Vector3(-0.3, 0.42, 0))
	_wheel_station.name = "Wheel"
	_pull = handle("Try the door", Vector3(0.3, 0.9, 0.3), MIDDLE - HINGE + Vector3(1.2, 0, 0.25), func(_player: Player) -> void:
		if state == State.DRAWN:
			open()
		else:
			sound("doors_rattle", MIDDLE, -16.0, 0.6)
			Captions.say(self, "It is twenty-two tons of no."), _swing)


func _build_back(leaf: Node3D) -> void:
	var still := pivot(Vector3.ZERO, leaf)
	var frame := Vector2(1.5, 1.0)
	for side: float in [-1.0, 1.0]:
		box(Vector3(frame.x + 0.12, 0.07, 0.09), Vector3(0, side * frame.y / 2.0, -0.8), BRONZE, still)
		box(Vector3(0.07, frame.y, 0.09), Vector3(side * frame.x / 2.0, 0, -0.8), BRONZE, still)
	box(Vector3(frame.x, frame.y, 0.01), Vector3(0, 0, -0.763), "#23272a r0.4 m0.6", still)
	for i: int in 24:
		var angle := TAU * i / 24.0
		var stud := cylinder(0.028, 0.03, Vector3(sin(angle) * 1.17, cos(angle) * 1.17, -0.77), BRONZE, still)
		stud.rotation.x = PI / 2.0
	for i: int in 8: # Bars from the bolt ring to the case.
		var bar := box(Vector3(0.07, 0.3, 0.03), Vector3.ZERO, "#b9bcc0 r0.24 m0.45", still)
		bar.transform = _spoke(TAU * (i + 0.5) / 8.0, 1.0, -0.775)
	# The fence that falls into the gates, over the three wheels.
	box(Vector3(0.68, 0.03, 0.02), Vector3(-0.3, 0.27, -0.79), "#b9bcc0 r0.24 m0.45", still)
	for i: int in 3:
		cylinder(0.022, 0.05, Vector3(-0.56 + i * 0.27, 0.08, -0.79), STEEL, still).rotation.x = PI / 2.0
	BarMesh.merge(still)
	for i: int in 3:
		var wheel := pivot(Vector3(-0.56 + i * 0.27, 0.08, -0.785), leaf)
		wheel.rotation.y = PI
		_turned([Vector2(0.12, -0.012), Vector2(0.12, 0.012), Vector2(0.085, 0.012), Vector2(0.08, 0.004), Vector2(0.03, 0.004)], Vector3.ZERO, "hotel_brass", wheel, 40)
		box(Vector3(0.022, 0.03, 0.028), Vector3(0, 0.11, 0), "#101214 r0.8", wheel)
		BarMesh.merge(wheel)
		_wheels.append(wheel)
	# The time lock: three movements, so that two can stop.
	for i: int in 3:
		var clock := pivot(Vector3(0.3 + (i % 2) * 0.24, 0.24 - i * 0.24, -0.785), leaf)
		clock.rotation.y = PI
		var plate := cylinder(0.1, 0.02, Vector3.ZERO, "#efe7cf r0.5 g0.12", clock)
		plate.rotation.x = PI / 2.0
		for hour: int in 12:
			var mark := box(Vector3(0.005, 0.018, 0.002), Vector3(sin(TAU * hour / 12.0), cos(TAU * hour / 12.0), 0) * 0.082 + Vector3(0, 0, 0.011), "#1c1a18 r0.6", clock)
			mark.rotation.z = -TAU * hour / 12.0
		BarMesh.merge(clock)
		var hand := pivot(Vector3(0, 0, 0.014), clock)
		box(Vector3(0.007, 0.08, 0.002), Vector3(0, 0.03, 0), "#8f2f22 r0.5", hand)
		_hands.append(hand)
	box(Vector3(frame.x, frame.y, 0.008), Vector3(0, 0, -0.835), "#cfe0e0 r0.04 a0.12", leaf)
	var back := MIDDLE - HINGE + Vector3(0, 0, -0.84)
	_push = handle("Push the door shut", Vector3(0.7, 1.5, 0.12), back + Vector3(1.05, -0.3, 0), func(_player: Player) -> void: close(), _swing)
	_time_lock = handle("Wind the time lock", Vector3(0.62, 0.86, 0.1), back + Vector3(0.42, 0, 0), _wind, _swing)
	handle("Look at the lock", Vector3(0.86, 0.86, 0.1), back + Vector3(-0.32, 0, 0), func(_player: Player) -> void:
		Captions.say(self, "Three wheels, a notch in each. When the notches line up, the bar falls in."), _swing)
	_ticking = loop("loop_hotel_tick", back + Vector3(0.42, 0, 0), -14.0, 9.0, _swing)


func _wind(_player: Player) -> void:
	_wound = _wound % 9 + 1
	sound("vault_ratchet", to_local(_time_lock.global_position), -8.0, 1.5)
	Captions.say(self, "Wound for %d hours. It has kept no one in since 1929." % (_wound * 10))
	_show()


## A tread plate that bridges the door's lower lip once the door is open.
func _build_bridge() -> void:
	_bridge = pivot(Vector3.ZERO)
	var high := 0.17
	var plate := box(Vector3(1.25, 0.02, 1.35), Vector3(0, high - 0.01, -0.6), "basement_plate", _bridge)
	_bridge_shapes.append(_bridge_shape(plate.transform, Vector3(1.25, 0.02, 1.35)))
	for end: float in [-1.0, 1.0]:
		var run := 0.85
		var tilt := atan2(high, run)
		var slope := box(Vector3(1.25, 0.02, Vector2(high, run).length()), Vector3(0, high / 2.0 - 0.01, -0.6 + end * (0.675 + run / 2.0)), "basement_plate", _bridge)
		slope.rotation.x = end * tilt
		_bridge_shapes.append(_bridge_shape(slope.transform, Vector3(1.25, 0.02, Vector2(high, run).length())))


func _bridge_shape(at: Transform3D, size: Vector3) -> CollisionShape3D:
	var made := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	made.shape = shape
	made.transform = at
	add_child(made)
	return made
