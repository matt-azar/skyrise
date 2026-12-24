extends Prop
## A desk phone. Someone is already on the line whenever it is picked up.

@export var first := 0

var lifted := false

var _next := 0
var _voice: Voice
var _handset: Node3D
var _handle: Interactable
var _calls := 0


func _ready() -> void:
	add_to_group(RadioNews.WATCHED)
	_next = first
	_handset = pivot(Vector3(-0.055, 0.086, 0.0))
	rounded(Vector3(0.042, 0.022, 0.2), 0.01, Vector3(0, 0.012, 0), "#e8dcc0 r0.35", _handset)
	for z: float in [-0.082, 0.082]:
		rounded(Vector3(0.05, 0.03, 0.05), 0.012, Vector3(0, -0.002, z), "#e8dcc0 r0.35", _handset)
	_voice = Voice.add_to(self, Vector3(0, 0.2, 0), -5.0)
	_voice.earshot = 4.0
	_handle = handle("Pick up the phone", Vector3(0.24, 0.16, 0.24), Vector3(0, 0.07, 0), func(_player: Player) -> void: _lift(not lifted))


func room_says() -> String:
	return "phone" if lifted else ""


func _lift(now: bool) -> void:
	lifted = now
	_calls += 1
	_handle.prompt = "Hang up" if now else "Pick up the phone"
	sound("radio_receiver", Vector3(0, 0.1, 0), -8.0, 1.0 if now else 0.85)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_handset, "position", Vector3(-0.075, 0.21, 0.09) if now else Vector3(-0.055, 0.086, 0.0), 0.25)
	tween.tween_property(_handset, "rotation", Vector3(-0.9, 0.5, 0.3) if now else Vector3.ZERO, 0.25)
	if not now:
		_voice.quiet()
		return
	var call := _calls
	await get_tree().create_timer(0.6, false).timeout
	if lifted and call == _calls:
		var lines: Array = RadioNews.data().phones
		_voice.speak(String(lines[_next % lines.size()]))
		_next += 1
