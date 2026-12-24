class_name MobyTownSnowballs
extends Prop
## A heap of clean snow with a few snowballs already made, by somebody who has gone in.


func _ready() -> void:
	handle("Make snowballs", Vector3(0.9, 0.42, 0.66), Vector3(0, 0.2, 0), func(player: Player) -> void:
		sound("moby_town_pack", Vector3(0, 0.3, 0), -8.0, randf_range(0.95, 1.08))
		MobyTownSnowball.hold(player))
