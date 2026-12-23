extends Prop
## Raised brass words on a wall.

@export var text := ""
@export var tall := 0.3
@export var font := "deco"


func _ready() -> void:
	words(text, tall, Vector3(0, 0, 0.012), Color("d9b468"), font)
	words(text, tall, Vector3(0.006, -0.006, 0.004), Color("20160a"), font)
