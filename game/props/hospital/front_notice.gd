extends Prop
## A small enamel plate with a line or two on it.

@export_multiline var text := ""
@export var height := 0.03


func _ready() -> void:
	words(text, height, Vector3(0, 0.12, 0.0145), Color("ece9de"), "sign")
