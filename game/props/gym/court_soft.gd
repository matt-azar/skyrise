extends Prop
## Wall pads. Balls that hit them drop.


func _ready() -> void:
	add_to_group(GymBall.SOFT)
