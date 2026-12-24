class_name GymRingGerald
extends GymRingProp
## Gerald, the sparring dummy. He stands on a spring in the ring, takes punches
## and sends some back. He leans away before he swings, so he can be dodged.
## When somebody comes back to the room, he faces the door they left by.
##
## The origin is on the canvas under him. The boxer stands at +Z.

const SECONDS := 60.0
const EYE := Vector3(0, 1.62, 1.12)
const HEAD := Vector3(0, 1.6, 0.0)
const BODY := Vector3(0, 1.12, 0.0)
const WINDUP := 0.62
const SWING := 0.17
const RECOVER := 0.5
const AWAY_SECONDS := 12.0
const HINT := "[Space] or the mouse  Punch, hold for more      [A] [D]  Lean      [S]  Duck      [Esc]  Step away"

enum { WAITING, WINDING, SWINGING, RECOVERING }

## Where the boxing room's doors are, on the plan. He watches one of them.
@export var doors: Array[Vector3] = [Vector3(-7.9, 0, -7.4), Vector3(0.4, 0, -7.4)]

var given := 0
var taken := 0
var left := 0.0
var going := false
var doing := WAITING
var arm := 0 ## The arm he swings: 0 comes from the boxer's left.

var _turn: Node3D
var _sway: Node3D
var _twist: Node3D
var _head: Node3D
var _shoulders: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _lean := Vector2.ZERO
var _speed := Vector2.ZERO
var _nod := 0.0
var _nod_speed := 0.0
var _since := 0.0
var _until := 2.5
var _dodge := 0.0
var _duck := 0.0
var _jolt := Vector3.ZERO
var _gone := 0.0
var _last_door := 1
var _station: PropStation
var _fists: GymRingFists
var _eyes: VisibleOnScreenNotifier3D


func _ready() -> void:
	remember()
	_build()
	_station = station("Spar with Gerald", HINT, Vector3(0.62, 1.5, 0.5), Vector3(0, 1.15, 0), EYE, HEAD)
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_pressed)
	_eyes = VisibleOnScreenNotifier3D.new()
	_eyes.aabb = AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 1.9, 1))
	add_child(_eyes)
	var timer := Timer.new() # Only to know when the room is empty.
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_mind_the_door)
	add_child(timer)
	set_process(false)
	_pose()


func capture() -> Variant:
	return {"door": _last_door}


## Someone who comes back to the floor finds him looking at the door.
func restore(state: Variant) -> void:
	_last_door = clampi(int(state.get("door", 1)), 0, doors.size() - 1)
	_turn.rotation.y = facing(_last_door)


## The yaw at which he looks at a door.
func facing(door: int) -> float:
	var way := doors[door] - global_position
	return wrapf(atan2(way.x, way.z) - global_rotation.y, -PI, PI)


func is_busy() -> bool:
	return _station.in_use() or _lean.length() > 0.003 or _speed.length() > 0.02 or absf(_nod) > 0.004


## A punch from the front. Low ones land on the body.
func hit(hand: int, power: float, low := false) -> void:
	given += 1
	var side := 1.0 if hand == 0 else -1.0
	_speed += Vector2(side * 0.5, -1.1) * (0.5 + power * 1.6)
	_nod_speed -= (2.0 + power * 6.0) * (0.35 if low else 1.0)
	if power > 0.75:
		sound(S + "punch_big", BODY if low else HEAD, -2.0, 1.1)
	else:
		sound(S + "canvas" if low else S + "slap", BODY if low else HEAD, -4.0, randf_range(0.9, 1.1))
	if doing == WAITING and _until > 0.5: # He keeps count.
		_until = maxf(_until - randf_range(0.35, 0.9), 0.15)
	set_process(true)


func swing(with: int) -> void:
	arm = with
	doing = WINDING
	_since = 0.0
	sound(S + "rope", BODY, -5.0, 0.8)


