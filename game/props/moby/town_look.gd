class_name MobyTownLook
extends Prop
## Something to look at, taste or knock on: a line of words, and perhaps a sound.

@export var prompt := "Look"
@export var text := ""
@export var size := Vector3(0.3, 0.3, 0.3)
@export var noise := ""


func _ready() -> void:
	handle(prompt, size, Vector3.ZERO, func(_player: Player) -> void:
		if not noise.is_empty():
			sound(noise, Vector3.ZERO, -8.0, randf_range(0.95, 1.06))
		Captions.say(self, text))
