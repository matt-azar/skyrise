extends Prop
## A chrome ladder. Faces the water, +Z, with its origin on the edge.


func _ready() -> void:
	handle("Use the ladder", Vector3(0.62, 1.0, 0.24), Vector3(0, -0.45, 0.1), _on_used)
	handle("Use the ladder", Vector3(0.56, 0.75, 0.42), Vector3(0, 0.45, -0.14), _on_used)


func _on_used(player: Player) -> void:
	var in_water := player.water > player.global_position.y + 0.2
	if in_water:
		player.place(to_global(Vector3(0, 0.03, -0.72)), player.yaw, player.pitch)
		player.climbed_out.emit()
	else:
		player.place(to_global(Vector3(0, -1.2, 0.5)), player.yaw, 0.0)
	Sounds.play(self, "gym_pool_wade", Vector3(0, 0, 0.3), -6.0)
