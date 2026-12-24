extends Prop
## A bar stool. One of them is warm.

@export var warm := false

var _said := false


func _ready() -> void:
	if not warm:
		return
	var seat := get_node_or_null(^"Seat1") as Seat
	if seat == null:
		return
	seat.used.connect(func(_player: Player) -> void:
		if not _said:
			_said = true
			Captions.say(self, "The seat is warm."))
