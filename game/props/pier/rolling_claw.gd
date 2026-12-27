class_name PierRollingClaw
extends PierRollingGame
## The Dredger, a claw machine. The claw hangs on a cable from a carriage and
## swings when it moves. It holds a toy well only if it came down on its middle,
## and lets a badly held one slip on the way to the chute.

enum Phase { MOVE, DROP, CLOSE, RISE, CARRY, OPEN, REST }

const LAYER := 1 << 9 # The toys have a physics layer to themselves.
const SIDE := 0.4 # Half the inside of the case.
const FLOOR := 0.93
const TOP := 1.66 # Where the claw hangs.
const HOME := Vector2(-0.27, 0.27) # Over the chute, in the front corner.
const MOUTH := -0.14 # The chute's edges: everything left of this and in front of -MOUTH.
const REACH := 0.09 # From the claw's hub to the tips of its fingers.
const GRIP := 0.075 # Farther than this from a toy's middle, it closes on nothing.
const FIRM := 0.042 # Nearer than this, it never slips.
const COUNT := 14
const HINT := "[A] [D] [W] [S]  Joystick     [Click] or [Space]  Drop the claw when the circle closes"
const RING := preload("res://game/props/pier/throwing_ring.gdshader")
const RING_SIZE := 0.26 # Of the square it is drawn on.

class Toy:
	var body: RigidBody3D
	var kind := ""

var toys: Array[Toy] = []
var tray: Array[String] = []
var phase := Phase.MOVE
var at := HOME
var held: Toy

var _speed := Vector2.ZERO
var _swing := Vector2.ZERO
var _swing_speed := Vector2.ZERO
var _height := TOP
var _low := FLOOR
var _open := 1.0
var _clock := 0.0
var _slip_at := 9.0 # Share of the way home at which a badly held toy falls.
var _from := HOME
var _offset := Transform3D.IDENTITY
var _won_now := 0
var _why := "" # What went wrong with this try.
var _mark: MeshInstance3D # Where the claw would come down.
var _awake := 0.0
var _bridge: Node3D
var _carriage: Node3D
var _cable: Node3D
var _claw: Node3D
var _fingers: Array[MeshInstance3D] = []
var _stick: Node3D
var _flap: Node3D
var _take: Interactable
var _in_tray: MeshInstance3D
var _motor: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_make_case()
	_make_claw()
	for i: int in COUNT:
		_add_toy(PierRollingToys.SOFT[i % PierRollingToys.SOFT.size()], i)
	picture("dredger", Vector2(0.86, 0.24), Vector3(0, 1.93, 0.452))
	picture("seabed", Vector2(0.84, 0.74), Vector3(0, 1.3, -0.425))
	add_voice(Vector3(0.2, 2.1, 0.2))
	_motor = loop("loop_pier_rolling_claw", Vector3(0, 1.75, 0), -13.0, 8.0)
	open_desk("Work the claw", Vector3(0.95, 0.95, 0.5), Vector3(0, 1.3, 0.26))
	desk.hint = HINT
	desk.began.connect(_begin)
	desk.finished.connect(_stop)
	desk.pressed.connect(func(event: InputEvent) -> void:
		if is_press(event) and phase == Phase.MOVE:
			drop())
	_make_mark()
	_place()
	_wake(5.0)


func capture() -> Dictionary:
	return {"best": best, "tray": tray}


func restore(state: Dictionary) -> void:
	super(state)
	tray.assign(state.get("tray", []))
	_show_tray()


func _begin() -> void:
	look_from(Vector3(0, 1.62, 1.12), Vector3(0, 1.24, 0.0), 3.0, true)
	desk.field_of_view = 52.0
	if phase == Phase.REST:
		phase = Phase.MOVE
	_wake(3.0)


## Left halfway, the claw finishes what it was doing by itself.
func _stop() -> void:
	_motor.stop()
	_mark.hide()


