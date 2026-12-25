extends Prop
## A towel left folded on block 2.


func _ready() -> void:
	var towel := GymPoolGear.towel()
	towel.position = Vector3(0, 0.71, 0.02)
	towel.rotation.x = deg_to_rad(-9)
	add_child(towel)
	Blocks.light_from_probes(towel)
	handle("Take the towel", Vector3(0.34, 0.1, 0.12), Vector3(0, 0.75, 0.2), func(player: Player) -> void:
		if towel.visible:
			towel.hide()
			Hands.of(player).take(GymPoolGear.towel()))
