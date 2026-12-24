extends Prop
## The Embrace 3000. Sit in it and press the button.

const SETTINGS: Array[Array] = [["Off", 0.0], ["Gentle", 0.0035], ["Firm", 0.008], ["Italian", 0.016]]

var setting := 0

var _motor: AudioStreamPlayer3D
var _handle: Interactable
var _seat: Seat
var _rumbling: Player


func _ready() -> void:
	_motor = loop("loop_mall_robot", Vector3(0, 0.4, 0), -14.0, 8.0)
	_seat = get_node_or_null(^"Seat1") as Seat
	_handle = handle("", Vector3(0.1, 0.16, 0.3), Vector3(0.4, 0.66, 0.12), func(_by: Player) -> void:
		setting = (setting + 1) % SETTINGS.size()
		sound("switch", Vector3(0.4, 0.6, 0.1), -12.0)
		_show())
	_show()


func _process(_delta: float) -> void:
	var sitter := _seat.sitter if _seat != null else null
	if _rumbling != null and _rumbling != sitter and is_instance_valid(_rumbling):
		_rumbling.rumble = 0.0
	_rumbling = sitter
	if sitter != null:
		sitter.rumble = SETTINGS[setting][1]


func _show() -> void:
	_handle.prompt = "Massage: " + String(SETTINGS[setting][0]).to_lower()
	if setting == 0:
		_motor.stop()
	else:
		_motor.pitch_scale = 0.5 + setting * 0.22
		if not _motor.playing:
			_motor.play()


func _exit_tree() -> void:
	if _rumbling != null and is_instance_valid(_rumbling):
		_rumbling.rumble = 0.0