func drop() -> void:
	phase = Phase.DROP
	_clock = 0.0
	_won_now = 0
	_why = ""
	_low = _depth_here()
	_wake(4.0)
	sound("pier_rolling_ratchet", _claw.position, -7.0)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_clock += delta
	var wish := Vector2.ZERO
	if phase == Phase.MOVE and desk.in_use():
		wish = desk.stick()
	_stick.rotation = _stick.rotation.lerp(Vector3(wish.y, 0, -wish.x) * 0.35, 1.0 - exp(-14.0 * delta))
	match phase:
		Phase.MOVE:
			_drive(wish * 0.3, delta)
		Phase.DROP:
			_drive(Vector2.ZERO, delta)
			_height = move_toward(_height, _low, delta * 0.42)
			if _height == _low:
				_next(Phase.CLOSE)
				sound("pier_rolling_clank", _claw.position, -8.0)
		Phase.CLOSE:
			_open = move_toward(_open, 0.32 if _nearest() != null else 0.0, delta * 2.2)
			if _clock > 0.55:
				_grab()
				_next(Phase.RISE)
				sound("pier_rolling_ratchet", _claw.position, -7.0, 1.15)
		Phase.RISE:
			_height = move_toward(_height, TOP, delta * 0.36)
			if _height == TOP:
				_from = at
				_next(Phase.CARRY)
		Phase.CARRY:
			var way := HOME - at
			_drive(way.normalized() * minf(0.3, way.length() * 5.0), delta)
			var gone := 1.0 - way.length() / maxf(_from.distance_to(HOME), 0.01)
			if held != null and gone > _slip_at:
				_open = 0.55
				_release()
				_why = "The claw held the toy off its middle, and it slipped."
				sound("pier_rolling_creak", _claw.position, -6.0)
			if way.length() < 0.012 and _speed.length() < 0.05:
				_next(Phase.OPEN)
		Phase.OPEN:
			_open = move_toward(_open, 1.0, delta * 3.0)
			if _open > 0.55 and held != null:
				_release()
			if _clock > 1.5:
				_end_try()
	_hang(delta)
	_place()
	_show_mark(delta)
	_watch_toys(delta)
	move_camera(delta)
	if not desk.in_use() and phase in [Phase.MOVE, Phase.REST] and _awake <= 0.0 and _swing.length() < 0.004:
		set_process(false)


func _next(to: Phase) -> void:
	phase = to
	_clock = 0.0


func _end_try() -> void:
	phase = Phase.MOVE
	if not desk.in_use():
		return
	if _won_now > 0:
		return # Said when it came down the chute.
	Pier.pay(self, "claw", 1)
	desk.say_hint("%s     %s" % [_why if not _why.is_empty() else "The toy missed the chute.", HINT])


## The carriage takes a moment to get going and to stop.
func _drive(wanted: Vector2, delta: float) -> void:
	var before := _speed
	_speed = _speed.move_toward(wanted, delta * 1.1)
	at += _speed * delta
	var edge := SIDE - 0.09
	var inside := at.clamp(Vector2.ONE * -edge, Vector2.ONE * edge)
	if inside != at:
		_speed *= 0.2
		at = inside
	_swing_speed -= (_speed - before) * 1.5
	var runs := _speed.length() > 0.02
	if runs and not _motor.playing and desk.in_use():
		_motor.play()
	elif not runs and _motor.playing:
		_motor.stop()


func _hang(delta: float) -> void:
	var long := 1.75 - _height + 0.12
	_swing_speed += (-_swing * 9.8 / long - _swing_speed * 1.4) * delta
	_swing += _swing_speed * delta
	if phase in [Phase.DROP, Phase.CLOSE] and _height < _low + 0.1: # Steadied by the pile.
		_swing *= exp(-9.0 * delta)
	_swing = _swing.limit_length(0.35)


func _place() -> void:
	_bridge.position = Vector3(0, 1.785, at.y)
	_carriage.position = Vector3(at.x, 1.78, at.y)
	var tilt := Basis(Vector3.RIGHT, -_swing.y) * Basis(Vector3.BACK, _swing.x)
	var long := 1.75 - _height
	_cable.transform = Transform3D(tilt * Basis.from_scale(Vector3(1, long, 1)), Vector3(at.x, 1.75, at.y))
	_claw.transform = Transform3D(tilt, Vector3(at.x, 1.75, at.y) + tilt * Vector3.DOWN * long)
	for i: int in 3:
		_fingers[i].basis = Basis(Vector3.UP, TAU * i / 3.0) * Basis(Vector3.RIGHT, -0.62 * _open)
	if held != null:
		held.body.global_transform = global_transform * _claw.transform * _offset


