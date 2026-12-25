class_name CathedralCryptLook
extends Prop
## Something to look at closely. It answers with a line, or several in turn.

@export var prompt := "Look closer"
@export var says: Array = []
@export var at := Vector3.ZERO
@export var size := Vector3(0.4, 0.4, 0.2)
@export var plays := ""
@export var loud := -10.0

var _next := 0


func _ready() -> void:
	handle(prompt, size, at, func(_player: Player) -> void:
		if not plays.is_empty():
			sound(plays, at, loud, randf_range(0.95, 1.05))
		if not says.is_empty():
			Captions.say(self, String(says[_next % says.size()]))
			_next += 1)
