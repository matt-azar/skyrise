extends Prop
## The television the makers learned everything from. It has one program, and it
## is far away and badly tuned.

const SEEN: Array[String] = [
	"People come in. They sit. They get up. They go out. It is all done from memory.",
	"Someone says something, and a great many people laugh who are not there.",
	"The makers have written: \"In 212 programs nobody has used the bathroom. We built one anyway.\"",
	"The woman puts a plate on the table. The man says something to the plate.",
]

var on := false

var _glass: ShaderMaterial
var _speaker: AudioStreamPlayer3D
var _glow: OmniLight3D
var _switch: Interactable
var _aerial: Node3D
var _tuned := 0.15
var _power := 0.0
var _said := 0


func _ready() -> void:
	remember()
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/props/white_room/behind_program.gdshader") as Shader
	var quad := QuadMesh.new()
	quad.size = Vector2(0.52, 0.4)
	quad.material = _glass
	part(quad, Vector3(-0.07, 1.02, 0.263))
	_speaker = loop("loop_white_room_behind_program", Vector3(0, 1.0, 0.3), -13.0, 9.0)
	_glow = lamp(Vector3(-0.07, 1.05, 0.7), Color(0.66, 0.8, 1.0), 0.0, 3.2)
	_aerial = pivot(Vector3(0, 1.3, 0))
	for side: float in [-1.0, 1.0]:
		tube([Vector3.ZERO, Vector3(side * 0.24, 0.42, 0)], 0.004, WhiteRoomKit.PALE, _aerial)
	tube([Vector3.ZERO, Vector3(0, 0.46, -0.12)], 0.004, WhiteRoomKit.PALE, _aerial)
	cylinder(0.03, 0.02, Vector3(0.265, 1.13, 0.27), WhiteRoomKit.PALE).rotation.x = PI / 2.0
	_switch = handle("", Vector3(0.7, 0.46, 0.1), Vector3(0, 1.02, 0.26), func(_player: Player) -> void:
		on = not on
		sound("click", Vector3(0.26, 1.1, 0.27), -6.0)
		_show()
		if on:
			fact("white_room_program")
			Captions.say(self, SEEN[_said % SEEN.size()], 6.0)
			_said += 1)
	_switch.name = "Switch"
	handle("Turn the aerial", Vector3(0.5, 0.4, 0.2), Vector3(0, 1.5, 0), func(_player: Player) -> void:
		_tuned = 0.12 if _tuned > 0.5 else _tuned + 0.24
		sound("creak", Vector3(0, 1.4, 0), -20.0, 1.6)
		_aerial.create_tween().tween_property(_aerial, "rotation:y", _tuned * 3.0, 0.4).set_trans(Tween.TRANS_BACK)
		_glass.set_shader_parameter(&"snow", _tuned)).name = "Aerial"
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func _show() -> void:
	_switch.prompt = "Turn off the program" if on else "Turn on the program"
	_glass.set_shader_parameter(&"snow", _tuned)
	if on:
		_speaker.play()
	else:
		_speaker.stop()
	set_process(true)


func _process(delta: float) -> void:
	_power = move_toward(_power, 1.0 if on else 0.0, delta * (1.2 if on else 4.0))
	_glass.set_shader_parameter(&"power", _power)
	_glow.light_energy = 0.4 * _power * (0.9 + 0.12 * sin(Time.get_ticks_msec() * 0.013))
	if _power <= 0.0:
		_glow.light_energy = 0.0
		set_process(false)
