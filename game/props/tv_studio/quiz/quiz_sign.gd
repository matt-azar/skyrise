extends Prop
## Lettering on a poster or a wall emblem, and what a poster says up close.

@export var title := "TOP FLOOR"
@export var line := ""
@export var title_at := Vector3(0, 0.3, 0.03)
@export var title_size := 0.16
@export var line_at := Vector3(0, 0.16, 0.03)
@export var line_size := 0.05


func _ready() -> void:
	words(title, title_size, title_at, QuizSet.CREAM * 0.92, "deco")
	if not line.is_empty():
		words(line, line_size, line_at, Color("#e8a060"), "sign")
