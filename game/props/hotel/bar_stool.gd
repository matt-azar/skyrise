extends Prop
## A bar stool. One of them is always warm.

@export var warm := false

const REMARKS: PackedStringArray = ["The seat is warm.", "Still warm.", "Warm. You were gone for a while.", "Warm, as if nobody had moved."]

var _times := 0


func _ready() -> void:
	if not warm:
		return
	var seat := get_node_or_null(^"Seat1") as Seat
	if seat == null:
		return
	seat.used.connect(func(_player: Player) -> void:
		Captions.say(self, REMARKS[mini(_times, REMARKS.size() - 1)])
		_times += 1)
