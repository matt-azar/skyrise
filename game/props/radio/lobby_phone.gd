extends Prop
## The front desk's telephone.

const LINES: Array[String] = ["desk_1", "desk_3", "desk_2", "desk_4", "desk_5", "desk_empty"]
const RINGS := 3

var _next := 0
var _handset: Node3D
var _handle: Interactable
var _voice: Voice
var _ring: AudioStreamPlayer3D
var _rings_left := 0
var _up := false
var _light: StandardMaterial3D


func _ready() -> void:
	add_to_group(&"lobby_phone")
	remember()
	_handset = pivot(Vector3(-0.075, 0.075, 0))
	rounded(Vector3(0.045, 0.03, 0.2), 0.012, Vector3(0, 0.012, 0), "#e8dcc0 r0.35", _handset)
	for end: float in [-1.0, 1.0]:
		lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.031, 0.008), Vector2(0.029, 0.03), Vector2(0, 0.034)], Vector3(0, -0.018, end * 0.082), "#e8dcc0 r0.35", _handset)
	_light = StandardMaterial3D.new()
	_light.albedo_color = Color("4a1c16")
	_light.emission_enabled = true
	_light.emission = Color("ff4020")
	_light.emission_energy_multiplier = 0.0
	ball(0.006, Vector3(0.09, 0.078, -0.07), "chrome").material_override = _light
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0.1), -4.0)
	_voice.earshot = 4.0
	_voice.said.connect(func(_id: String) -> void: _hang_up())
	_ring = loop("radio_desk_ring", Vector3.ZERO, -5.0, 24.0)
	_ring.finished.connect(func() -> void:
		_rings_left -= 1
		if _rings_left > 0:
			_ring.play()
		else:
			_light.emission_energy_multiplier = 0.0)
	_handle = handle("Answer the phone", Vector3(0.3, 0.18, 0.3), Vector3(0, 0.08, 0), _use)
	_handle.prompt = "Pick up the phone"


func capture() -> Variant:
	return _next


func restore(state: Variant) -> void:
	_next = int(state)


## Somebody is calling the desk.
func ring() -> void:
	if _up or is_ringing():
		return
	_rings_left = RINGS
	_ring.play()
	_light.emission_energy_multiplier = 2.0
	_handle.prompt = "Answer the phone"


func is_ringing() -> bool:
	return _rings_left > 0


func _use(_player: Player) -> void:
	if _up:
		_voice.quiet()
		_hang_up()
		return
	_up = true
	_handle.prompt = "Hang up"
	sound("radio_handset", Vector3.ZERO, -10.0)
	create_tween().tween_property(_handset, "position", Vector3(-0.06, 0.24, 0.1), 0.25).set_trans(Tween.TRANS_SINE)
	if is_ringing():
		_rings_left = 0
		_ring.stop()
		_light.emission_energy_multiplier = 0.0
		_voice.speak("radio_lobby/prize_call")
		fact("radio_prize_call")
		return
	_voice.speak("radio_lobby/" + LINES[mini(_next, LINES.size() - 1)])
	_next = mini(_next + 1, LINES.size() - 1)


func _hang_up() -> void:
	if not _up:
		return
	_up = false
	_handle.prompt = "Pick up the phone"
	if is_inside_tree():
		sound("radio_handset", Vector3.ZERO, -12.0, 0.9)
		create_tween().tween_property(_handset, "position", Vector3(-0.075, 0.075, 0), 0.2).set_trans(Tween.TRANS_SINE)