## The hub's height when the fingers are round whatever lies below, or on the floor.
func _depth_here() -> float:
	var under := _nearest()
	if under == null:
		return FLOOR + REACH + 0.015
	return maxf(to_local(under.body.global_position).y + 0.045, FLOOR + REACH + 0.005)


## The toy whose middle is nearest straight below the claw. Once the claw is down,
## only toys at its own height count, unless `at_any_height`.
func _nearest(at_any_height := false) -> Toy:
	var best_toy: Toy = null
	var least := GRIP
	for toy: Toy in toys:
		var place := to_local(toy.body.global_position)
		var away := Vector2(place.x, place.z).distance_to(at)
		if not at_any_height and phase != Phase.DROP and absf(place.y - (_height - 0.045)) > 0.07:
			continue
		away -= (place.y - FLOOR) * 0.12 # The top one of two.
		if away < least:
			least = away
			best_toy = toy
	return best_toy


func _grab() -> void:
	held = _nearest()
	if held == null:
		_why = "The claw closed on nothing."
		return
	var place := to_local(held.body.global_position)
	var away := Vector2(place.x, place.z).distance_to(at)
	held.body.freeze = true
	_offset = (global_transform * _claw.transform).affine_inverse() * held.body.global_transform
	_offset.origin = _offset.origin.lerp(Vector3(0, -0.055, 0), 0.75)
	_slip_at = 9.0 if away < FIRM else lerpf(0.75, 0.05, (away - FIRM) / (GRIP - FIRM)) + randf_range(-0.05, 0.05)
	_wake(4.0)
	sound("pier_rolling_soft", _claw.position, -8.0)


func _make_mark() -> void:
	var ink := ShaderMaterial.new()
	ink.shader = RING
	ink.render_priority = 10
	var square := QuadMesh.new()
	square.size = Vector2.ONE * RING_SIZE
	square.orientation = PlaneMesh.FACE_Y
	square.material = ink
	_mark = part(square, Vector3.ZERO)
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.hide()


## A circle on whatever lies straight below, since depth is hard to judge through
## the glass. It closes as the claw comes over the middle of a toy.
func _show_mark(delta: float) -> void:
	var seen := desk.in_use() and phase in [Phase.MOVE, Phase.DROP]
	if not seen:
		_mark.hide()
		return
	var height := FLOOR + 0.01
	var off := 1.0 # Of the farthest it can still take hold.
	var under := _nearest(true)
	if under != null:
		var place := to_local(under.body.global_position)
		height = place.y + 0.05
		off = clampf(Vector2(place.x, place.z).distance_to(at) / GRIP, 0.0, 1.0)
	if _mark.visible:
		height = lerpf(_mark.position.y, height, 1.0 - exp(-14.0 * delta))
	_mark.position = Vector3(at.x, height, at.y)
	var ink := (_mark.mesh as QuadMesh).material as ShaderMaterial
	ink.set_shader_parameter(&"radius", lerpf(0.12, 0.72, off))
	ink.set_shader_parameter(&"strength", 0.9 if off < FIRM / GRIP else 0.5)
	_mark.show()


func _release() -> void:
	var toy := held
	held = null
	toy.body.freeze = false
	toy.body.sleeping = false
	toy.body.linear_velocity = global_basis * Vector3(_speed.x, -0.1, _speed.y)
	toy.body.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
	_wake(4.0)


## Lets the toys move for some seconds. Otherwise they stand still for free.
func _wake(seconds: float) -> void:
	if _awake <= 0.0:
		for toy: Toy in toys:
			if toy != held:
				toy.body.freeze = false
	_awake = maxf(_awake, seconds)
	set_process(true)


func _watch_toys(delta: float) -> void:
	if _awake <= 0.0:
		return
	_awake -= delta
	for toy: Toy in toys.duplicate() as Array[Toy]:
		var place := to_local(toy.body.global_position)
		if place.y < 0.72:
			if place.x < MOUTH + 0.02 and place.z > -MOUTH - 0.02:
				_win(toy)
			else: # Squeezed out of the case. Back on the pile.
				toy.body.position = Vector3(0.1, 1.3, -0.1)
				toy.body.linear_velocity = Vector3.ZERO
	if _awake <= 0.0:
		for toy: Toy in toys:
			toy.body.freeze = true


