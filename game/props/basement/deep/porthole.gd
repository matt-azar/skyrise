class_name DeepPorthole
extends Prop
## A round window at the foot of the great cistern.

var knocks := 0


func _ready() -> void:
	handle("Knock on the glass", Vector3(1.3, 1.3, 0.3), Vector3(0, 1.75, 0.35), _on_used)
	# Barely enough light in the water to see the nearest columns.
	lamp(Vector3(0, 1.9, -1.6), Color("6fa898"), 1.3, 11.0)
	loop("loop_deep_cistern", Vector3(0, 1.7, -0.5), -14.0, 9.0).play()


func _on_used(_player: Player) -> void:
	knocks += 1
	sound("deep_knock", Vector3(0, 1.75, 0), -4.0)
	fact("deep_porthole")
