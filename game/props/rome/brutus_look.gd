extends Prop
## Something with a word or two to say about it. Each look gives the next line.

@export var prompt := "Look"
@export var lines: Array = []
@export var size := Vector3(0.4, 0.4, 0.2)
@export var at := Vector3.ZERO
@export var noise := ""

var _next := 0


func _ready() -> void:
	handle(prompt, size, at, func(_player: Player) -> void:
		if not noise.is_empty():
			sound(noise, at, -10.0)
		Captions.say(self, String(lines[_next % lines.size()]))
		_next += 1)
