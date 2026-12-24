extends Prop
## Words on a sign, a tablet or a wall. `veiled` ones only show in spirit light.

@export var title := ""
@export_multiline var text := ""
@export_multiline var small := ""
@export var height := 0.05
@export var font := "serif_bold"
@export var color := "2a2226"
@export var veiled := false


func _ready() -> void:
	var tint := Color(color)
	var front := 0.012 if veiled else 0.045
	var lines := text.count("\n") + 1
	var y := 0.0
	if not title.is_empty():
		words(title, height * 1.25, Vector3(0, 0.32, front), Color("c9a45c"), "deco")
		y = -0.07
	elif not small.is_empty():
		y = 0.1
		words(small, height * 0.72, Vector3(0, y - lines * height * 0.6 - 0.09, front - 0.01), tint, "serif")
		front -= 0.01
	var label := words(text, height, Vector3(0, y, front), tint, font)
	if veiled:
		label.shaded = false
		HauntedVeil.over(label)
