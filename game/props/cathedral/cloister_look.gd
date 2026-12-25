extends Prop
## A thing with a few words to say about itself, one after another.

@export var prompt := "Look"
@export var at := Vector3(0, 0.2, 0)
@export var area := Vector3(0.3, 0.4, 0.3)
@export var lines: Array = []
@export var noise := ""

var _next := 0


func _ready() -> void:
	handle(prompt, area, at, func(_player: Player) -> void:
		Captions.say(self, String(lines[_next % lines.size()]))
		_next += 1
		if not noise.is_empty():
			sound(noise, at, -8.0))
