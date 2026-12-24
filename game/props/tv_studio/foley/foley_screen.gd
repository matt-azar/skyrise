extends Prop
## A picture of the cartoon, or anything else the station has on its lines.

@export var source: StringName = &"foley"
## The little one in the booth, instead of the big one on the wall.
@export var booth := false


func _ready() -> void:
	var screen := TvScreen.make(source, Vector2(0.33, 0.186) if booth else Vector2(2.72, 1.53))
	screen.position = Vector3(-0.62, 0.985, 0.02) if booth else Vector3(0, 1.95, 0.03)
	screen.brightness = 1.1 if booth else 1.25
	add_child(screen)
