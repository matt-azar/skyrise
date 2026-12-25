extends Prop
## The lectern: a gull that carries the book on its back. The page can be read.

@export var text := "cathedral_choir/psalm"


func _ready() -> void:
	var slope := pivot(Vector3(0, 1.262, 0.115))
	slope.rotation.x = deg_to_rad(28 - 90)
	rounded(Vector3(0.46, 0.31, 0.012), 0.005, Vector3(0, 0, 0.006), "#4a2c1e r0.6", slope)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.215, 0.285, 0.022), 0.008, Vector3(side * 0.109, 0, 0.018), "#d8cba6 r0.95", slope)
	box(Vector3(0.012, 0.34, 0.001), Vector3(0.012, -0.02, 0.0305), "cathedral_choir_blue", slope)
	var page := Document.new()
	page.text = text
	page.lying = false
	page.position = Vector3(0.112, 0.0, 0.031)
	slope.add_child(page)
