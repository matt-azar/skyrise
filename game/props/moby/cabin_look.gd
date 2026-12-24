class_name MobyCabinLook
extends Prop
## Something to look at, tap or try. Each use says the next line and makes a sound.

@export var prompt := "Look"
@export var size := Vector3(0.3, 0.3, 0.3)
@export var at := Vector3(0, 1, 0)
@export var lines: PackedStringArray = []
@export var noise := ""
@export var volume := -8.0
@export var pitch := 1.0
## A small oil flame, if not zero.
@export var flame := Vector3.ZERO

var _next := 0


func _ready() -> void:
	if flame != Vector3.ZERO:
		MobyCabinKit.flame(self, flame)
	if lines.is_empty():
		return
	handle(prompt, size, at, func(_player: Player) -> void:
		if not noise.is_empty():
			sound(noise, at, volume, pitch * randf_range(0.96, 1.04))
		Captions.say(self, lines[_next % lines.size()])
		_next += 1)