## True if the boxer is out of the way of the arm now.
func is_dodged() -> bool:
	return _duck > 0.55 or (_dodge > 0.5 if arm == 0 else _dodge < -0.5)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_speed += (-_lean * 62.0 - _speed * 3.2) * delta
	_lean = (_lean + _speed * delta).limit_length(0.42)
	_nod_speed += (-_nod * 190.0 - _nod_speed * 7.0) * delta
	_nod = clampf(_nod + _nod_speed * delta, -0.6, 0.5)
	if _station.in_use():
		_box(delta)
	elif not is_busy():
		_lean = Vector2.ZERO
		_nod = 0.0
		doing = WAITING
		set_process(false)
	_pose()


func _box(delta: float) -> void:
	_since += delta
	if going:
		left -= delta
		if left <= 0.0:
			_ring_out()
	match doing:
		WAITING:
			_until -= delta
			if _until <= 0.0 and going:
				swing(randi() % 2)
		WINDING:
			if _since > WINDUP:
				doing = SWINGING
				_since = 0.0
				sound(S + "swing", HEAD, -3.0)
		SWINGING:
			if _since > SWING:
				doing = RECOVERING
				_since = 0.0
				if not is_dodged():
					_struck()
		RECOVERING:
			if _since > RECOVER:
				doing = WAITING
				_until = randf_range(1.2, 3.2) * (0.6 + 0.4 * left / SECONDS)
	var stick := _station.stick()
	_dodge = move_toward(_dodge, signf(stick.x) if absf(stick.x) > 0.3 else 0.0, delta * 6.0)
	_duck = move_toward(_duck, 1.0 if stick.y > 0.3 else 0.0, delta * 6.0)
	_jolt = _jolt.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
	var eye := EYE + Vector3(smoothstep(0.0, 1.0, absf(_dodge)) * signf(_dodge) * 0.4, -0.42 * smoothstep(0.0, 1.0, _duck), 0)
	var turn := Basis.looking_at(Vector3(0, 1.48 - _duck * 0.3, 0) - eye) * Basis.from_euler(Vector3(_jolt.x, _jolt.y, _jolt.z - _dodge * 0.13))
	_station.aim(global_transform * Transform3D(turn, eye + Vector3(0, 0, _jolt.length() * 0.35)))
	var goal := _twist.to_global(Vector3(0, 0.42, 0.24)) if _duck > 0.4 else _head.to_global(Vector3(0, 0.06, 0.2))
	_fists.target = _station.view.to_local(goal)


func _struck() -> void:
	taken += 1
	_jolt = Vector3(0.12, -0.3 if arm == 0 else 0.3, -0.32 if arm == 0 else 0.32)
	sound(S + "punch_1", HEAD + Vector3(0, 0, 0.8), 0.0, 1.15)


func _begin() -> void:
	_fists = GymRingFists.new()
	_fists.letters = false
	_station.view.add_child(_fists)
	_fists.landed.connect(func(hand: int, power: float) -> void: hit(hand, power, _duck > 0.4))
	given = 0
	taken = 0
	left = SECONDS
	going = true
	doing = WAITING
	_until = 3.0
	_dodge = 0.0
	_duck = 0.0
	sound(S + "bell", Vector3(1.5, 0.6, 2.8), -2.0)
	GymClub.tell(self, &"bell")
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_turn, "rotation:y", 0.0, 0.7 if absf(_turn.rotation.y) > 0.1 else 0.01)
	if absf(_turn.rotation.y) > 0.1:
		sound(S + "rope", BODY, -6.0, 0.7)
	_station.say_hint(HINT)
	set_process(true)


func _finish() -> void:
	_fists.queue_free()
	_fists = null
	if going and given > 0:
		_tally()
	going = false
	doing = WAITING


func _ring_out() -> void:
	sound(S + "bell", Vector3(1.5, 0.6, 2.8), -2.0)
	_tally()
	going = false
	doing = WAITING
	left = 0.0
	_station.say_hint("The round is over      [W]  Another      [Esc]  Step away")


func _tally() -> void:
	fact("gym_ring_gerald")
	Facts.put("gym.gerald", [given, taken])
	GymClub.tell(self, &"sparred", {"given": given, "taken": taken})
	var words_now := "You %d. Gerald %d." % [given, taken]
	if taken == 0 and given > 20:
		words_now += " He will want a rematch."
	elif taken > given:
		words_now += " He is not even breathing hard."
	tell(words_now, 4.0)


