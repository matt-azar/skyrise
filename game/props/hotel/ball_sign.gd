extends Prop
## Words on a board. The origin is the middle of the lettering, facing +Z.

@export_multiline var text := ""
@export var letters := 0.05 ## Height in metres.
@export var ink := "2a2018"
@export var out := 0.004


func _ready() -> void:
	words(text, letters, Vector3(0, 0.17 if out > 0.01 else 0.0, out), Color(ink), "deco")
