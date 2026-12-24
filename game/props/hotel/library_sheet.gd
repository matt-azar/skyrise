class_name HotelSheet
extends Control
## Paper with words on it, letter by letter, as a typewriter or a pen leaves
## them. It draws itself for a SubViewport, and `make` turns it into a sheet to
## carry, read and post.

const PIXELS := 640
## Letters across, lines down, and the paper's size, by kind of paper.
const KINDS: Dictionary[String, Dictionary] = {
	"typed": {"columns": 40, "rows": 24, "size": Vector2(0.21, 0.28), "font": "typed", "top": 0.17, "paper": "ece6d4", "ink": "24231f"},
	"note": {"columns": 34, "rows": 13, "size": Vector2(0.15, 0.2), "font": "hand", "top": 0.24, "paper": "f0ead9", "ink": "25356b"},
	"postcard": {"columns": 24, "rows": 7, "size": Vector2(0.15, 0.1), "font": "hand", "top": 0.12, "paper": "efe6cf", "ink": "25356b"},
}

var kind := "typed"
var lines := PackedStringArray([""])


static func pixels_of(what: String) -> Vector2i:
	var shape: Vector2 = KINDS[what].size
	return Vector2i(PIXELS, roundi(PIXELS * shape.y / shape.x))


static func columns_of(what: String) -> int:
	return KINDS[what].columns


static func rows_of(what: String) -> int:
	return KINDS[what].rows


## Adds a letter, starting a new line when the line is full. "\n" and "\b" work.
## Returns false if the paper has no room.
static func type(onto: PackedStringArray, letter: String, what: String) -> bool:
	if onto.is_empty():
		onto.append("")
	var last := onto.size() - 1
	if letter == "\b":
		if not onto[last].is_empty():
			onto[last] = onto[last].left(-1)
		elif last > 0:
			onto.remove_at(last)
		return true
	if letter == "\n":
		if onto.size() >= rows_of(what):
			return false
		onto.append("")
		return true
	if onto[last].length() >= columns_of(what):
		if onto.size() >= rows_of(what):
			return false
		var carried := ""
		var space := onto[last].rfind(" ")
		if letter != " " and space > columns_of(what) / 2 and what != "typed": # A pen takes the word along.
			carried = onto[last].substr(space + 1)
			onto[last] = onto[last].left(space)
		onto.append(carried)
		last += 1
		if letter == " ":
			return true
	onto[last] += letter
	return true


func _init(what: String, words: PackedStringArray) -> void:
	kind = what
	lines = words
	size = Vector2(pixels_of(kind))


func _draw() -> void:
	var how := KINDS[kind]
	var ink := Color(String(how.ink))
	draw_rect(Rect2(Vector2.ZERO, size), Color(String(how.paper)))
	var margin := 56.0
	var width := size.x - margin * 2.0
	if kind == "postcard":
		draw_rect(Rect2(size.x * 0.58, 30, 2, size.y - 60), Color("8a7a5a"))
		draw_rect(Rect2(size.x - 100, 28, 72, 86), Color("7a2a22"), false, 3.0)
		draw_string(Lettering.font("deco"), Vector2(size.x - 92, 80), "2 c", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("7a2a22"))
		for i: int in 3:
			draw_rect(Rect2(size.x * 0.62, 190 + i * 62, size.x * 0.33, 2), Color("b0a484"))
		draw_string(Lettering.font("deco"), Vector2(size.x * 0.62, 176), "The Evenholm", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("8a7a5a"))
		width = size.x * 0.5
		margin = 30.0
	elif kind == "note":
		draw_string(Lettering.font("deco"), Vector2(0, 74), "THE EVENHOLM", HORIZONTAL_ALIGNMENT_CENTER, size.x, 44, Color("8a6a2c"))
		draw_string(Lettering.font("serif"), Vector2(0, 108), "Forty-odd blocks from anywhere", HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Color("8a7a5a"))
		draw_rect(Rect2(size.x / 2.0 - 60, 124, 120, 2), Color("8a6a2c"))
	else:
		draw_string(Lettering.font("deco"), Vector2(margin, 56), "The Evenholm  Writing Room", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("8a6a2c"))
	var top: float = how.top * size.y
	var step := (size.y - top - 30.0) / float(how.rows)
	var font := Lettering.font(String(how.font))
	var pitch := width / float(how.columns)
	for row: int in lines.size():
		var at := Vector2(margin, top + step * (row + 0.7))
		if kind != "typed":
			draw_string(font, at, lines[row], HORIZONTAL_ALIGNMENT_LEFT, width + 24, int(step * 0.86), ink)
			continue
		for i: int in lines[row].length():
			# Each letter lands a little differently, always the same way.
			var luck := hash([row, i, lines[row][i]])
			var off := Vector2((luck & 7) - 3.5, ((luck >> 3) & 7) - 3.5) * 0.25
			draw_string(font, at + Vector2(pitch * i, 0) + off, lines[row][i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(step * 0.94),
					Color(ink, 0.72 + 0.28 * ((luck >> 6) & 7) / 7.0))


## A viewport that keeps a picture of the sheet. Add it to the tree, and call
## `redraw` after changing the lines.
static func picture(what: String, words: PackedStringArray) -> SubViewport:
	var view := SubViewport.new()
	view.size = pixels_of(what)
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	view.add_child(HotelSheet.new(what, words))
	return view


static func redraw(view: SubViewport, words: PackedStringArray) -> void:
	var sheet := view.get_child(0) as HotelSheet
	sheet.lines = words
	sheet.queue_redraw()
	view.render_target_update_mode = SubViewport.UPDATE_ONCE


static func ink_on(view: SubViewport) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = view.get_texture()
	material.roughness = 0.85
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.emission_enabled = true # A little glow keeps small print readable.
	material.emission_texture = view.get_texture()
	material.emission_energy_multiplier = 0.1
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material


## A sheet to carry. F holds it up to read and lowers it again.
static func make(what: String, words: PackedStringArray, id: StringName = &"letter", title := "Letter", front: Material = null) -> Held:
	var shape: Vector2 = KINDS[what].size
	var held := Held.new(id, title, Vector3(shape.x, 0.01, shape.y))
	held.data = {"kind": what, "lines": Array(words)}
	held.mass = 0.05
	var view := picture(what, words.duplicate())
	held.add_child(view)
	var quad := QuadMesh.new()
	quad.size = shape
	quad.material = ink_on(view)
	var paper := Blocks.add_mesh(held, "Paper", quad, Vector3(0, 0.004, 0))
	paper.rotation.x = -PI / 2.0
	if front != null: # A postcard's picture side.
		var picture_side := QuadMesh.new()
		picture_side.size = shape
		picture_side.material = front
		var back := Blocks.add_mesh(held, "Front", picture_side, Vector3(0, 0.0036, 0))
		back.rotation.x = PI / 2.0
	var low := Transform3D(Basis.from_euler(Vector3(0.95, 0.2, 0)), Vector3(0.19, -0.2, -0.42))
	var near := Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0)), Vector3(0, -0.01, -maxf(shape.y, shape.x / 1.5) * 0.82))
	if front != null: # Picture side up until it is read.
		low.basis = low.basis * Basis(Vector3.RIGHT, PI)
	held.pose = low
	held.verb = "Read"
	held.on_use = func(player: Player) -> void:
		var up := held.verb == "Read"
		held.pose = near if up else low
		held.verb = "Lower" if up else "Read"
		held.transform = held.pose
		Sounds.play(held, "page", Vector3.ZERO, -14.0, 1.1)
		Hands.of(player).describe()
	return held
