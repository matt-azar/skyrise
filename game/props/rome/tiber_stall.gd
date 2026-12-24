extends Prop
## The laurel seller's stall: paper wreaths for the feast. Take one, wear it, bring it back or don't.


func _ready() -> void:
	for i: int in 4:
		var wreath := RomeTiberWreath.leaves(false)
		add_child(wreath)
		wreath.position = [Vector3(-0.55, 0.93, 0.1), Vector3(-0.52, 0.975, 0.08), Vector3(-0.18, 0.93, 0.14), Vector3(-0.56, 1.02, 0.11)][i]
		wreath.rotation.y = i * 1.3
		Blocks.light_from_probes(wreath)
	for i: int in 3:
		var hung := RomeTiberWreath.leaves(false)
		add_child(hung)
		hung.position = Vector3(-0.6 + 0.6 * i, 1.74, -0.36)
		hung.rotation = Vector3(PI / 2.0, 0, 0)
		hung.scale = Vector3.ONE * 1.5
		Blocks.light_from_probes(hung)
	handle("Take a paper laurel", Vector3(0.7, 0.3, 0.45), Vector3(-0.38, 1.0, 0.12), func(player: Player) -> void:
		sound("page", Vector3(-0.38, 1.0, 0.12), -8.0)
		Hands.of(player).take(RomeTiberWreath.held(false)))
