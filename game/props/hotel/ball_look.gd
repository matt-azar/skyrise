extends Prop
## Something to look at closely. Each look gives the next line.

@export var prompt := "Look closer"
@export var lines: PackedStringArray = []
@export var wide := 1.0
@export var high := 1.0
@export var deep := 0.3
@export var middle := 1.0 ## Height of the middle above the origin.
@export var sound_id := ""

var _next := 0


func _ready() -> void:
	handle(prompt, Vector3(wide, high, deep), Vector3(0, middle, 0), func(_player: Player) -> void:
		if not sound_id.is_empty():
			sound(sound_id, Vector3(0, middle, 0), -12.0)
		if not lines.is_empty():
			Captions.say(self, lines[_next % lines.size()])
			_next += 1)
