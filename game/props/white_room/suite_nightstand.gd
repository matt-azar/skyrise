extends WhiteRoomDrawers
## A nightstand with two drawers. `text` puts something to read in the top one.

@export var text := ""


func _make_drawers() -> void:
	var top := drawer(Vector2(0.44, 0.16), 0.32, Vector3(0, 0.525, 0.2))
	drawer(Vector2(0.44, 0.16), 0.32, Vector3(0, 0.355, 0.2))
	if text.is_empty():
		return
	var paper := Document.new()
	paper.name = "Station"
	paper.text = text
	top.add_child(paper)
	paper.position = Vector3(0, -0.055, -0.15)
	paper.rotation.y = 0.06
