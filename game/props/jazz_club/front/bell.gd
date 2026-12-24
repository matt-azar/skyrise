class_name LullFrontBell
extends Prop
## The bell on the shop's counter. Someone behind the wall would rather you didn't.

@export var answers := true

var rung := 0

var _dome: Node3D
var _voice: Voice
var _last := 0.0


func _ready() -> void:
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.052, 0.008), Vector2(0.044, 0.014), Vector2(0, 0.015)], Vector3.ZERO, LullFront.BLACK)
	_dome = pivot(Vector3(0, 0.014, 0))
	lathe([Vector2(0.041, 0.0), Vector2(0.043, 0.002), Vector2(0.041, 0.018), Vector2(0.03, 0.032), Vector2(0.012, 0.039), Vector2(0, 0.04)], Vector3.ZERO, LullFront.BRASS, _dome)
	cylinder(0.005, 0.014, Vector3(0, 0.045, 0), LullFront.NICKEL, _dome)
	ball(0.008, Vector3(0, 0.053, 0), LullFront.NICKEL, _dome)
	handle("Ring the bell", Vector3(0.14, 0.12, 0.14), Vector3(0, 0.05, 0), func(_player: Player) -> void: ring())
	if answers:
		_voice = Voice.add_to(self, Vector3(-4.2, 0.6, 0.6))
		_voice.earshot = 14.0


func ring() -> void:
	rung += 1
	sound("desk_bell", Vector3.ZERO, -6.0)
	var tween := create_tween()
	tween.tween_property(_dome, "position:y", 0.011, 0.04)
	tween.tween_property(_dome, "position:y", 0.014, 0.12)
	if answers and rung % 3 == 0 and not _voice.is_speaking():
		await get_tree().create_timer(1.1, false).timeout
		if is_inside_tree():
			_voice.speak("jazz_front/bell_%d" % (floori(rung / 3.0 - 1.0) % 3 + 1))