func _pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"forward") and not going:
		_finish_round_and_begin()
	else:
		_fists.take(event)


func _finish_round_and_begin() -> void:
	_fists.queue_free()
	_begin()


## He turns only when nobody is in the room, and nobody can see him.
func _mind_the_door() -> void:
	var who := player()
	if who == null or _station.in_use():
		return
	var inside := how_far() < 7.0 and who.global_position.x < 0.5 and who.global_position.z < -5.0
	if inside:
		_gone = 0.0
		for i: int in doors.size():
			if who.global_position.distance_to(doors[i]) < who.global_position.distance_to(doors[_last_door]):
				_last_door = i
		return
	_gone += 1.0
	if _gone > AWAY_SECONDS and not _eyes.is_on_screen():
		_turn.rotation.y = facing(_last_door)


func _pose() -> void:
	if _lean.length() > 0.0005:
		_sway.basis = Basis(Vector3(-_lean.y, 0, _lean.x).normalized(), _lean.length()).inverse()
	else:
		_sway.basis = Basis.IDENTITY
	_head.rotation.x = _nod
	var side := -1.0 if arm == 0 else 1.0
	var pull := 0.0
	var reach := 0.0
	match doing:
		WINDING:
			pull = smoothstep(0.0, 1.0, _since / WINDUP)
		SWINGING:
			reach = clampf(_since / SWING, 0.0, 1.0)
			pull = 1.0 - reach
		RECOVERING:
			reach = 1.0 - smoothstep(0.0, 1.0, _since / RECOVER)
	_twist.rotation.y = side * (0.7 * pull - 0.75 * reach)
	for i: int in 2:
		var mine := -1.0 if i == 0 else 1.0
		var active := i == arm
		# Upper arm down and out, forearm up in guard.
		var upper := Vector3(-0.55, 0, mine * 0.3)
		var fore := Vector3(-1.95, 0, -mine * 0.12)
		if active:
			upper = upper.lerp(Vector3(-0.35, 0, mine * 1.15), pull).lerp(Vector3(-1.5, mine * -0.25, mine * 0.45), reach)
			fore = fore.lerp(Vector3(-1.5, 0, mine * 0.2), pull).lerp(Vector3(-0.35, 0, -mine * 0.35), reach)
		_shoulders[i].rotation = upper
		_elbows[i].rotation = fore


