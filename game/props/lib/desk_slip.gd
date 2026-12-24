class_name LibDeskSlip
extends Control
## A call slip: what a reader sends down in the book lift. `LibDeskSlip.make(entry)` gives one
## to carry, whose id is "call_slip:" and the book's.

const DOTS := Vector2i(760, 480)
const SIZE := Vector2(0.127, 0.08)

var entry: Dictionary = {}
var reader := ""
var is_refused := false


static func make(about: Dictionary, refused := false) -> Held:
	var held := Held.new(StringName("call_slip:" + String(about.get("id", ""))), "Call slip for " + String(about.get("title", "a book")), Vector3(SIZE.x, 0.01, SIZE.y))
	held.data["book"] = String(about.get("id", ""))
	held.mass = 0.03
	held.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.15, 0)), Vector3(0.14, -0.17, -0.34))
	var face: Control = (load("res://game/props/lib/desk_slip.gd") as GDScript).new()
	face.set(&"entry", about)
	face.set(&"is_refused", refused)
	face.size = DOTS
	var sheet := SubViewport.new()
	sheet.size = DOTS
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	sheet.add_child(face)
	held.add_child(sheet)
	var paper := MeshInstance3D.new()
	paper.mesh = LibDeskPaper.quad(sheet, SIZE)
	paper.rotation.x = -PI / 2.0
	paper.position.y = 0.002
	held.add_child(paper)
	return held


func _draw() -> void:
	LibDeskPaper.ground(self, Color("c9d3c4"), 77)
	var green := Color("2f4b41")
	draw_string(Lettering.font("serif_bold"), Vector2(0, 58), "THE LANTHORN LIBRARY", HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, green)
	draw_string(Lettering.font("serif_italic"), Vector2(0, 98), "Please send up", HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, green)
	var y := 172.0
	for row: Array in [["Mark", entry.get("mark", "")], ["Title", entry.get("title", "")], ["Author", LibBooks.author(entry)], ["Reader", reader if not reader.is_empty() else "waiting at the desk"]]:
		draw_string(Lettering.font("serif"), Vector2(36, y), row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, green)
		draw_line(Vector2(130, y + 8), Vector2(size.x - 36, y + 8), Color(green, 0.5), 1.5)
		var points := 50
		while points > 24 and Lettering.font("hand").get_string_size(row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > size.x - 190:
			points -= 2
		LibDeskPaper.ink(self, row[1], Vector2(142, y - 2), points, Color("26304a"))
		y += 76
	if is_refused:
		LibDeskPaper.stamped(self, PackedStringArray(["OUT"]), Vector2(size.x * 0.68, 250), Vector2(300, 150), LibDeskPaper.INKS[1], 0, -0.16, 5)
