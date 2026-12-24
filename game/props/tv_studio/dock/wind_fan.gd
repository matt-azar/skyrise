extends Prop
## A wind machine with three speeds. Whatever is near it knows when it is on.

const NAMES: Array[String] = ["off", "breeze", "gale"]

var speed := 0

var _blades: Node3D
var _ribbons: Array[Node3D] = []
var _hum: AudioStreamPlayer3D
var _handle: Interactable
var _spin := 0.0
var _time := 0.0


func _ready() -> void:
	remember()
	_blades = pivot(Vector3(0, 1.15, 0.02))
	for i: int in 4:
		var blade := pivot(Vector3.ZERO, _blades)
		blade.rotation.z = PI / 2.0 * i
		AtticKit.cut(blade, [Vector2(-0.03, 0.05), Vector2(0.05, 0.05), Vector2(0.13, 0.3), Vector2(0.09, 0.42), Vector2(-0.05, 0.42), Vector2(-0.07, 0.25)], 0.008, Vector3.ZERO, "#c79a3a r0.4", Vector3(0, 0.45, 0))
	AtticKit.lathe(_blades, [Vector2(0.075, -0.05), Vector2(0.075, 0.03), Vector2(0.03, 0.06), Vector2(0, 0.065)], Vector3.ZERO, AtticKit.NAVY_GLOSS, Vector3(PI / 2.0, 0, 0))
	for i: int in 5:
		var ribbon := pivot(Vector3((i - 2) * 0.12, 1.15 + (0.3 if i % 2 else 0.4), 0.14))
		for j: int in 3:
			box(Vector3(0.022, 0.12, 0.002), Vector3(0, -0.06 - j * 0.12, 0), [AtticKit.ORANGE, AtticKit.CREAM, AtticKit.TEAL][i % 3], ribbon)
		AtticKit.fuse(ribbon)
		_ribbons.append(ribbon)
	_hum = loop("loop_tv_attic_fan", Vector3(0, 1.1, 0), -12.0, 16.0)
	_handle = handle("", Vector3(1.0, 1.1, 0.4), Vector3(0, 1.1, 0), func(_by: Player) -> void:
		speed = (speed + 1) % NAMES.size()
		sound("switch", Vector3.UP, -5.0, 0.7)
		_show())
	_show()


func capture() -> Variant:
	return speed


func restore(state: Variant) -> void:
	speed = int(state)
	_show()


func _show() -> void:
	_handle.prompt = "Wind machine: " + NAMES[speed]
	if speed > 0:
		if not _hum.playing:
			_hum.play.call_deferred()
		_hum.pitch_scale = 0.8 if speed == 1 else 1.15
		_hum.volume_db = -16.0 if speed == 1 else -9.0
	else:
		_hum.stop()
	if is_inside_tree():
		get_tree().call_group.call_deferred(&"tv_wind", &"wind", speed / 2.0)


func _process(delta: float) -> void:
	_spin = lerpf(_spin, speed * 9.0, 1.0 - exp(-1.2 * delta))
	if _spin < 0.02:
		return
	_time += delta
	_blades.rotate_z(-_spin * delta)
	for i: int in _ribbons.size():
		_ribbons[i].rotation.x = -minf(_spin / 13.0, 1.35) + sin(_time * 13.0 + i * 2.0) * 0.12
