extends Prop
## A brass ladder. It faces the water, +Z, with its origin on the edge.


func _ready() -> void:
	handle("Use the ladder", Vector3(0.62, 1.0, 0.24), Vector3(0, -0.45, 0.12), _on_used)
	handle("Use the ladder", Vector3(0.56, 0.78, 0.44), Vector3(0, 0.46, -0.14), _on_used)


func _on_used(player: Player) -> void:
	if player.water > player.global_position.y + 0.2:
		player.place(to_global(Vector3(0, 0.03, -0.8)), player.yaw, player.pitch)
		player.climbed_out.emit()
	else:
		player.place(to_global(Vector3(0, -1.3, 0.6)), player.yaw, 0.0)
	sound("gym_pool_wade", Vector3(0, 0, 0.3), -6.0)
