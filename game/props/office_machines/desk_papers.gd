extends Prop
## Papers on a desk. The top sheet of the stack can be taken.


func _ready() -> void:
	handle("Take a sheet of paper", Vector3(0.24, 0.05, 0.32), Vector3(-0.12, 0.02, -0.12), func(player: Player) -> void:
		sound("page", Vector3.ZERO, -10.0, 1.2)
		Hands.of(player).take(OfficeSheet.blank()))
