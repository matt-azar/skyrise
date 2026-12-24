extends Prop
## Spoiled copy paper, which is what paper airplanes are made of.

const MOST := 14


func _ready() -> void:
	handle("Fold a paper airplane", Vector3(0.26, 0.1, 0.32), Vector3(0, 0.05, 0), func(player: Player) -> void:
		sound("page", Vector3.ZERO, -6.0, 1.3)
		var old := get_tree().get_nodes_in_group(PaperPlane.GROUP)
		if old.size() >= MOST: # Somebody clears up.
			old[0].queue_free()
		Hands.of(player).take(PaperPlane.make()))
