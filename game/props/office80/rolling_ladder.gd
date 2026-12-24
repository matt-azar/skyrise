extends Prop
## A library ladder on a rail. Push a side of it and it rolls along; climb it to
## see over the shelves. The rail runs along X, against the shelf behind (-Z).

const OAK := "office80_oak"
const STEEL := "#4a4c48 r0.4 m0.7"
const RISE := 0.29
const PUSH := 1.15
const FOOT := 0.56 # How far out from the rail it stands.

@export var length := 6.0
## Where the ladder starts along the rail, from the middle.
@export var start := 0.0
@export var ceiling := 3.2

var slide := 0.0
var rung := 0

var _mover: Node3D
var _station: PropStation
var _speed := 0.0
var _roll: AudioStreamPlayer3D
var _look := Vector2.ZERO
var _height := 0.0
var _player: Player


func _ready() -> void:
	remember()
	tube([Vector3(-length / 2.0, 2.28, 0.05), Vector3(length / 2.0, 2.28, 0.05)], 0.014, STEEL)
	var brackets := maxi(ceili(length / 1.5), 1)
	for i: int in brackets + 1:
		var x := lerpf(-length / 2.0 + 0.04, length / 2.0 - 0.04, float(i) / brackets)
		box(Vector3(0.03, 0.05, 0.05), Vector3(x, 2.28, 0.02), STEEL)
	Office80Goods.join(self)
	_mover = pivot(Vector3(start, 0, 0))
	var parts := pivot(Vector3.ZERO, _mover)
	var low := Vector3(0, 0.06, FOOT)
	var high := Vector3(0, 2.36, 0.09)
	var lean := atan2(low.z - high.z, high.y - low.y)
	for side: float in [-1.0, 1.0]:
		var stile := rounded(Vector3(0.028, low.distance_to(high), 0.075), 0.008, (low + high) / 2.0 + Vector3(side * 0.225, 0, 0), OAK, parts)
		stile.rotation.x = -lean
		var hook: Array[Vector3] = []
		for i: int in 7:
			var turn := PI * i / 6.0
			hook.append(Vector3(side * 0.225, 2.29 + sin(turn) * 0.045, 0.05 + cos(turn) * 0.045))
		tube(hook, 0.008, STEEL, parts)
		var wheel := cylinder(0.05, 0.022, Vector3(side * 0.256, 0.05, FOOT), "#23211f r0.7", parts)
		wheel.rotation.z = PI / 2.0
		var hub := cylinder(0.02, 0.026, Vector3(side * 0.256, 0.05, FOOT), STEEL, parts)
		hub.rotation.z = PI / 2.0
	for i: int in 7:
		var part_way := (i + 1) * RISE / (high.y - low.y)
		var at := low.lerp(high, part_way)
		rounded(Vector3(0.43, 0.024, 0.11), 0.006, at, OAK, parts)
		box(Vector3(0.4, 0.004, 0.02), at + Vector3(0, 0.0125, 0.035), "#2b2926 r0.95", parts)
	Office80Goods.join(parts)
	var body := StaticBody3D.new()
	_mover.add_child(body)
	Blocks.add_shape(body, "Shape", Vector3(0.5, 2.3, 0.1), Vector3.ZERO)
	(body.get_child(0) as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, -lean), (low + high) / 2.0)
	for side: float in [-1.0, 1.0]:
		var push := handle("Push the ladder", Vector3(0.13, 2.2, 0.16), Vector3.ZERO, func(_by: Player) -> void: push_from(side), _mover)
		push.transform = Transform3D(Basis(Vector3.RIGHT, -lean), (low + high) / 2.0 + Vector3(side * 0.235, 0, 0))
	_station = PropStation.new()
	_station.prompt = "Climb"
	_mover.add_child(_station)
	Blocks.add_shape(_station, "Shape", Vector3(0.33, 2.2, 0.16), Vector3.ZERO)
	_station.transform = Transform3D(Basis(Vector3.RIGHT, -lean), (low + high) / 2.0)
	_station.view = Marker3D.new()
	_mover.add_child(_station.view)
	_station.began.connect(_climb_on)
	_station.pressed.connect(_key)
	_roll = loop("loop_office80_carriage_roll", Vector3(0, 0.05, FOOT), -10.0, 14.0, _mover)
	_roll.pitch_scale = 1.35
	slide = start
	set_physics_process(false)
	set_process(false)


func capture() -> Variant:
	return slide


func restore(state: Variant) -> void:
	slide = float(state)
	_mover.position.x = slide


## Pushing one side sends it the other way.
func push_from(side: float) -> void:
	if _station.player != null:
		return
	_speed = -side * 1.9
	_player = get_tree().get_first_node_in_group(&"player") as Player
	_roll.play()
	set_physics_process(true)


## How far it may roll before it would touch the player or the end of the rail.
func allowed(step: float, who: Vector3) -> float:
	var end := length / 2.0 - 0.3
	var next := clampf(slide + step, -end, end)
	if who.z > -0.4 and who.z < FOOT + Player.RADIUS + 0.06 and absf(who.y) < 2.2:
		var reach := 0.29 + Player.RADIUS
		var before := who.x - slide
		var after := who.x - next
		if absf(after) < reach and absf(after) < absf(before) or signf(before) != signf(after):
			return 0.0
	return next - slide


func _physics_process(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * (1.9 * 1.9) / (2.0 * PUSH))
	var step := allowed(_speed * delta, to_local(_player.global_position) if _player != null else Vector3(0, 0, 99))
	slide += step
	_mover.position.x = slide
	if step == 0.0:
		if absf(_speed) > 0.3:
			sound("office80_carriage_stop", _mover.position, -14.0, 1.4)
		_speed = 0.0
		_roll.stop()
		set_physics_process(false)


func top_rung() -> int:
	return clampi(floori((ceiling - 0.22 - 1.67) / RISE), 0, 4)


func _climb_on() -> void:
	rung = 0
	_height = 0.0
	_look = Vector2.ZERO
	_climb(1)
	_place_view(0.0)
	_station.say_hint("[W] [S]  Climb      Look around")
	set_process(true)


func _climb(step: int) -> void:
	if rung + step < 0 or rung + step > top_rung():
		return
	rung += step
	_station.say_hint("[W] [S]  Climb      Look around")
	sound("office80_ladder_step", _mover.position + Vector3(0, rung * RISE, 0.3), -10.0, randf_range(0.92, 1.08))


func _key(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_turn(-(event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity)
	elif event.is_action_pressed(&"forward"):
		_climb(1)
	elif event.is_action_pressed(&"back"):
		if rung == 0:
			_station.leave()
		else:
			_climb(-1)


func _turn(amount: Vector2) -> void:
	_look.x = wrapf(_look.x + amount.x, -PI, PI)
	_look.y = clampf(_look.y + amount.y, -1.4, 1.4)


func _process(delta: float) -> void:
	if _station.player == null:
		set_process(false)
		return
	var stick := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
	_turn(stick * Player.STICK_RADIANS * delta)
	_place_view(delta)


func _place_view(delta: float) -> void:
	_height = lerpf(_height, rung * RISE, 1.0 - exp(-7.0 * delta))
	var at := Vector3(0, 1.67 + _height, FOOT + 0.27 - _height * 0.2)
	_station.view.transform = Transform3D(Basis.from_euler(Vector3(_look.y, _look.x, 0)), at)
