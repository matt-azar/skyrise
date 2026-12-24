class_name NewsSheet
extends MeshInstance3D
## A sheet of paper with typed lines on it. The mesh stands upright, faces +Z and
## has its origin at the middle of the bottom edge.
##
## `NewsSheet.held(page, title)` makes one to carry. F holds it up to read. The
## page itself is in the item's `data["page"]`, for a copier or a board:
##   {"lines": [...], "columns": 42, "rows": 24, "size": [w, h], "paper": "#...",
##    "head": "...", "headline": "...", "style": "" or "copy" or "window"}

const LOW := Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0.17, -0.21, -0.42))
const NEAR := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, -0.27))
const DENSITY := 3000.0 # Dots for each metre of paper.

var page: Dictionary = {}
var art: Art

var _picture: SubViewport
var _shown := 1.0
var _shape := Vector2(0.21, 0.28)


static func make(new_page: Dictionary) -> NewsSheet:
	var sheet := NewsSheet.new()
	sheet.page = new_page
	sheet._build()
	return sheet


## Something to carry and read. It is held low until F lifts it.
static func held(new_page: Dictionary, title: String) -> Held:
	var sheet := make(new_page)
	var shape := sheet._shape
	var item := Held.new(&"news_page", title, Vector3(shape.x, 0.006, shape.y))
	item.data["page"] = new_page
	item.verb = "Read"
	item.mass = 0.02
	item.pose = LOW
	sheet.rotation.x = -PI / 2.0
	sheet.position = Vector3(0, 0.002, shape.y / 2.0)
	item.add_child(sheet)
	item.on_use = func(player: Player) -> void:
		var lift := item.verb == "Read"
		item.verb = "Lower it" if lift else "Read"
		var to := NEAR if lift else LOW
		if lift:
			to.origin.z = -maxf(shape.y, shape.x * 0.7) * 0.93
		var from := item.pose
		Sounds.play(item, "page", Vector3.ZERO, -14.0, 1.1)
		item.create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(part: float) -> void:
			item.pose = from.interpolate_with(to, part)
			if item.get_parent() is Hands:
				item.transform = item.pose, 0.0, 1.0, 0.25)
		Hands.of(player).describe()
	item.tree_exiting.connect(func() -> void:
		item.pose = LOW
		item.verb = "Read")
	return item


## Shows only the top part of the page, for a sheet still in its machine.
func reveal(part: float) -> void:
	_shown = clampf(part, 0.02, 1.0)
	var quad := mesh as QuadMesh
	quad.size = Vector2(_shape.x, _shape.y * _shown)
	quad.center_offset = Vector3(0, _shape.y * _shown / 2.0, 0)
	(quad.material as StandardMaterial3D).uv1_scale = Vector3(1, _shown, 1)


## Draws the page again after its lines changed.
func redraw() -> void:
	art.queue_redraw()
	_picture.render_target_update_mode = SubViewport.UPDATE_ONCE


func _build() -> void:
	var size: Array = page.get("size", [0.21, 0.28])
	_shape = Vector2(size[0], size[1])
	_picture = SubViewport.new()
	_picture.disable_3d = true
	_picture.size = Vector2i(_shape * DENSITY)
	art = Art.new(page, _picture.size)
	_picture.add_child(art)
	add_child(_picture)
	var paper := StandardMaterial3D.new()
	paper.roughness = 0.8
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.albedo_texture = _picture.get_texture()
	paper.emission_enabled = true # As on documents, so small print stays readable.
	paper.emission_texture = paper.albedo_texture
	paper.emission_energy_multiplier = 0.12
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.material = paper
	mesh = quad
	gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reveal(1.0)
	_picture.render_target_update_mode = SubViewport.UPDATE_ONCE


func _enter_tree() -> void:
	if _picture != null: # Carried from place to place, it must be drawn again.
		_picture.render_target_update_mode = SubViewport.UPDATE_ONCE


## Letters one by one on an even grid, as a machine sets them.
class Art extends Control:
	const MARGIN := Vector2(0.085, 0.07) # Of the page's width and height.

	var page: Dictionary

	func _init(new_page: Dictionary, dots: Vector2i) -> void:
		page = new_page
		size = dots

	func cell() -> Vector2:
		return Vector2(size.x * (1.0 - 2.0 * MARGIN.x) / float(page.get("columns", 42)),
				size.y * (1.0 - 1.5 * MARGIN.y) / float(page.get("rows", 24)))

	func _draw() -> void:
		var style := String(page.get("style", ""))
		var paper := Color(String(page.get("paper", "#efe8d6")))
		var ink := Color("#26241f")
		if style == "copy":
			paper = Color("#d8d8d4")
			ink = Color("#3a3a42")
		draw_rect(Rect2(Vector2.ZERO, size), paper)
		if style == "window": # A copy of an empty glass.
			_draw_window()
			return
		if style == "wire": # Tractor holes and pale bands.
			for i: int in int(size.y / 40.0) + 1:
				for x: float in [0.028, 0.972]:
					draw_circle(Vector2(size.x * x, 20 + i * 40), 5.0, paper.darkened(0.45))
			for i: int in range(0, 40, 6):
				draw_rect(Rect2(size.x * 0.055, i * cell().y, size.x * 0.89, cell().y * 3.0), Color("#dfe6d2", 0.55))
		var grid := cell()
		var font := Lettering.font("typed")
		var points := int(minf(grid.x * 1.62, grid.y * 0.86))
		var start := size * MARGIN
		var lines: Array = page.get("lines", [])
		for row: int in lines.size():
			var line := String(lines[row])
			for column: int in line.length():
				if line[column] == " ":
					continue
				# Each letter sits a hair off, and some strike lighter.
				var odd := float((row * 31 + column * 17 + line.unicode_at(column)) % 13) / 13.0 - 0.5
				var wide := font.get_string_size(line[column], HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
				draw_string(font, start + Vector2((column + 0.5) * grid.x - wide / 2.0, (row + 0.78) * grid.y + odd * 1.5),
						line[column], HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(ink, 0.86 + odd * 0.28))
		if style == "copy":
			for i: int in 60:
				var at := Vector2(fmod(i * 137.5, size.x), fmod(i * 211.3, size.y))
				draw_circle(at, 1.0 + i % 3, Color(ink, 0.25))

	func _draw_window() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#17181c"))
		for i: int in 900:
			draw_circle(Vector2(fmod(i * 137.5, size.x), fmod(i * 211.3, size.y)), 1.0, Color(1, 1, 1, 0.09))
		var pane := Rect2(size.x * 0.56, size.y * 0.3, size.x * 0.13, size.y * 0.14)
		draw_rect(pane.grow(8), Color("#5c5d60"))
		draw_rect(pane, Color("#eeeee8"))
		draw_rect(Rect2(pane.get_center().x - 2, pane.position.y, 4, pane.size.y), Color("#5c5d60"))
		# Somebody at a desk in it.
		draw_circle(pane.position + pane.size * Vector2(0.3, 0.5), 9, Color("#33343a"))
		draw_rect(Rect2(pane.position + pane.size * Vector2(0.14, 0.62), pane.size * Vector2(0.36, 0.38)), Color("#33343a"))
