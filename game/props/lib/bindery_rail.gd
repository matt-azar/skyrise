extends Prop
## The rail where marbled sheets dry: two of Wren's, and the player's as they are made.

const PLACES := 4
const SHEET := Vector2(0.3, 0.4)
const STOCK: Array[String] = ["marble_bouquet", "marble_peacock", "marble_garnet", "marble_vein"]

var _sheets: Array[MeshInstance3D] = []


func _ready() -> void:
	for i: int in PLACES:
		var quad := QuadMesh.new()
		quad.size = SHEET
		quad.center_offset = Vector3(0, -SHEET.y / 2.0, 0)
		var sheet := part(quad, Vector3((i - 1.5) * 0.36, 0.032, 0.022))
		sheet.rotation.x = 0.02
		_sheets.append(sheet)
	handle("Look at the marbled sheets", Vector3(1.4, 0.44, 0.06), Vector3(0, -0.18, 0.03), func(_player: Player) -> void:
		var mine: int = (LibBinderyJob.shop(self).get("papers", []) as Array).size()
		Captions.say(self, "Wren's, all of them. There is room for yours." if mine == 0 else ("One of these is yours, still damp." if mine == 1 else "The left ones are yours. You are getting better."), 3.0))
	var library := Lanthorn.of(self)
	if library != null:
		library.restored.connect(_show)
		library.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"bindery":
				_show())
	_show()


func _show() -> void:
	var mine: Array = LibBinderyJob.shop(self).get("papers", [])
	for i: int in PLACES:
		(_sheets[i].mesh as QuadMesh).material = LibBinderyPaper.of(String(mine[i]) if i < mine.size() else STOCK[i])
