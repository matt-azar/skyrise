extends Prop
## Lettering on a poster or a wall emblem, and what a poster says up close.

@export var title := "TOP FLOOR"
@export var line := ""
@export var title_height := 0.24
@export var title_size := 0.1
@export var line_height := 0.115
@export var line_size := 0.045
@export var front := 0.045 # How far out the lettering stands.


func _ready() -> void:
	words(title, title_size, Vector3(0, title_height, front), QuizSet.CREAM * 0.92, "deco")
	if not line.is_empty():
		words(line, line_size, Vector3(0, line_height, front), Color("#e8a060"), "sign")
