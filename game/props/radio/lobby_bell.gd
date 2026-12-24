extends Prop
## A bell for service. Service is a way off.

var _button: Node3D
var _rung := 0
var _voice: Voice


func _ready() -> void:
	_button = pivot(Vector3(0, 0.052, 0))
	cylinder(0.004, 0.012, Vector3.ZERO, "chrome", _button)
	lathe([Vector2(0, 0), Vector2(0.009, 0), Vector2(0.009, 0.004), Vector2(0, 0.006)], Vector3(0, 0.005, 0), "chrome", _button)
	_voice = Voice.add_to(self, Vector3(-6, 1.0, 5), 0.0)
	_voice.earshot = 20.0
	handle("Ring for service", Vector3(0.12, 0.12, 0.12), Vector3(0, 0.05, 0), _press)


func _press(_player: Player) -> void:
	_rung += 1
	sound("order_bell", Vector3(0, 0.04, 0), -8.0, 1.25)
	var tween := create_tween()
	tween.tween_property(_button, "position:y", 0.046, 0.04)
	tween.tween_property(_button, "position:y", 0.052, 0.08)
	if _rung % 7 == 3: # Another bell, rooms away.
		await get_tree().create_timer(2.6, false).timeout
		sound("order_bell", Vector3(9, 1, 9), -16.0, 1.18)
	elif _rung % 7 == 5 and not _voice.is_speaking():
		await get_tree().create_timer(2.0, false).timeout
		_voice.speak("radio_lobby/bell_answer")
