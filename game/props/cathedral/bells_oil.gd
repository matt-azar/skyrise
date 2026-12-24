extends Prop
## The clock's oil can. A drop on the pivots makes it tick more softly for a while.


func _ready() -> void:
	handle("Oil the pivots", Vector3(0.16, 0.24, 0.16), Vector3(0, 0.1, 0), func(_player: Player) -> void:
		var clock := get_tree().get_first_node_in_group(CathedralBellsClock.GROUP) as CathedralBellsClock
		sound("cathedral_bells_oil", Vector3(0, 0.1, 0), -6.0)
		if clock != null:
			clock.oil()
		Captions.say(self, "One drop to a pivot. It ticks a little softer."))
