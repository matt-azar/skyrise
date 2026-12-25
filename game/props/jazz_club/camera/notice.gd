class_name LullCameraNotice
extends Prop
## Something that only has a few words to say when looked into: a coat's pocket, a shelf of
## bottles, a box of paper. Each use gives the next line.

@export var prompt := "Look"
@export var lines: Array[String] = []
@export var size := Vector3(0.3, 0.3, 0.3)
@export var at := Vector3(0, 0.15, 0)
@export var noise := ""

var _next := 0


func _ready() -> void:
	handle(prompt, size, at, func(_by: Player) -> void:
		if not noise.is_empty():
			sound(noise, at, -12.0)
		Captions.say(self, lines[_next % lines.size()])
		_next += 1)
