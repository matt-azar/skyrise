class_name PierFunHouseTilted
extends PierFunHousePart
## A room that leans to the west as one piece, and tips the visitor's head with it.
## So the room looks level, and whatever really falls straight down looks wrong.

const LEAN := 11.0 # Degrees. The same as in tools/floors/pier_fun_house.py.
const HEAD := 0.85 # How much of it the visitor's head follows.
const LONG := 5.6
const TRACK := 5.0
const TOP := Vector2(4.52, 1.38) # Where a ball starts and stops on the track, along x.
const HURRY := 0.42 # How fast it picks up speed, in metres a second each second.
const WALL := -1.74

var rolling := false
var pouring := false

var _room: Node3D # Everything in it is placed as if the room were level.
var _lamp: Node3D
var _swing := 0.02
var _time := 0.0
var _ball: MeshInstance3D
var _went := 0.0
var _roll: AudioStreamPlayer3D
var _water: Node3D
var _tap: Interactable
var _drip: AudioStreamPlayer3D
var _next := 0


func build() -> void:
	_room = pivot(Vector3.ZERO)
	_room.rotation.z = deg_to_rad(LEAN)
	for i: int in 4: # Some balls waiting in both baskets.
		var spot := Vector3([-0.06, 0.06, 0.0, 0.01][i], 0.13 + (0.06 if i > 1 else 0.0), [0.03, 0.05, -0.05, 0.02][i])
		ball(0.05, Vector3(4.86, 0.42, WALL) + spot, PierFunHouseBall.PAINTS[i], _room)
		ball(0.05, Vector3(1.02, 0.52, WALL) + spot, PierFunHouseBall.PAINTS[3 - i], _room)
	handle("Let a ball roll", Vector3(0.45, 0.4, 0.45), Vector3(4.86, 0.6, WALL + 0.05), func(_player: Player) -> void: _start(), _room)
	handle("Take a ball", Vector3(0.45, 0.4, 0.45), Vector3(1.02, 0.7, WALL + 0.05), func(player: Player) -> void:
		_next = (_next + 1) % PierFunHouseBall.PAINTS.size()
		Hands.of(player).take(PierFunHouseBall.to_carry(get_parent() as Node3D, PierFunHouseBall.PAINTS[_next])), _room)
	_ball = PierFunHouseBall.make_look(PierFunHouseBall.PAINTS[0], Vector3.ZERO)
	_room.add_child(_ball)
	_ball.hide()
	_roll = loop("loop_pier_fun_house_roll", Vector3(2.9, 0.9, WALL), -9.0, 10.0, _room)
	for sign_: Array in [["UP", 1.75], ["DOWN", 4.05]]:
		words(sign_[0], 0.1, Vector3(sign_[1], 1.28, -2.11), Color("4f3a2a"), "sign", _room)
	_hang_lamp()
	_plumb_in()
	_hang_pictures()
	var chair := Seat.new()
	chair.name = "Chair"
	chair.position = Vector3(4.6, 0.48, 0.3)
	chair.rotation.y = -PI / 2.0
	_room.add_child(chair)
	var stop := StaticBody3D.new() # Keeps balls from rolling out of the doorways.
	stop.collision_layer = PierFunHouseBall.KEPT_IN
	stop.collision_mask = 0
	add_child(stop)
	Blocks.add_shape(stop, "Shape", Vector3(0.05, 1.0, 4.2), Vector3(-0.04, 0.4, 0))


func woke() -> void:
	if not awake:
		rolling = false
		_ball.hide()
		_roll.stop()
		_pour(false)
		if guide() != null:
			guide().lean(&"tilted")


## How far into the room somebody is, from 0 in the doorway to 1.
func depth_of(at: Vector3) -> float:
	if absf(at.z) > 2.2 or at.x < -0.6 or at.x > LONG or at.y < -0.5 or at.y > 2.0:
		return 0.0
	return smoothstep(-0.5, 0.9, at.x)


func _process(delta: float) -> void:
	_time += delta
	_swing = move_toward(_swing, 0.02, delta * 0.03)
	_lamp.rotation.z = -deg_to_rad(LEAN) + sin(_time * 2.7) * _swing
	_lamp.rotation.x = cos(_time * 2.7) * _swing * 0.5
	if guide() != null:
		var angle := deg_to_rad(LEAN * HEAD) * depth_of(visitor_at()) * PierFunHouseGuide.strength()
		guide().lean(&"tilted", Quaternion(Vector3.BACK, angle), 6.0)
	if rolling:
		_went += delta
		var x := TOP.x - 0.5 * HURRY * _went * _went
		_roll.pitch_scale = 0.6 + 0.35 * HURRY * _went
		if x < TOP.y:
			_arrive()
		else:
			_ball.position = on_track(x)
			_ball.rotation.z = (TOP.x - x) / PierFunHouseBall.RADIUS
	if pouring:
		_water.scale.z = 1.0 + 0.25 * sin(_time * 31.0)


