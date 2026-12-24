extends Prop
## A few painted words. Facing +Z, centered on the origin.

@export var text := ""
@export var font := "round"
@export var height := 0.06
@export var color := Color("3a2a20")


func _ready() -> void:
	words(text, height, Vector3.ZERO, color, font)
