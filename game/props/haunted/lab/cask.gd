class_name HauntedCask
extends Prop
## The Amontillado. It is empty.

var _tap: Node3D


func _ready() -> void:
	_tap = pivot(Vector3(0, 0.66, 0.92))
	box(Vector3(0.09, 0.012, 0.014), Vector3(0, 0.03, 0), "haunted_brass", _tap)
	cylinder(0.006, 0.04, Vector3(0, 0.015, 0), "haunted_brass", _tap)
	handle("Try the Amontillado", Vector3(0.3, 0.3, 0.3), Vector3(0, 0.62, 0.92), func(_by: Player) -> void:
		sound("bowling_bar_dial", _tap.position, -12.0)
		var turn := create_tween()
		turn.tween_property(_tap, ^"rotation:y", PI / 2.0, 0.3)
		turn.tween_interval(1.4)
		turn.tween_property(_tap, ^"rotation:y", 0.0, 0.3)
		Captions.say(self, "The cask is empty."))
	handle("Knock on the cask", Vector3(1.0, 0.7, 0.16), Vector3(0, 1.35, 0.8), func(_by: Player) -> void:
		sound("hotel_knock", Vector3(0, 1.2, 0.8), -8.0, 0.7)
		Captions.say(self, "It sounds hollow."))
