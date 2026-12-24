class_name MobyTownOrgan
extends Prop
## A barrel organ. It plays as fast as the crank is turned, "The College Hornpipe" over and over, and
## three tin sailors on top dance to it.

const TOP_SPEED := 1.0
const TURN := 4.4 # Radians in a second at full speed.

var station_here: PropStation
var speed := 0.0

var _crank: Node3D
var _tune: AudioStreamPlayer3D
var _dancers: Array[Node3D] = []
var _turned := 0.0


func _ready() -> void:
	part(MobyTownPrint.sheet("organ", 0.62), Vector3(0, 0.93, 0.212))
	_crank = pivot(Vector3(0.37, 0.95, 0.05))
	var arm := BowlingAssembly.new()
	arm.cylinder(0.014, 0.08, Vector3(0.03, 0, 0), "#26282a r0.6 m0.6", Vector3(0, 0, 90))
	arm.box(Vector3(0.012, 0.17, 0.022), Vector3(0.065, 0.075, 0), "#26282a r0.6 m0.6")
	arm.cylinder(0.014, 0.1, Vector3(0.12, 0.15, 0), "#4a3524 r0.5", Vector3(0, 0, 90))
	part(arm.build(), Vector3.ZERO, _crank)
	for i: int in 3:
		var tin := pivot(Vector3((i - 1) * 0.19, 1.35, 0.1))
		var man := BowlingAssembly.new()
		var coat: String = ["#33485a r0.5", "#6e2a22 r0.5", "#33485a r0.5"][i]
		man.lathe([Vector2(0, 0.055), Vector2(0.021, 0.055), Vector2(0.018, 0.09), Vector2(0.024, 0.115), Vector2(0.01, 0.125), Vector2(0, 0.125)], Vector3.ZERO, coat, Vector3.ZERO, 10)
		man.ball(Vector3(0.026, 0.03, 0.026), Vector3(0, 0.139, 0), "#b48c6c r0.6")
		man.lathe([Vector2(0.026, 0), Vector2(0.014, 0.004), Vector2(0.014, 0.018), Vector2(0, 0.018)], Vector3(0, 0.147, 0), "#15130f r0.5", Vector3.ZERO, 10)
		for side: float in [-1.0, 1.0]:
			man.tube([Vector3(side * 0.01, 0.058, 0), Vector3(side * 0.018, 0.03, 0.01 * side), Vector3(side * 0.014, 0.004, 0)], 0.006, "#cfc6ae r0.7", 6)
			man.tube([Vector3(side * 0.02, 0.112, 0), Vector3(side * 0.036, 0.09, 0), Vector3(side * 0.02, 0.078, 0.01)], 0.005, coat, 6)
		part(man.build(), Vector3.ZERO, tin)
		_dancers.append(tin)
	_tune = loop("loop_moby_town_organ", Vector3(0, 1.0, 0.2), -7.0, 26.0)
	station_here = station("Turn the crank", "Hold [Space]  Turn      [Esc]  Stop", Vector3(0.9, 0.9, 0.4), Vector3(0.05, 1.05, 0.14), Vector3(0.12, 1.62, 1.12), Vector3(0.02, 1.08, 0))
	station_here.began.connect(func() -> void: set_process(true))
	set_process(false)
	Blocks.light_from_probes(self)


func _process(delta: float) -> void:
	speed = move_toward(speed, TOP_SPEED if station_here.is_held() else 0.0, delta * (0.9 if station_here.is_held() else 0.7))
	_turned += speed * TURN * delta
	_crank.rotation.x = -_turned
	for i: int in 3:
		_dancers[i].position.y = 1.35 + absf(sin(_turned * 1.5 + i * 1.05)) * 0.03 * minf(speed * 2.0, 1.0)
		_dancers[i].rotation = Vector3(0, _turned * [0.5, -0.8, 0.6][i], sin(_turned * 3.0 + i) * 0.16 * speed)
	if speed > 0.12:
		if not _tune.playing:
			_tune.play()
		_tune.stream_paused = false
		_tune.pitch_scale = lerpf(0.45, 1.0, speed)
	else:
		_tune.stream_paused = true
		if not station_here.in_use() and speed <= 0.0:
			set_process(false)
