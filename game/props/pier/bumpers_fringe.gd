extends Prop
## Bulbs along the edge of the bumper cars' net. They run while the cars do.

@export var length := 12.6


func _ready() -> void:
	var row := PierBulbs.along(self, PackedVector3Array([Vector3(-length / 2.0, 0, 0), Vector3(length / 2.0, 0, 0)]), 0.17, Color("ffb860"), 0.0, 0.026)
	FloorManager.when_complete(_join.bind(row))


func _join(row: PierBulbs) -> void:
	var ride := get_tree().get_first_node_in_group(PierBumpersRide.GROUP) as PierBumpersRide
	if ride != null:
		ride.add_bulbs(row)
