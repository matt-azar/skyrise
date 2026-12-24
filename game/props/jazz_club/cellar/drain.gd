extends Prop
## The drain in the middle of the floor. It takes the glass and the spills.


func _ready() -> void:
	handle("Listen at the drain", Vector3(0.46, 0.08, 0.46), Vector3(0, 0.03, 0), func(_by: Player) -> void:
		sound("jazz_cellar_drain", Vector3(0, -0.2, 0), -4.0, randf_range(0.93, 1.05))
		Captions.say(self, "Water is running far below."))
	FloorManager.when_complete(func() -> void:
		if is_inside_tree():
			loop("loop_aquarium_drips", Vector3.ZERO, -20.0, 7.0).play())
