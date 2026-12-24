class_name LabFrontLedger
extends Document
## The bench's ledger: Miss Crane's weighings, and then the player's.

const LINES := 9
const KEPT := 45

## [name, grams, whether it is less than before]
var entries: Array = []

var _printed: Array = []


func _ready() -> void:
	super()
	_printed = (data.pages as Array).duplicate()
	data = data.duplicate(true)
	var cover := MeshInstance3D.new()
	var shape := size()
	cover.mesh = LabFrontKit.join([[Blocks.rounded_mesh(Vector3(shape.x + 0.02, 0.008, shape.y + 0.02), 0.003, "#4b3a2a r0.7"), LabFrontKit.at(0, -0.029, 0)],
		[Blocks.box_mesh(Vector3(shape.x, 0.024, shape.y), "#ddd3b8 r0.95"), LabFrontKit.at(0, -0.013, 0)]])
	add_child(cover)
	Blocks.light_from_probes(self)


func write(what: String, grams: int, less := false) -> void:
	entries.append([what, grams, less])
	if entries.size() > KEPT:
		entries = entries.slice(-KEPT)
	rewrite()
	page = (data.pages as Array).size() - 1
	_draw_page()


func rewrite() -> void:
	var pages := _printed.duplicate()
	for first: int in range(0, entries.size(), LINES):
		var blocks: Array = [{"title": "Weighings", "points": 54}, {"small": "Entered by:  ____________"}, {"line": true}]
		for entry: Array in entries.slice(first, first + LINES):
			blocks.append({"hand": "%s, %d g%s" % [entry[0], int(entry[1]), ".  Less again" if bool(entry[2]) else ""], "points": 50})
		pages.append(blocks)
	data["pages"] = pages
	page = mini(page, pages.size() - 1)
	_draw_page()
