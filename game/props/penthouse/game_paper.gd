class_name PenthousePaper
## Papers in the game room whose words change while you play.


## Puts a document on a prop and returns it. Give it words with `write`.
static func add(parent: Node3D, text: String, at: Vector3, turn := 0.0, standing := false) -> Document:
	var paper := Document.new()
	paper.text = text
	paper.lying = not standing
	paper.position = at
	paper.rotation.y = turn
	parent.add_child(paper)
	paper.data = paper.data.duplicate(true)
	return paper


static func write(paper: Document, pages: Array, page := 0) -> void:
	paper.data["pages"] = pages
	paper.page = clampi(page, 0, pages.size() - 1)
	paper._draw_page()
