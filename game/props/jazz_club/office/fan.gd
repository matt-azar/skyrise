class_name LullOfficeFan
extends Prop
## A ceiling fan with a lamp in it. Its chain gives slow, fast and off, and the short one is the lamp.

const HUB := Vector3(0, -0.4, 0)

var pace := 1
var lit := true

var _blades: Node3D
var _speed := 0.9
var _hum: AudioStreamPlayer3D
var _bowl: MeshInstance3D
var _light: OmniLight3D
var _chain: Interactable
var _switch: Interactable


func _ready() -> void:
	remember()
	_blades = pivot(HUB)
	for i: int in 4:
		var arm := pivot(Vector3.ZERO, _blades)
		arm.rotation.y = i * PI / 2.0
		rounded(Vector3(0.13, 0.008, 0.03), 0.003, Vector3(0.15, 0, 0), "#b8924e r0.32 m0.9", arm)
		var blade := rounded(Vector3(0.44, 0.008, 0.125), 0.003, Vector3(0.42, 0.004, 0), "#5a3420 r0.45", arm)
		blade.rotation.x = 0.17
	_bowl = part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.09), Vector2(0.04, -0.086), Vector2(0.085, -0.06), Vector2(0.102, -0.02), Vector2(0.1, 0.0)]), Blocks.material("#f2dcb0 r0.4 g1.5"), 26), Vector3(0, -0.52, 0))
	_light = lamp(Vector3(0, -0.72, 0), Color("ffd2a0"), 0.9, 5.5)
	for x: float in [-0.05, 0.05]:
		tube([Vector3(x, -0.52, 0.09), Vector3(x, -0.98 if x < 0.0 else -0.86, 0.095)], 0.0014, "#b8924e r0.32 m0.9")
		ball(0.009, Vector3(x, -0.985 if x < 0.0 else -0.865, 0.095), "#ece2c6 r0.4")
	_chain = handle("", Vector3(0.09, 0.9, 0.2), Vector3(-0.05, -1.05, 0.095), func(_by: Player) -> void:
		pace = (pace + 1) % 3
		sound("jazz_office_click", Vector3(-0.05, -1.0, 0.1), -8.0, 0.9)
		_show())
	_switch = handle("", Vector3(0.09, 0.9, 0.2), Vector3(0.05, -1.05, 0.095), func(_by: Player) -> void:
		lit = not lit
		sound("jazz_office_click", Vector3(0.05, -0.9, 0.1), -8.0, 1.1)
		_show())
	_hum = loop("loop_jazz_office_fan", HUB, -16.0, 9.0)
	_show()


func _show() -> void:
	_chain.prompt = ["Start the fan", "Speed the fan up", "Stop the fan"][pace]
	_switch.prompt = "Turn the light off" if lit else "Turn the light on"
	_light.visible = lit
	_bowl.material_override = null if lit else Blocks.material("#c9b893 r0.4")
	if not is_inside_tree():
		return
	if pace > 0:
		_hum.pitch_scale = 0.85 if pace == 1 else 1.25
		if not _hum.playing:
			_hum.play()
	else:
		_hum.stop()


func _process(delta: float) -> void:
	_speed = move_toward(_speed, [0.0, 1.7, 6.0][pace], delta * 1.4)
	if _speed > 0.0:
		_blades.rotation.y = fposmod(_blades.rotation.y + _speed * delta, TAU)


func capture() -> Variant:
	return [pace, lit]


func restore(state: Variant) -> void:
	pace = clampi(int(state[0]), 0, 2)
	lit = bool(state[1])
	_speed = [0.0, 1.7, 6.0][pace]
	_show()
