extends Prop
## A brass plate in the floor with a few words.

@export var text := "20 FEET"


func _ready() -> void:
	var made := BowlingAssembly.new()
	made.text(text, 0.06, Vector3(0, 0.0045, 0.0), "#2a2622 r0.8", "sign", Vector3(-90, 0, 0))
	part(made.build(), Vector3.ZERO)
