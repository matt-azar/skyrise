class_name HauntedWhispers
extends Prop
## Water dripping somewhere in the catacombs, a long way apart.

const PLACE := "catacombs"

var _next := 15.0


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_next = randf_range(25.0, 60.0)
	var house := HauntedHouse.of(self)
	if house == null or house.player_place() != PLACE:
		return
	var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 5.0
	sound("haunted_under_water", to_local(house.player().global_position + way), -26.0, randf_range(0.9, 1.1))
