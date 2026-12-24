class_name HauntedDrain
extends Prop
## A drain in the floor. Kneel and listen.

var _busy := false


func _ready() -> void:
	loop("loop_haunted_lab_drip", Vector3(0, -0.2, 0), -14.0, 9.0).autoplay = true
	(get_child(get_child_count() - 1) as AudioStreamPlayer3D).play()
	handle("Listen at the drain", Vector3(0.4, 0.1, 0.4), Vector3(0, 0.03, 0), func(_by: Player) -> void:
		if _busy:
			return
		_busy = true
		sound("haunted_lab_drain", Vector3.ZERO, -13.0)
		Captions.say(self, "Somebody is humming, a long way down.", 5.0)
		get_tree().create_timer(5.5).timeout.connect(func() -> void: _busy = false))
