class_name LibChildrenSign
extends Prop
## A painted oak board with a letter or a few words. Faces +Z, from the middle of its back.

@export var letter := ""
@export var title := "Children's Room"
@export var line := ""
@export var wide := 0.96


func _ready() -> void:
	var high := 0.26
	box(Vector3(wide, high, 0.022), Vector3(0, 0, 0.011), "lib_oak_loose")
	box(Vector3(wide - 0.035, high - 0.035, 0.004), Vector3(0, 0, 0.0232), "#22355c r0.6")
	var left := 0.0
	if not letter.is_empty():
		words(letter, 0.2, Vector3(-wide / 2 + 0.13, 0.0, 0.0262), Color("d9b25c"), "serif_bold")
		box(Vector3(0.004, high - 0.08, 0.001), Vector3(-wide / 2 + 0.235, 0, 0.0258), "#c39a4a r0.5")
		left = 0.115
	words(title, 0.068, Vector3(left, 0.032 if not line.is_empty() else 0.0, 0.0262), Color("f0e2bd"), "serif_bold")
	if not line.is_empty():
		words(line, 0.034, Vector3(left, -0.052, 0.0262), Color("d9b25c"), "serif_italic")
