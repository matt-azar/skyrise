class_name HotelVolume
extends Document
## A closed book that opens when read. A gap in a page that names a `picture`
## gets it drawn there.

var cover := "#5a1420 r0.5"
var thick := 0.032


func _ready() -> void:
	super()
	if data.is_empty():
		return
	prompt = "Read \"%s\"" % data.name if not String(data.name).begins_with("the ") else "Read " + String(data.name)
	_paper.position.y = thick + 0.003
	_home = _paper.transform
	_paper.hide()
	var shape := size()
	var gold := "hotel_gold"
	_add(Blocks.box_mesh(Vector3(shape.x, thick - 0.006, shape.y), "#e8dfc8 r0.9"), Vector3(0.002, thick / 2.0, 0))
	for y: float in [0.002, thick - 0.002]:
		_add(Blocks.box_mesh(Vector3(shape.x + 0.01, 0.004, shape.y + 0.012), cover), Vector3(0, y, 0))
	_add(Blocks.box_mesh(Vector3(0.006, thick, shape.y + 0.012), cover), Vector3(-shape.x / 2.0 - 0.003, thick / 2.0, 0))
	for z: float in [-1.0, 1.0]:
		_add(Blocks.box_mesh(Vector3(shape.x * 0.84, 0.0008, 0.0016), gold), Vector3(0, thick + 0.0002, z * shape.y * 0.44))
		_add(Blocks.box_mesh(Vector3(0.0016, 0.0008, shape.y * 0.88), gold), Vector3(z * shape.x * 0.42, thick + 0.0002, 0))
	var label := Label3D.new()
	label.text = String(data.name).to_upper() if not String(data.name).begins_with("the ") else "ATLAS"
	label.font = Lettering.font("deco")
	label.font_size = 64
	label.pixel_size = shape.x * 0.1 / 64.0
	label.width = shape.x * 0.74 / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.outline_size = 0
	label.modulate = Color("e0b860")
	label.position = Vector3(0, thick + 0.0012, -shape.y * 0.08)
	label.rotation.x = -PI / 2.0
	label.visibility_range_end = 5.0
	add_child(label)
	Blocks.add_shape(self, "Cover", Vector3(shape.x + 0.02, thick + 0.03, shape.y + 0.02), Vector3(0, thick / 2.0, 0))


func _add(mesh: Mesh, at: Vector3) -> void:
	var node := Blocks.add_mesh(self, "Part", mesh, at)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 14.0


func use(by: Player) -> void:
	if player == null:
		_paper.show()
	super(by)
	hint = "[A] [D]  Turn pages"
	if player != null:
		player.hint_changed.emit(hint)


func _finish() -> void:
	super()
	page = 0
	if is_inside_tree():
		await get_tree().create_timer(LIFT_SECONDS).timeout
		if player == null:
			_paper.hide()
			_draw_page()


func _draw_page() -> void:
	super()
	var sheet := _sheet.get_child(_sheet.get_child_count() - 1) as DocumentPage
	var blocks: Array = data.pages[page]
	for i: int in blocks.size():
		if (blocks[i] as Dictionary).has("picture"):
			var picture := Picture.new()
			picture.what = blocks[i].picture
			picture.set_anchors_preset(Control.PRESET_FULL_RECT)
			sheet.column.get_child(i).add_child(picture)


