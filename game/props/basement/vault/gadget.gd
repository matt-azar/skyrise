class_name VaultGadget
extends Prop
## Something small that makes a noise and says a line when used, each time the next.

@export var prompt := "Use"
@export var noise := "click"
@export var volume := -10.0
@export var pitch := 1.0
@export var says: Array = []
@export var size := Vector3(0.2, 0.2, 0.2)
@export var at := Vector3(0, 0.1, 0)

var _next := 0


func _ready() -> void:
	handle(prompt, size, at, func(_player: Player) -> void:
		sound(noise, at, volume, pitch)
		if not says.is_empty():
			Captions.say(self, String(says[_next % says.size()]))
			_next += 1)
