extends Prop
## The hum of a hall or a room, from one point.

@export var tone := "loop_school_hall"
@export var volume := -20.0
@export var reach := 16.0


func _ready() -> void:
	var speaker := loop(tone, Vector3.ZERO, volume, reach)
	speaker.unit_size = 6.0
	speaker.play(randf() * 4.0)
