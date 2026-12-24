extends Prop
## The big stand mixer. Its beater goes round the bowl one way and round itself the other.

const SPEEDS: Array[float] = [0.0, 2.2, 4.4, 8.0]
const HUB := Vector3(0, 0.86, 0.1)

var speed := 0

var _around: Node3D
var _beater: Node3D
var _batter: Node3D
var _lever: Node3D
var _use: Interactable
var _motor: AudioStreamPlayer3D
var _now := 0.0


func _ready() -> void:
	remember()
	const STEEL := "#c3c8cb r0.3 m0.85"
	_around = pivot(HUB)
	_beater = pivot(Vector3(0.05, 0, 0), _around)
	var made := BowlingAssembly.new()
	made.cylinder(0.012, 0.16, Vector3(0, -0.04, 0), STEEL)
	made.tube([Vector3(0, -0.11, 0), Vector3(0.05, -0.14, 0), Vector3(0.075, -0.21, 0), Vector3(0.055, -0.3, 0), Vector3(0, -0.34, 0), Vector3(-0.055, -0.3, 0), Vector3(-0.075, -0.21, 0), Vector3(-0.05, -0.14, 0), Vector3(0, -0.11, 0)], 0.008, STEEL, 6)
	made.tube([Vector3(0, -0.11, 0), Vector3(0, -0.34, 0)], 0.007, STEEL, 6)
	made.tube([Vector3(-0.07, -0.22, 0), Vector3(0.07, -0.22, 0)], 0.006, STEEL, 6)
	part(made.build(), Vector3.ZERO, _beater)
	_batter = pivot(HUB + Vector3(0, -0.24, 0))
	var folds := DinerGrillMesh.new()
	folds.lay(26, 8, func(u: float, v: float) -> Array:
		var a := TAU * u
		var r := lerpf(0.004, 0.148, v)
		return [Vector3(sin(a) * r, 0.016 * sin(v * 17.0 + a * 1.0) * (1.0 - v * 0.7) + 0.02 * v * v, -cos(a) * r), Color("f0d79c"), 0.35, DinerGrillMesh.Kind.PAINT, 0.08, 1.0])
	part(folds.build(), Vector3.ZERO, _batter).set_instance_shader_parameter(&"done", Vector2(-1, -1))
	_lever = pivot(Vector3(0.17, 1.02, 0.12))
	box(Vector3(0.012, 0.07, 0.012), Vector3(0, 0.035, 0), "#17191d r0.4", _lever)
	ball(0.014, Vector3(0, 0.075, 0), "#c4202b r0.3", _lever)
	_motor = loop("loop_diner_grill_mixer", HUB, -12.0, 14.0)
	_use = handle("", Vector3(0.42, 0.5, 0.42), Vector3(0, 0.98, 0.12), func(_player: Player) -> void:
		speed = (speed + 1) % SPEEDS.size()
		sound("diner_grill_switch", _lever.position, -8.0)
		_show())
	_show()


func _show() -> void:
	_use.prompt = ["Switch the mixer on", "Second speed", "Third speed. Stand back", "Switch the mixer off"][speed]
	_lever.rotation.z = 0.5 - 0.35 * speed
	set_process(true)
	if speed > 0 and is_inside_tree() and not _motor.playing:
		_motor.play()
	_motor.pitch_scale = [0.7, 0.75, 1.0, 1.35][speed]


func _process(delta: float) -> void:
	_now = move_toward(_now, SPEEDS[speed], delta * 5.0)
	_around.rotation.y += _now * delta
	_beater.rotation.y -= _now * 2.7 * delta
	_batter.rotation.y += _now * 0.55 * delta
	if _now <= 0.0:
		_motor.stop()
		set_process(false)


func capture() -> Variant:
	return speed


func restore(state: Variant) -> void:
	speed = clampi(int(state), 0, 3)
	_show()
