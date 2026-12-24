extends Prop
## A wall fan that turns its head. Three speeds and off.

const HEAD := Vector3(0, 0, 0.16)
const SPEEDS: Array[float] = [0.0, 9.0, 16.0, 26.0]

var speed := 1

var _head: Node3D
var _blades: Node3D
var _hum: AudioStreamPlayer3D
var _use: Interactable
var _now := 0.0
var _time := 0.0


func _ready() -> void:
	remember()
	_head = pivot(HEAD)
	const STEEL := "#c3c8cb r0.3 m0.85"
	var cage := BowlingAssembly.new()
	cage.lathe([Vector2(0, 0), Vector2(0.05, 0.0), Vector2(0.06, 0.02), Vector2(0.055, 0.1), Vector2(0.03, 0.12), Vector2(0, 0.12)], Vector3(0, 0, -0.07), "#3fb5ac r0.35", Vector3(90, 0, 0))
	for ring: Array in [[0.19, 0.075], [0.185, 0.125], [0.12, 0.142], [0.06, 0.148]]:
		var path: Array[Vector3] = []
		for i: int in 29:
			path.append(Vector3(sin(TAU * i / 28.0) * float(ring[0]), cos(TAU * i / 28.0) * float(ring[0]), ring[1]))
		cage.tube(path, 0.0025, STEEL, 4)
	for i: int in 12:
		var way := Vector3(sin(TAU * i / 12.0), cos(TAU * i / 12.0), 0)
		cage.tube([way * 0.05 + Vector3(0, 0, 0.03), way * 0.19 + Vector3(0, 0, 0.075), way * 0.185 + Vector3(0, 0, 0.125), way * 0.02 + Vector3(0, 0, 0.15)], 0.0017, STEEL, 3)
	cage.cylinder(0.03, 0.006, Vector3(0, 0, 0.151), "#c4202b r0.3", Vector3(90, 0, 0))
	part(cage.build(), Vector3.ZERO, _head)
	_blades = pivot(Vector3(0, 0, 0.095), _head)
	var made := BowlingAssembly.new()
	made.cylinder(0.026, 0.03, Vector3.ZERO, STEEL, Vector3(90, 0, 0))
	for i: int in 4:
		var a := TAU * i / 4.0
		made.ball(Vector3(0.085, 0.14, 0.006), Vector3(sin(a), cos(a), 0) * 0.095, "#9fb7b4 r0.35 m0.6", Vector3(22, 0, -rad_to_deg(a)), 12)
	part(made.build(), Vector3.ZERO, _blades)
	_hum = loop("loop_diner_grill_fan", HEAD, -20.0, 8.0)
	_use = handle("", Vector3(0.42, 0.5, 0.34), HEAD + Vector3(0, -0.05, 0.03), func(_player: Player) -> void:
		speed = (speed + 1) % SPEEDS.size()
		sound("diner_grill_switch", Vector3.ZERO, -10.0)
		_show())
	var timer := Timer.new()
	timer.wait_time = 0.7
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		var camera := get_viewport().get_camera_3d()
		var near := camera != null and camera.global_position.distance_to(global_position) < 11.0
		set_process(near and (speed > 0 or _now > 0.0))
		if near and speed > 0 and not _hum.playing:
			_hum.play()
		elif not near:
			_hum.stop())
	add_child(timer)
	_show()


func _show() -> void:
	_use.prompt = ["Turn the fan on", "Turn the fan up", "Turn the fan up", "Turn the fan off"][speed]
	set_process(true)


func _process(delta: float) -> void:
	_now = move_toward(_now, SPEEDS[speed], delta * 9.0)
	_blades.rotation.z -= _now * delta
	if speed > 0:
		_time += delta
	_head.rotation.y = sin(_time * 0.5) * 0.6
	_hum.pitch_scale = 0.6 + _now / 40.0
	if _now <= 0.0:
		_hum.stop()
		set_process(false)


func capture() -> Variant:
	return speed


func restore(state: Variant) -> void:
	speed = clampi(int(state), 0, 3)
	_show()