func _win(toy: Toy) -> void:
	toys.erase(toy)
	toy.body.queue_free()
	tray.append(toy.kind)
	_won_now += 1
	_show_tray()
	sound("pier_rolling_chute", _flap.position, -4.0)
	var swing := create_tween()
	swing.tween_property(_flap, "rotation:x", -0.8, 0.12)
	swing.tween_property(_flap, "rotation:x", 0.0, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if desk.in_use():
		var words := pay_out("claw", best + 1, 4) # Counts every toy ever won here.
		desk.say_hint("%s! It is in the tray.     [Click]  Go on     [Esc]  Leave" % PierRollingToys.TITLES[toy.kind])
		if not words.is_empty() and best == 1:
			say("claw_win")
	if toys.size() < 7: # Wendell always left it full.
		for i: int in 5:
			_add_toy(PierRollingToys.SOFT.pick_random(), i)


func _show_tray() -> void:
	_in_tray.visible = not tray.is_empty()
	_take.enabled = not tray.is_empty()
	if not tray.is_empty():
		_in_tray.mesh = PierRollingToys.mesh(tray[0])
		_take.prompt = "Take the " + PierRollingToys.TITLES[tray[0]].to_lower()


func _take_toy(player: Player) -> void:
	if tray.is_empty():
		return
	Hands.of(player).take(PierRollingPrize.new(tray.pop_front()))
	sound("pier_rolling_soft", _flap.position, -6.0)
	_show_tray()


func _add_toy(kind: String, i: int) -> void:
	var toy := Toy.new()
	toy.kind = kind
	toy.body = RigidBody3D.new()
	toy.body.collision_layer = LAYER
	toy.body.collision_mask = LAYER
	toy.body.mass = 0.12
	toy.body.angular_damp = 3.5
	toy.body.linear_damp = 0.6
	toy.body.physics_material_override = BowlingPlay.surface(0.9, 0.05)
	toy.body.freeze = true
	var shape := CollisionShape3D.new()
	var round := SphereShape3D.new()
	round.radius = 0.052
	shape.shape = round
	toy.body.add_child(shape)
	var ends := CollisionShape3D.new()
	var long := CapsuleShape3D.new()
	long.radius = 0.038
	long.height = 0.13
	ends.shape = long
	if kind == "whale":
		ends.rotation.x = PI / 2.0
	toy.body.add_child(ends)
	# The bodies turn about their middle, and the toys stand on their origin.
	part(PierRollingToys.mesh(kind), Vector3(0, -0.062 if kind != "whale" else -0.045, 0), toy.body)
	add_child(toy.body)
	# In a loose heap, away from the chute.
	var column := i % 9
	var place := Vector3(-0.24 + 0.24 * (column % 3), 1.0 + 0.15 * (i / 9), -0.26 + 0.24 * (column / 3))
	if place.x < MOUTH + 0.08 and place.z > -MOUTH - 0.08:
		place = Vector3(0.12, 1.16, 0.0)
	toy.body.position = place + Vector3(randf_range(-0.02, 0.02), 0, randf_range(-0.02, 0.02))
	toy.body.rotation = Vector3(randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.5, 0.5))
	toys.append(toy)


