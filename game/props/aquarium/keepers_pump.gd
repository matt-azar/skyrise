extends Prop
## One of the three pumps, with a flywheel that never quite stops. The valve
## board finds them by their group.

const GROUP := &"aq_pumps"
const HUB := Vector3(-1.06, 0.72, 0)
const TURNS := 0.32

@export var number := 1
@export var label := "SEA WATER"
## Stops when the wave machine's breaker is off.
@export var waves := false

var running := true
## Set by the valve board when all three gauges are in the green.
var steady := false

var _wheel: Node3D
var _speed := TURNS
var _hum: AudioStreamPlayer3D
var _oiled := false


func _ready() -> void:
	add_to_group(GROUP)
	_wheel = pivot(HUB)
	var parts: Array[Array] = []
	var flat := Vector3(0, 0, 90)
	parts.append([KeepersKit.lathe([Vector2(0.4, -0.055), Vector2(0.47, -0.055), Vector2(0.48, -0.045), Vector2(0.48, 0.045), Vector2(0.47, 0.055), Vector2(0.4, 0.055), Vector2(0.4, -0.055)], "#8a2f22 r0.35", 56), KeepersKit.turned(flat)])
	parts.append([KeepersKit.lathe([Vector2(0.481, -0.02), Vector2(0.4835, -0.016), Vector2(0.4835, 0.016), Vector2(0.481, 0.02)], "aq_brass", 56), KeepersKit.turned(flat)])
	parts.append([KeepersKit.lathe([Vector2(0, -0.075), Vector2(0.075, -0.075), Vector2(0.085, -0.06), Vector2(0.085, 0.06), Vector2(0.075, 0.075), Vector2(0, 0.075)], "#8a2f22 r0.35", 24), KeepersKit.turned(flat)])
	parts.append([KeepersKit.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.026, 0.02), Vector2(0, 0.026)], "aq_brass", 20), KeepersKit.turned(flat, Vector3(-0.075, 0, 0))])
	for i: int in 6: # Curved spokes, as old castings have.
		var path: Array[Vector3] = []
		for step: int in 6:
			var out := lerpf(0.07, 0.42, step / 5.0)
			var angle := TAU * i / 6.0 + sin(step / 5.0 * PI) * 0.22 + step * 0.05
			path.append(Vector3(0, cos(angle) * out, sin(angle) * out))
		parts.append([KeepersKit.tube(path, 0.024, "#8a2f22 r0.35", 8), Vector3.ZERO])
	part(KeepersKit.join(parts), Vector3.ZERO, _wheel)
	_wheel.rotation.x = number * 1.3
	words("PUMP %d" % number, 0.05, Vector3(0.72, 0.435, 0.2608), Color("2a2418"), "sign")
	words(label, 0.03, Vector3(0.72, 0.392, 0.2608), Color("2a2418"), "sign_light")
	_hum = loop("loop_aquarium_pump", Vector3(0.3, 0.7, 0), -13.0, 11.0)
	_hum.pitch_scale = [1.0, 0.94, 1.07][(number - 1) % 3]
	_hum.autoplay = true
	var cup := handle("Oil the pump", Vector3(0.3, 0.42, 0.34), Vector3(-0.82, 1.0, 0.1), _oil)
	cup.name = "Oiler"
	var casing := handle("Feel the pump", Vector3(0.7, 0.9, 0.3), Vector3(-0.3, 0.72, 0.42), func(_player: Player) -> void:
		Captions.say(self, "Warm. It has not been off since 1962." if running else "Warm, and very patient."))
	casing.name = "Casing"


func set_running(on: bool, instant := false) -> void:
	running = on
	if instant:
		_speed = TURNS if on else 0.0


func _oil(_player: Player) -> void:
	sound("aquarium_valve", Vector3(-0.82, 1.0, 0), -12.0, 1.4)
	Captions.say(self, "The cup was already full." if _oiled else "A little quieter. It was running well before you came.")
	if not _oiled:
		_oiled = true
		create_tween().tween_property(_hum, "volume_db", -17.0, 1.5)
	fact("aquarium_pump_oiled")


func _process(delta: float) -> void:
	_speed = move_toward(_speed, TURNS if running else 0.0, delta * 0.05)
	if _speed < 0.01:
		_hum.stream_paused = true
		return
	_hum.stream_paused = false
	_hum.pitch_scale = lerpf(0.5, [1.0, 0.94, 1.07][(number - 1) % 3] if not steady else 1.0, _speed / TURNS)
	if KeepersKit.near(self, 16.0):
		_wheel.rotation.x = wrapf(_wheel.rotation.x + _speed * TAU * delta, -PI, PI)
