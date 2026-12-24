class_name DeepPorthole
extends Prop
## A round window at the foot of the great cistern. Knock, and something may look in.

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
	var thing := get_parent().get_node_or_null(^"Thing") as DeepThing
	if knocks == 2 and thing != null:
		thing.pass_by()
		thing.passing = DeepThing.LAPS * 0.72 # Not far from here.
	if knocks == 3:
		var tween := create_tween()
		tween.tween_interval(3.0)
		await tween.finished
		if is_inside_tree():
			for i: int in 3:
				sound("deep_knock", Vector3(0, 1.4, -1.0), -12.0, 0.6)
				var gap := create_tween()
				gap.tween_interval(0.5)
				await gap.finished
			Captions.say(self, "Three knocks, from the other side.")
