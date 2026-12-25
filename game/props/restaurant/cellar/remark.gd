class_name RestCellarRemark
extends Prop
## Something that is only looked at or handled for a moment, with a line about it if there is one.

@export var prompt := "Look"
@export var size := Vector3(0.3, 0.3, 0.3)
@export var at := Vector3.ZERO
@export var lines: Array = []
@export var noise := "page"

var _next := 0


func _ready() -> void:
	handle(prompt, size, at, func(_player: Player) -> void:
		sound(noise, at, -12.0)
		if not lines.is_empty():
			Captions.say(self, String(lines[_next % lines.size()]))
			_next += 1)
