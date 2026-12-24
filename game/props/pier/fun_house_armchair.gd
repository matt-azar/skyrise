class_name PierFunHouseArmchair
extends Seat
## The seat of a chair on the ceiling. Whoever sits in it finds the room the right way up.

var chair := Vector3(0.8, 0.95, 0.8) # The space that counts as pointing at it.


func _ready() -> void:
	Blocks.add_shape(self, "Shape", chair, Vector3(0, chair.y / 2.0 - 0.5, -0.05))
