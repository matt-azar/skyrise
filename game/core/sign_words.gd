class_name SignWords
extends Node3D
## Words in a prop's scene. Use this there and never a Label3D: floors are put together
## on the reading thread, and a Label3D asks the main thread to draw it as soon as its
## text is set. The two then work on it at once, which can crash the game.

@export var text := ""
@export var font: Font
@export var font_size := 64
@export var pixel_size := 0.001
@export var color := Color.WHITE


func _ready() -> void:
	var label := Label3D.new()
	label.text = text
	if font != null:
		label.font = font
	label.font_size = font_size
	label.pixel_size = pixel_size
	label.modulate = color
	label.outline_size = 0
	add_child(label)
