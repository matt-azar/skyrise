extends Prop
## Taking a cue from the rack is another way to start a game at the table.


func _ready() -> void:
	handle("Take a cue", Vector3(0.62, 1.5, 0.12), Vector3(0, 1.05, 0.09), func(player: Player) -> void:
		var table := get_tree().get_first_node_in_group(&"penthouse_billiards")
		if table != null:
			sound("penthouse_cue", Vector3(0, 1.0, 0.1), -16.0, 0.7)
			(table.get_node(^"Station") as PropStation).use(player))