## Small pictures made of simple shapes.
class Picture extends Control:
	const INK := Color("3a3228")

	var what := ""

	func _draw() -> void:
		match what:
			"world":
				draw_texture_rect(load("res://art/textures/hotel_library/globe.jpg") as Texture2D, Rect2(size.x / 2.0 - 298, 0, 596, 298), false)
			"building":
				_building()
			"nothing":
				draw_rect(Rect2(size.x / 2.0 - 298, 2, 596, 296), Color(INK, 0.5), false, 2.0)
				_words("here", Vector2(size.x / 2.0 + 96, 214), 16)
				draw_circle(Vector2(size.x / 2.0 + 86, 210), 2.5, INK)
			"heron":
				_plate(Color("b9c4c0"))
				_shape([[250, 210], [300, 160], [390, 150], [450, 185], [400, 205], [330, 225]], Color("6d7f88"))
				_shape([[300, 175], [270, 110], [290, 60], [306, 62], [294, 108], [325, 165]], Color("8496a0"))
				_shape([[290, 60], [312, 48], [330, 58], [306, 70]], Color("8496a0"))
				_shape([[288, 56], [220, 68], [290, 68]], Color("c89a40"))
				draw_line(Vector2(345, 215), Vector2(345, 296), INK, 5.0)
				draw_polyline([Vector2(365, 212), Vector2(385, 245), Vector2(350, 250)], INK, 5.0)
				draw_circle(Vector2(303, 58), 3.0, INK)
				draw_rect(Rect2(190, 294, 300, 14), Color("8a7f70"))
			"owl":
				_plate(Color("a9a4b8"))
				draw_colored_polygon(_oval(Vector2(336, 185), Vector2(68, 96)), Color("7c5f42"))
				_shape([[276, 120], [272, 74], [310, 100]], Color("7c5f42"))
				_shape([[396, 120], [400, 74], [362, 100]], Color("7c5f42"))
				for x: float in [310.0, 362.0]:
					draw_circle(Vector2(x, 135), 30.0, Color("d8c090"))
					draw_circle(Vector2(x, 135), 19.0, Color("f0b030"))
					draw_circle(Vector2(x, 135), 10.0, INK)
				_shape([[328, 152], [344, 152], [336, 172]], INK)
				_shape([[250, 262], [420, 250], [430, 292], [262, 298]], Color("b89a68"))
				_words("LUNCH", Vector2(312, 282), 22)
			"swift":
				_plate(Color("d8b890"))
				for y: float in [30.0, 300.0]:
					draw_line(Vector2(300, 8), Vector2(300, 320), Color(INK, 0.4), 2.0)
				draw_line(Vector2(372, 8), Vector2(372, 320), Color(INK, 0.4), 2.0)
				_shape([[336, 100], [352, 150], [440, 210], [350, 186], [350, 220], [366, 262], [336, 232], [306, 262], [322, 220], [322, 186], [232, 210], [320, 150]], Color("2e3440"))
			"coat":
				_plate(Color("a8967c"))
				for i: int in 7:
					draw_rect(Rect2(60 + i * 26, 300 - i * 26, 552 - i * 26, 26), Color("8a785e").lerp(Color("6a5a46"), i / 7.0))
				_shape([[392, 60], [416, 44], [440, 60], [440, 82], [392, 82]], Color("1e1c1c"))
				_shape([[372, 64], [460, 64], [460, 71], [372, 71]], Color("1e1c1c"))
				_shape([[396, 82], [436, 82], [466, 104], [474, 230], [358, 230], [366, 104]], Color("262424"))
				draw_line(Vector2(416, 150), Vector2(416, 230), Color("3a3636"), 3.0)

	func _plate(tint: Color) -> void:
		draw_rect(Rect2(20, 4, size.x - 40, 322), tint)
		draw_rect(Rect2(20, 4, size.x - 40, 322), INK, false, 2.0)

	func _shape(points: Array, tint: Color) -> void:
		var outline := PackedVector2Array()
		for point: Array in points:
			outline.append(Vector2(point[0], point[1]))
		draw_colored_polygon(outline, tint)

	func _oval(middle: Vector2, reach: Vector2) -> PackedVector2Array:
		var outline := PackedVector2Array()
		for i: int in 28:
			outline.append(middle + Vector2(cos(TAU * i / 28.0), sin(TAU * i / 28.0)) * reach)
		return outline

	func _building() -> void:
		var left := size.x / 2.0 - 60
		var known := {1: "Lobby", 12: "Arcade", 22: "The Evenholm", 23: "You are reading this", 24: "Rooms", 25: "More rooms", 30: "Offices"}
		for level: int in range(1, 41):
			var y := 292.0 - level * 7.1
			var wide := 120.0 - (30.0 if level > 28 else 0.0) - (30.0 if level > 35 else 0.0)
			var box := Rect2(left + (120 - wide) / 2.0, y, wide, 6)
			if known.has(level):
				draw_rect(box, Color("b08a40"))
				var side := 1.0 if level % 2 else -1.0
				var from := Vector2(left + 60 + side * (wide / 2.0 + 4), y + 3)
				draw_line(from, from + Vector2(side * 40, 0), INK, 1.0)
				_words(known[level], from + Vector2(46 if side > 0 else -190, 5), 15, HORIZONTAL_ALIGNMENT_LEFT if side > 0 else HORIZONTAL_ALIGNMENT_RIGHT)
			else:
				draw_rect(box, Color(INK, 0.45), false, 1.0)

	func _words(text: String, at: Vector2, points: int, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		draw_string(Lettering.font("serif"), at, text, align, 144.0, points, INK)
