extends Prop
## A lounger with a towel folded over its foot.

var _towel: Held


func _ready() -> void:
	_towel = GymPoolGear.towel()
	_towel.position = Vector3(0, 0.348, 0.6)
	add_child(_towel)
	Blocks.light_from_probes(_towel)
	handle("Take the towel", Vector3(0.34, 0.14, 0.34), Vector3(0, 0.4, 0.6), _on_used)


func _on_used(player: Player) -> void:
	sound("gym_pool_towel", Vector3(0, 0.4, 0.6), -12.0, 1.3)
	if not _towel.visible and Hands.has(self, "towel"):
		Hands.of(player).discard()
		_towel.show()
	elif _towel.visible:
		_towel.hide()
		Hands.of(player).take(GymPoolGear.towel())