func _build() -> void:
	var canvas := "#e6dcc4 r0.92"
	var ink := "#1c2b4a r0.6"
	lathe([Vector2(0, 0), Vector2(0.33, 0), Vector2(0.34, 0.02), Vector2(0.33, 0.07), Vector2(0.24, 0.13), Vector2(0.12, 0.16), Vector2(0, 0.16)], Vector3.ZERO, ink)
	lathe([Vector2(0.336, 0), Vector2(0.342, 0.01), Vector2(0.336, 0.02)], Vector3(0, 0.035, 0), "#e4572e r0.5")
	var coil: Array[Vector3] = []
	for i: int in 73:
		var angle := TAU * i / 12.0
		coil.append(Vector3(cos(angle) * 0.066, 0.15 + 0.34 * i / 72.0, sin(angle) * 0.066))
	tube(coil, 0.012, "chrome")
	_turn = pivot(Vector3(0, 0.3, 0))
	_sway = pivot(Vector3.ZERO, _turn)
	cylinder(0.045, 0.44, Vector3(0, 0.27, 0), "chrome", _sway)
	_twist = pivot(Vector3(0, 0.38, 0), _sway)
	# Trunks, a belt, and a chest of stitched canvas.
	var chest := Shapes.lathe(PackedVector2Array([Vector2(0.13, 0.0), Vector2(0.165, 0.03), Vector2(0.17, 0.1), Vector2(0.185, 0.24), Vector2(0.215, 0.38), Vector2(0.21, 0.46), Vector2(0.15, 0.53), Vector2(0.06, 0.56), Vector2(0, 0.56)]), Blocks.material(canvas), 28, Vector2(1.0, 0.74))
	var trunks := Shapes.lathe(PackedVector2Array([Vector2(0, -0.17), Vector2(0.185, -0.17), Vector2(0.19, -0.15), Vector2(0.178, 0.02), Vector2(0.172, 0.05)]), Blocks.material("#e4572e r0.55"), 28, Vector2(1.0, 0.78))
	var belt := Shapes.lathe(PackedVector2Array([Vector2(0.172, 0.0), Vector2(0.18, 0.004), Vector2(0.18, 0.05), Vector2(0.172, 0.054)]), Blocks.material("#f1ece0 r0.6"), 28, Vector2(1.0, 0.78))
	var neck := Blocks.cylinder_mesh(Vector3(0.11, 0.12, 0.11), canvas)
	part(joined([[chest, Vector3.ZERO], [trunks, Vector3.ZERO], [belt, Vector3(0, 0.03, 0)], [neck, Vector3(0, 0.59, 0)]]), Vector3.ZERO, _twist)
	words("GERALD", 0.062, Vector3(0, -0.06, 0.153), Color("f1ece0"), "round", _twist)
	for y: float in [0.16, 0.2, 0.24, 0.28, 0.32, 0.36]: # Laced up the front, as a bag is.
		var wide := 0.026
		tube([Vector3(-wide, y, 0.128 + (y - 0.16) * 0.12), Vector3(0, y + 0.012, 0.139 + (y - 0.16) * 0.12), Vector3(wide, y, 0.128 + (y - 0.16) * 0.12)], 0.0032, ink, _twist)
	_head = pivot(Vector3(0, 0.62, 0.0), _twist)
	var skull := Shapes.sphere(Vector3(0.23, 0.27, 0.245), Blocks.material(canvas), 28)
	var guard := Shapes.sphere(Vector3(0.262, 0.23, 0.262), Blocks.material("#1c2b4a r0.45"), 28)
	var ears: Array[Array] = [[skull, Vector3(0, 0.12, 0)], [guard, Vector3(0, 0.172, -0.026)]]
	for side: float in [-1.0, 1.0]:
		ears.append([Shapes.sphere(Vector3(0.05, 0.12, 0.11), Blocks.material("#1c2b4a r0.45"), 14), Vector3(side * 0.112, 0.1, -0.005)])
	part(joined(ears), Vector3.ZERO, _head)
	# Two eyes nearly shut and a straight mouth, in thread.
	for eye: float in [-0.045, 0.045]:
		box(Vector3(0.04, 0.007, 0.006), Vector3(eye, 0.128, 0.112), ink, _head).rotation.y = eye * 7.0
	box(Vector3(0.056, 0.006, 0.006), Vector3(0, 0.066, 0.1125), ink, _head)
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var shoulder := pivot(Vector3(side * 0.225, 0.43, 0), _twist)
		ball(0.068, Vector3.ZERO, canvas, shoulder)
		lathe([Vector2(0, -0.26), Vector2(0.044, -0.25), Vector2(0.052, -0.12), Vector2(0.056, 0)], Vector3.ZERO, canvas, shoulder)
		var elbow := pivot(Vector3(0, -0.27, 0), shoulder)
		ball(0.047, Vector3.ZERO, "chrome", elbow)
		lathe([Vector2(0.042, -0.2), Vector2(0.047, -0.1), Vector2(0.04, 0)], Vector3.ZERO, canvas, elbow)
		var leather := Blocks.material("#e4572e r0.34")
		part(joined([[Shapes.sphere(Vector3(0.145, 0.17, 0.14), leather, 20), Vector3(0, -0.3, 0)],
				[Shapes.sphere(Vector3(0.055, 0.12, 0.05), leather, 12), Vector3(-side * 0.066, -0.275, 0.02)],
				[Shapes.lathe(PackedVector2Array([Vector2(0.056, 0), Vector2(0.06, 0.02), Vector2(0.056, 0.07), Vector2(0.05, 0.075)]), leather, 18), Vector3(0, -0.24, 0)],
				[Shapes.lathe(PackedVector2Array([Vector2(0.058, 0), Vector2(0.061, 0.004), Vector2(0.061, 0.026), Vector2(0.056, 0.03)]), Blocks.material("#f1ece0 r0.7"), 18), Vector3(0, -0.2, 0)]]),
				Vector3.ZERO, elbow)
		_shoulders.append(shoulder)
		_elbows.append(elbow)
