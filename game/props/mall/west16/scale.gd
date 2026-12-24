extends Prop
## A bathroom scale that talks. Step on it.

const LINES: Array[String] = ["scale_1", "scale_2", "scale_3", "scale_4"]

var stood := false

var _voice: Voice
var _screen: Label3D
var _next := 0
var _player: Node3D


func _ready() -> void:
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0))
	_screen = words("0", 0.05, Vector3(0, 0.0475, -0.115), Color("ff6050"), "terminal")
	_screen.rotation.x = -PI / 2.0


func step_on() -> void:
	stood = true
	sound("mall_beep", Vector3(0, 0.1, 0), -10.0, 0.7)
	_voice.speak("mall_west16/" + LINES[_next])
	_next = (_next + 1) % LINES.size()
	var roll := create_tween()
	for i: int in 9:
		roll.tween_callback(func() -> void: _screen.text = str(randi_range(90, 240)))
		roll.tween_interval(0.09)
	roll.tween_callback(func() -> void: _screen.text = ["152", "ERR", "304", "0"][(_next + LINES.size() - 1) % LINES.size()])


func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
		return
	var away := _player.global_position - global_position
	var on := absf(away.y) < 0.3 and Vector2(away.x, away.z).length() < (0.3 if stood else 0.22)
	if on and not stood:
		step_on()
	elif stood and not on:
		stood = false
		_screen.text = "0"
