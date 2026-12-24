class_name RomeCampRemark
extends Prop
## Something with little to do but be looked at. Each use says its next line.

@export var prompt := "Look"
## Lines, with | between them.
@export var lines := ""
@export var sound_name := ""
@export var hold := Vector3(1.0, 0.7, 0.7)
@export var at := Vector3(0, 0.7, 0)

var _next := 0


func _ready() -> void:
	handle(prompt, hold, at, func(_player: Player) -> void:
		var said := lines.split("|")
		Captions.say(self, said[_next % said.size()])
		_next += 1
		if not sound_name.is_empty():
			sound(sound_name, at, -8.0, randf_range(0.95, 1.05)))
