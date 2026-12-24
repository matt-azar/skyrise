extends Prop
## Something small to touch, that makes a sound and says a line: each `says` in turn.

@export var prompt := "Look"
@export var noise := "moby_works_take"
@export var says := PackedStringArray()
@export var size := Vector3(0.4, 0.4, 0.4)
@export var at := Vector3(0, 0.4, 0)
@export var pitch := 1.0

var _next := 0


func _ready() -> void:
	handle(prompt, size, at, func(_player: Player) -> void:
		sound(noise, at, -4.0, pitch)
		if says.size() > 0:
			Captions.say(self, says[_next % says.size()])
			_next += 1)
