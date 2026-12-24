extends PenthouseKitchenProp
## A little silver bell that brings the kitchen, if anybody is in it.

var _rung := 0


func _ready() -> void:
	var bell := pivot(Vector3.ZERO)
	show_mesh(PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0.026, 0), Vector2(0.034, 0.002), Vector2(0.034, 0.006), Vector2(0.026, 0.016), Vector2(0.022, 0.036), Vector2(0.012, 0.048), Vector2(0.005, 0.05), Vector2(0.005, 0.058), Vector2(0, 0.058)], PenthouseLarder.SILVER, 28), Vector3.ZERO],
		[PenthouseLarder.turned([Vector2(0, 0.055), Vector2(0.007, 0.057), Vector2(0.009, 0.075), Vector2(0.006, 0.1), Vector2(0.009, 0.108), Vector2(0, 0.116)], "#22160e r0.3", 16), Vector3.ZERO]]), Vector3.ZERO, bell)
	handle("Ring for service", Vector3(0.1, 0.14, 0.1), Vector3(0, 0.06, 0), func(_player: Player) -> void:
		sound("penthouse_kitchen_bell", Vector3.ZERO, -6.0, randf_range(0.99, 1.02))
		var shake := create_tween()
		for i: int in 5:
			shake.tween_property(bell, "rotation:z", 0.35 if i % 2 else -0.35, 0.07)
			shake.parallel().tween_property(bell, "position:y", 0.03, 0.07)
		shake.tween_property(bell, "rotation:z", 0.0, 0.1)
		shake.parallel().tween_property(bell, "position:y", 0.0, 0.1)
		get_tree().call_group(&"penthouse_bell_board", &"ring", "dining")
		_rung += 1
		await pause(1.6)
		if is_inside_tree() and _rung % 2 == 1:
			Captions.say(self, "A flag drops in the kitchen. Nothing else does."))
