class_name ManagerFan
extends Prop
## A brass desk fan with a slow and a fast speed. It looks from side to side.

const GROUP := &"office_fans"
const NECK := 0.29

var speed := 0

var _head: Node3D
var _blades: Node3D
var _blur := 0.0
var _swing := 0.0
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_head = pivot(Vector3(0, NECK, 0))
	var cage := pivot(Vector3.ZERO, _head)
	cylinder(0.034, 0.1, Vector3(0, 0, -0.045), "#0c0b0c r0.22", cage).rotation.x = PI / 2.0
	ball(0.034, Vector3(0, 0, -0.095), "#0c0b0c r0.22", cage)
	tube([Vector3(0, -0.12, 0), Vector3(0, -0.09, -0.03), Vector3(0, -0.02, -0.05)], 0.01, "brass", cage)
	for ring: Vector2 in [Vector2(0.165, 0.03), Vector2(0.17, 0.052), Vector2(0.11, 0.09), Vector2(0.05, 0.1), Vector2(0.11, 0.004)]:
		var path: Array[Vector3] = []
		for i: int in 33:
			path.append(Vector3(sin(TAU * i / 32) * ring.x, cos(TAU * i / 32) * ring.x, ring.y))
		tube(path, 0.0022, "brass", cage)
	for i: int in 18:
		var way := Vector3(sin(TAU * i / 18), cos(TAU * i / 18), 0)
		tube([way * 0.03 + Vector3(0, 0, -0.01), way * 0.12 + Vector3(0, 0, 0.004), way * 0.165 + Vector3(0, 0, 0.03), way * 0.17 + Vector3(0, 0, 0.05), way * 0.11 + Vector3(0, 0, 0.09), way * 0.02 + Vector3(0, 0, 0.102)], 0.0012, "brass", cage)
	cylinder(0.026, 0.006, Vector3(0, 0, 0.104), "brass", cage).rotation.x = PI / 2.0
	ManagerParts.merge(cage)
	_blades = pivot(Vector3(0, 0, 0.045), _head)
	var outline := PackedVector2Array([Vector2(-0.018, 0.02), Vector2(-0.055, 0.08), Vector2(-0.05, 0.135), Vector2(-0.01, 0.152), Vector2(0.035, 0.14), Vector2(0.04, 0.09), Vector2(0.018, 0.02)])
	for i: int in 4:
		var blade := part(Shapes.prism(outline, 0.0025, Blocks.material("brass")), Vector3.ZERO, _blades)
		blade.basis = Basis(Vector3.BACK, TAU * i / 4.0) * Basis(Vector3.UP, 0.42)
	cylinder(0.022, 0.03, Vector3.ZERO, "brass", _blades).rotation.x = PI / 2.0
	ManagerParts.merge(_blades)
	_hum = loop("loop_ventilation", Vector3(0, NECK, 0), -14.0, 9.0)
	handle("Switch the fan", Vector3(0.36, 0.46, 0.28), Vector3(0, 0.24, 0), func(_by: Player) -> void:
		set_speed((speed + 1) % 3)
		sound("switch", Vector3.ZERO, -8.0, 1.2))
	Blocks.light_from_probes(self)


func set_speed(to: int) -> void:
	speed = to
	if speed > 0 and not _hum.playing:
		_hum.play()


func _process(delta: float) -> void:
	_blur = lerpf(_blur, speed / 2.0, 1.0 - exp(-(1.5 if speed > 0 else 0.7) * delta))
	if _blur < 0.004 and speed == 0:
		if _hum.playing:
			_hum.stop()
		return
	_blades.rotation.z -= _blur * 34.0 * delta
	_swing += delta * _blur
	_head.rotation.y = sin(_swing * 1.1) * 0.75
	_hum.pitch_scale = 0.6 + _blur * 0.8
	_hum.volume_db = linear_to_db(_blur + 0.001) - 12.0


func capture() -> int:
	return speed


func restore(state: Variant) -> void:
	set_speed(int(state))
