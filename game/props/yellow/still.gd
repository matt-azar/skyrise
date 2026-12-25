extends YellowProp
## A thing that only stands there. `model` says which.

@export var model := ""


func _ready() -> void:
	piece(model)
