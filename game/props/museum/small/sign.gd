extends Prop
## A gallery's name in brass letters.

@export var text := ""


func _ready() -> void:
	words(text, 0.25, Vector3(0, 0.2, 0.018), Color("d8b464"), "deco")
