extends Prop
## A humming tin top. It spins, leans, wobbles and lies down again.

const SPIN_SECONDS := 13.0
const LYING := deg_to_rad(62.0)

var left := 0.0

var _lean: Node3D
var _body: Node3D
var _knob: Node3D
var _hum: AudioStreamPlayer3D
var _around := 0.0
var _starting := false


func _ready() -> void:
	_lean = pivot(Vector3.ZERO)
	_body = pivot(Vector3.ZERO, _lean)
	var art := BowlingAssembly.new()
	var rings: Array[Array] = [[0.004, 0.0, 0.012, 0.018, "#8c8d88 r0.35 m0.9"], [0.012, 0.018, 0.05, 0.036, "#2a3752 r0.45 m0.2"], [0.05, 0.036, 0.066, 0.052, "#c9a05a r0.45 m0.3"], [0.066, 0.052, 0.066, 0.06, "#a8503f r0.45 m0.2"],
			[0.066, 0.06, 0.05, 0.076, "#cfc0a0 r0.45 m0.2"], [0.05, 0.076, 0.028, 0.088, "#4b7f79 r0.45 m0.2"], [0.028, 0.088, 0.006, 0.093, "#a8503f r0.45 m0.2"]]
	for ring: Array in rings:
		art.lathe([Vector2(ring[0], ring[1]), Vector2(ring[2], ring[3])], Vector3.ZERO, ring[4], Vector3.ZERO, 28)
	for i: int in 10: # Stars, to see it turn
		var a := TAU * i / 10.0
		art.ball(Vector3(0.012, 0.012, 0.004), Vector3(sin(a) * 0.0655, 0.056, cos(a) * 0.0655), "#e8d9b0 r0.5", Vector3(0, rad_to_deg(a), 0), 6)
	part(art.build(), Vector3.ZERO, _body)
	_knob = pivot(Vector3(0, 0.093, 0), _body)
	cylinder(0.0035, 0.06, Vector3(0, 0.02, 0), "#8c8d88 r0.35 m0.9", _knob)
	ball(0.011, Vector3(0, 0.054, 0), "#a8503f r0.5", _knob)
	_hum = loop("loop_pier_story_top", Vector3(0, 0.06, 0), -60.0, 9.0)
	handle("Spin the top", Vector3(0.18, 0.18, 0.18), Vector3(0, 0.08, 0), _spin)
	set_process(false)
	_pose(0.0)
	PierStoryModels.fade(self, 13.0)


func _spin(_player: Player) -> void:
	if _starting:
		return
	_starting = true
	var tween := create_tween()
	tween.tween_property(_lean, "rotation", Vector3.ZERO, 0.25)
	for i: int in 3:
		tween.tween_callback(sound.bind("pier_story_pump", Vector3(0, 0.12, 0), -10.0, 0.95 + i * 0.06))
		tween.tween_property(_knob, "position:y", 0.066, 0.2)
		tween.tween_property(_knob, "position:y", 0.093, 0.22)
	await tween.finished
	_starting = false
	left = SPIN_SECONDS
	if not _hum.playing:
		_hum.play()
	set_process(true)


func _process(delta: float) -> void:
	left = maxf(left - delta, 0.0)
	var speed := pow(left / SPIN_SECONDS, 0.6)
	_body.rotation.y += delta * (6.0 + 34.0 * speed)
	_hum.volume_db = linear_to_db(maxf(speed, 0.001)) - 9.0
	_hum.pitch_scale = 0.62 + 0.42 * speed
	_around += delta * lerpf(9.0, 2.2, speed)
	_pose(speed)
	if left <= 0.0:
		_hum.stop()
		sound("pier_story_block_0", Vector3(0.05, 0, 0), -16.0, 1.6)
		set_process(false)


func _pose(speed: float) -> void:
	var tilt := LYING * pow(1.0 - speed, 7.0) + 0.03 * sin(_around * 2.3) * (1.0 - speed)
	_lean.rotation = Vector3(cos(_around) * tilt, 0, sin(_around) * tilt)
	_lean.position.y = 0.0 if tilt < 0.9 else 0.006
