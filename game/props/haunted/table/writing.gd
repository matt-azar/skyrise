extends Prop
## Handwriting that only the spirit lantern shows. In floor data, set `text`.

@export_multiline var text := ""
@export var height := 0.14


func _ready() -> void:
	var glow := pivot(Vector3(0, 0, 0.006))
	words(text, height, Vector3.ZERO, Color(0.62, 1.0, 0.8), "hand", glow)
	HauntedVeil.over(glow)
