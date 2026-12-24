class_name HauntedDrain
extends Prop
## A drain in the floor. Kneel and listen.

const HEARD: Array[String] = ["Somebody a long way down is humming.", "They stop. Then they start again, a little nearer.", "You hum the next bar. They finish it."]

var _next := 0
var _busy := false


func _ready() -> void:
	loop("loop_haunted_lab_drip", Vector3(0, -0.2, 0), -14.0, 9.0).autoplay = true
	(get_child(get_child_count() - 1) as AudioStreamPlayer3D).play()
	handle("Listen at the drain", Vector3(0.4, 0.1, 0.4), Vector3(0, 0.03, 0), func(_by: Player) -> void:
		if _busy:
			return
		_busy = true
		sound("haunted_lab_drain", Vector3.ZERO, -4.0, 1.0 + 0.06 * _next)
		Captions.say(self, HEARD[_next], 5.0)
		_next = mini(_next + 1, HEARD.size() - 1)
		get_tree().create_timer(5.5).timeout.connect(func() -> void: _busy = false))