## Walls only the toys feel.
func _make_case() -> void:
	var walls := StaticBody3D.new()
	walls.collision_layer = LAYER
	walls.collision_mask = 0
	add_child(walls)
	var wide := SIDE * 2.0
	for side: float in [-1.0, 1.0]:
		Blocks.add_shape(walls, "X", Vector3(0.1, 2.0, wide + 0.2), Vector3((SIDE + 0.05) * side, 1.2, 0))
		Blocks.add_shape(walls, "Z", Vector3(wide + 0.2, 2.0, 0.1), Vector3(0, 1.2, (SIDE + 0.05) * side))
	Blocks.add_shape(walls, "Right", Vector3(SIDE - MOUTH, 0.1, wide), Vector3((SIDE + MOUTH) / 2.0, FLOOR - 0.05, 0))
	Blocks.add_shape(walls, "Behind", Vector3(MOUTH + SIDE, 0.1, SIDE - MOUTH), Vector3((MOUTH - SIDE) / 2.0, FLOOR - 0.05, (-SIDE - MOUTH) / 2.0))
	# The clear fence round the chute.
	Blocks.add_shape(walls, "FenceRight", Vector3(0.012, 0.34, SIDE + MOUTH), Vector3(MOUTH, FLOOR - 0.03, (SIDE - MOUTH) / 2.0))
	Blocks.add_shape(walls, "FenceBehind", Vector3(MOUTH + SIDE, 0.34, 0.012), Vector3((MOUTH - SIDE) / 2.0, FLOOR - 0.03, -MOUTH))
	_flap = pivot(Vector3(-0.27, 0.62, 0.462))
	part(PierRollingMold.new().box(Vector3(0.23, 0.17, 0.008), Vector3(0, -0.085, 0), "#8a857a r0.4 m0.7").box(Vector3(0.12, 0.022, 0.004), Vector3(0, -0.12, 0.006), "#a8503f r0.6").mesh(), Vector3.ZERO, _flap)
	_in_tray = part(null, Vector3(-0.27, 0.5, 0.53))
	_in_tray.rotation.y = 0.3
	_take = handle("Take the toy", Vector3(0.3, 0.3, 0.24), Vector3(-0.27, 0.52, 0.56), _take_toy)
	_show_tray()


func _make_claw() -> void:
	const RUST := "#7a4a30 r0.85 m0.35"
	const STEEL := "#8f8a7e r0.45 m0.8"
	_bridge = pivot(Vector3.ZERO)
	part(PierRollingMold.new().rod(0.007, 0.82, Vector3(0.41, 0, 0.03), STEEL, Vector3(0, 0, 90)).rod(0.007, 0.82, Vector3(0.41, 0, -0.03), STEEL, Vector3(0, 0, 90))
			.box(Vector3(0.03, 0.035, 0.1), Vector3(-0.395, 0, 0), RUST).box(Vector3(0.03, 0.035, 0.1), Vector3(0.395, 0, 0), RUST).mesh(), Vector3.ZERO, _bridge)
	_carriage = pivot(Vector3.ZERO)
	part(PierRollingMold.new().box(Vector3(0.1, 0.045, 0.1), Vector3(0, 0.012, 0), "#4b7f79 r0.7").rod(0.026, 0.05, Vector3(0.025, 0.05, 0), STEEL, Vector3(0, 0, 90)).rod(0.016, 0.03, Vector3(0, -0.03, 0), STEEL).mesh(), Vector3.ZERO, _carriage)
	_cable = pivot(Vector3.ZERO)
	part(PierRollingMold.new().rod(0.0028, 1.0, Vector3(0, -1.0, 0), "#2c2a28 r0.6 m0.5", Vector3.ZERO, 6).mesh(), Vector3.ZERO, _cable)
	_claw = pivot(Vector3.ZERO)
	part(PierRollingMold.new().lathe([Vector2(0, -0.012), Vector2(0.026, -0.008), Vector2(0.031, 0.004), Vector2(0.024, 0.03), Vector2(0.011, 0.04), Vector2(0.01, 0.055), Vector2(0, 0.056)], Vector3.ZERO, RUST)
			.ring(0.031, 0.003, Vector3(0, 0.006, 0), STEEL).mesh(), Vector3.ZERO, _claw)
	var finger := PierRollingMold.new()
	finger.tube([Vector3(0, 0, 0.024), Vector3(0, -0.012, 0.052), Vector3(0, -0.038, 0.066), Vector3(0, -0.066, 0.055), Vector3(0, -0.086, 0.026)], 0.0055, RUST, 7)
	finger.box(Vector3(0.022, 0.034, 0.004), Vector3(0, -0.083, 0.033), RUST, Vector3(38, 0, 0), 0.0015)
	finger.rod(0.007, 0.02, Vector3(0, -0.01, 0.026), STEEL, Vector3(0, 0, 90), 9)
	var shape := finger.mesh()
	for i: int in 3:
		_fingers.append(part(shape, Vector3.ZERO, _claw))
	_stick = pivot(Vector3(-0.16, 0.84, 0.54))
	part(PierRollingMold.new().rod(0.007, 0.1, Vector3(0, 0, 0), STEEL).ball(Vector3.ONE * 0.036, Vector3(0, 0.112, 0), "#a03b2c r0.25").mesh(), Vector3.ZERO, _stick)
