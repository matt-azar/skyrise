extends Prop
## Lettering for a wall.

@export var text := ""
@export var height := 0.1
@export var font := "round"
@export var color := "f0dca8"


func _ready() -> void:
	words(text, height, Vector3.ZERO, Color(color), font)
