extends Prop
## A plastic sign with white letters, screwed to a wall.

@export var text := ""
@export var size := Vector2(1.0, 0.2)
@export var points := 0.0
@export var color := "#2f5250 r0.45"


func _ready() -> void:
	rounded(Vector3(size.x, size.y, 0.018), 0.006, Vector3(0, size.y / 2.0, 0.009), color)
	var high := points if points > 0.0 else size.y * 0.42
	words(text, high * 1.35, Vector3(0, size.y / 2.0, 0.0192), Color("efe7d0"), "sign")
