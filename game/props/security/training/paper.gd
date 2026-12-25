extends Node3D
## An examination paper on a desk.

@export var text := ""


func _ready() -> void:
	var paper := Document.new()
	paper.name = "Document"
	paper.text = text
	add_child(paper)