## The middle of a ball on the track, which climbs to the west as the room sees it.
func on_track(x: float) -> Vector3:
	return Vector3(x, 0.89 + PierFunHouseBall.RADIUS + (2.9 - x) * tan(deg_to_rad(TRACK)), WALL)


func _start() -> void:
	if rolling:
		return
	rolling = true
	_went = 0.0
	_ball.position = on_track(TOP.x)
	_ball.show()
	_roll.play()


func _arrive() -> void:
	rolling = false
	_roll.stop()
	var drop := create_tween()
	drop.tween_property(_ball, "position", Vector3(1.04, 0.7, WALL), 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	drop.tween_callback(func() -> void:
		sound("pier_fun_house_knock", _room.transform * Vector3(1.02, 0.7, WALL), -4.0)
		if not rolling:
			_ball.hide())


func _hang_lamp() -> void:
	_lamp = pivot(Vector3(3.7, 2.54, 0.3), _room)
	cylinder(0.05, 0.03, Vector3(0, -0.015, 0), "#a8874a r0.6 m0.55", _lamp)
	cylinder(0.006, 0.55, Vector3(0, -0.28, 0), "#1d1a18 r0.8", _lamp)
	lathe([Vector2(0.03, 0.12), Vector2(0.06, 0.1), Vector2(0.19, 0.0), Vector2(0.195, -0.015), Vector2(0.18, 0.0), Vector2(0.05, 0.095)], Vector3(0, -0.66, 0), "#4b7f79 r0.75", _lamp)
	ball(0.045, Vector3(0, -0.64, 0), "#ffc478 g3", _lamp)
	lamp(Vector3(0, -0.72, 0), Color("ffc58a"), 0.9, 5.0, _lamp)
	handle("Push the lamp", Vector3(0.4, 0.3, 0.4), Vector3(0, -0.62, 0), func(_player: Player) -> void:
		_swing = 0.3
		sound("pier_creak_2", Vector3(3.2, 2.6, 0.3), -14.0), _lamp)


func _plumb_in() -> void:
	# Water falls as the world pulls it, which this room takes for sideways.
	var spout := Vector3(3.35, 1.205, 1.85)
	var pull := Vector3(-sin(deg_to_rad(LEAN)), -cos(deg_to_rad(LEAN)), 0) * 9.8
	_water = pivot(spout, _room)
	var path: Array[Vector3] = []
	for i: int in 9:
		var t := 0.3 * i / 8.0
		path.append(Vector3(-1.62, 0, 0) * t * minf(1.0, t * 14.0) + 0.5 * pull * t * t)
	tube(path, 0.009, "#c8dde0 r0.1 a0.55", _water)
	_water.hide()
	_drip = loop("loop_water_tap", Vector3(2.9, 0.9, 1.85), -10.0, 10.0, _room)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.07, 0.022, 0.022), 0.008, Vector3(3.35 + side * 0.09, 1.12, 1.96), "#a8874a r0.6 m0.55", _room)
	_tap = handle("Turn on the tap", Vector3(0.4, 0.35, 0.3), Vector3(3.35, 1.15, 1.9), func(_player: Player) -> void: _pour(not pouring), _room)


func _pour(now: bool) -> void:
	pouring = now
	_water.visible = now
	_drip.playing = now
	_tap.prompt = "Turn off the tap" if now else "Turn on the tap"


func _hang_pictures() -> void:
	for entry: Array in [["cat", Vector3(2.55, 1.78, -2.1), -LEAN], ["sailor", Vector3(3.35, 1.8, -2.1), 0.0]]:
		var hung := pivot(entry[1], _room)
		hung.rotation.z = deg_to_rad(entry[2]) # The cat's hangs by one nail, so it knows better.
		rounded(Vector3(0.46, 0.56, 0.03), 0.01, Vector3.ZERO, "#5e4030 r0.7", hung)
		PierFunHousePicture.show_on(hung, entry[0], Vector2(0.4, 0.5), Vector3(0, 0, 0.018))
