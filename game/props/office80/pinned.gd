class_name Office80Pinned
extends Document
## A pinned page. Like any document, but it can carry a drawn picture: its data
## has "picture": {"draw": "cat", "rect": [x, y, wide, tall]} in page pixels.


static func add(parent: Node3D, id: String, at: Vector3, turn := 0.0) -> Office80Pinned:
	var page_ := Office80Pinned.new()
	page_.text = id
	page_.lying = false
	page_.position = at
	page_.rotation.z = turn
	parent.add_child(page_)
	return page_


func use(by: Player) -> void:
	super(by)
	if player != null:
		hint = "[A] [D]  Turn pages" if (data.pages as Array).size() > 1 else ""
		player.hint_changed.emit(hint)


func _draw_page() -> void:
	super()
	if not data.has("picture"):
		return
	var spot: Array = data.picture.rect
	var art := Office80Drawing.of(_paint)
	art.position = Vector2(spot[0], spot[1])
	art.size = Vector2(spot[2], spot[3])
	art.clip_contents = true
	_sheet.add_child(art)


func _paint(on: Office80Drawing) -> void:
	match String(data.picture.draw):
		"cat":
			_cat(on)
		"party":
			_party(on)
		"safety":
			_safety(on)


func _cat(on: Office80Drawing) -> void:
	var s := on.size
	on.draw_rect(Rect2(Vector2.ZERO, s), Color("b8b0a0"))
	on.draw_rect(Rect2(0, s.y * 0.72, s.x, s.y), Color("8a8070"))
	var fur := Color("26221f")
	var o := s * Vector2(0.5, 0.5)
	on.draw_set_transform(o + Vector2(0, 120), 0.0, Vector2(1.0, 1.25))
	on.draw_circle(Vector2.ZERO, 105, fur, true, -1.0, true)
	on.draw_set_transform(Vector2.ZERO)
	on.draw_circle(o + Vector2(0, -40), 82, fur, true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		on.draw_colored_polygon(PackedVector2Array([o + Vector2(side * 78, -70), o + Vector2(side * 70, -160), o + Vector2(side * 18, -112)]), fur)
		on.draw_colored_polygon(PackedVector2Array([o + Vector2(side * 64, -90), o + Vector2(side * 62, -138), o + Vector2(side * 34, -112)]), Color("7a5a54"))
		on.draw_set_transform(o + Vector2(side * 34, -48), 0.0, Vector2(1.0, 0.8))
		on.draw_circle(Vector2.ZERO, 20, Color("d8c050"), true, -1.0, true)
		on.draw_set_transform(Vector2.ZERO)
		on.draw_rect(Rect2(o + Vector2(side * 34 - 3, -62), Vector2(6, 28)), Color("0a0908"))
		for k: int in 3:
			on.draw_line(o + Vector2(side * 20, -14 + k * 6), o + Vector2(side * 118, -28 + k * 16), Color("d8d4cc"), 2.0, true)
	on.draw_colored_polygon(PackedVector2Array([o + Vector2(-9, -24), o + Vector2(9, -24), o + Vector2(0, -14)]), Color("a06a64"))
	on.draw_circle(o + Vector2(0, 66), 17, Color("e8e4da"), true, -1.0, true) # The white spot.
	on.draw_arc(o + Vector2(96, 170), 74, -1.2, 1.7, 20, fur, 26.0, true)


func _safety(on: Office80Drawing) -> void:
	var s := on.size
	on.draw_rect(Rect2(Vector2.ZERO, s), Color("f0c030"))
	for i: int in 14:
		on.draw_colored_polygon(PackedVector2Array([Vector2(i * 90 - 90, 0), Vector2(i * 90 - 45, 0), Vector2(i * 90 - 75, 30), Vector2(i * 90 - 120, 30)]), Color("1c1a18"))
	var ink := Color("1c1a18")
	# A filing cabinet with its top drawer out, on its way over.
	on.draw_set_transform(Vector2(s.x * 0.46, s.y * 0.94), 0.2)
	on.draw_rect(Rect2(-20, -330, 170, 330), Color("6f7a66"))
	for k: int in 3:
		on.draw_rect(Rect2(-8, -232 + k * 78, 146, 66), Color("5c6656"))
		on.draw_rect(Rect2(46, -206 + k * 78, 40, 10), ink)
	on.draw_rect(Rect2(-170, -318, 170, 66), Color("7e8a74"))
	on.draw_rect(Rect2(-182, -324, 14, 78), Color("5c6656"))
	on.draw_set_transform(Vector2.ZERO)
	# And the clerk under it.
	var at := Vector2(s.x * 0.2, s.y * 0.62)
	on.draw_circle(at, 34, ink, true, -1.0, true)
	on.draw_line(at + Vector2(0, 30), at + Vector2(14, 120), ink, 44, true)
	on.draw_line(at + Vector2(4, 50), at + Vector2(74, -34), ink, 18, true)
	on.draw_line(at + Vector2(4, 50), at + Vector2(-46, -40), ink, 18, true)
	on.draw_line(at + Vector2(14, 118), at + Vector2(-26, 176), ink, 20, true)
	on.draw_line(at + Vector2(14, 118), at + Vector2(54, 176), ink, 20, true)


func _party(on: Office80Drawing) -> void:
	var s := on.size
	on.draw_rect(Rect2(Vector2.ZERO, s), Color("a88a5c"))
	for x: int in 9:
		on.draw_line(Vector2(x * 92, 0), Vector2(x * 92, s.y), Color("9a7c50"), 4)
	on.draw_colored_polygon(PackedVector2Array([Vector2(90, 26), Vector2(s.x - 90, 10), Vector2(s.x - 90, 74), Vector2(90, 90)]), Color("e8e0c4"))
	on.draw_set_transform(Vector2(s.x / 2.0, 51), -0.028)
	on.center("HAPPY 40TH GENE", "bold", 58, Vector2.ZERO, Color("b04028"))
	on.draw_set_transform(Vector2.ZERO)
	# Ivy: at the edge, a little behind, the only one looking at the camera.
	_guest(on, Vector2(662, 214), 0.86, Color("dcc8b0"), Color("231c1a"), Color("e4ded0"), 2, false, true)
	_guest(on, Vector2(80, 214), 1.02, Color("e0b898"), Color("8a8680"), Color("4a4a54"), 0, true, false)
	_guest(on, Vector2(184, 236), 0.95, Color("ecc8a8"), Color("a8622c"), Color("c06070"), 1, false, false)
	_guest(on, Vector2(286, 204), 1.0, Color("d8b090"), Color("d8d4cc"), Color("6f7a66"), 0, true, false)
	_guest(on, Vector2(388, 226), 1.06, Color("e8bc98"), Color("5a3a20"), Color("d8b850"), 0, true, false)
	_guest(on, Vector2(490, 232), 0.96, Color("f0d0b0"), Color("e0c070"), Color("2f8a86"), 1, false, false)
	_guest(on, Vector2(586, 218), 0.98, Color("7a4e34"), Color("1a1412"), Color("8a3a6a"), 3, false, false)
	on.draw_rect(Rect2(0, 392, s.x, s.y), Color("d8ccb0"))
	on.draw_rect(Rect2(0, 392, s.x, 8), Color("f0e8d0"))
	on.draw_rect(Rect2(300, 340, 190, 64), Color("f4ece0"))
	on.draw_rect(Rect2(300, 366, 190, 9), Color("c04830"))
	for i: int in 6:
		on.draw_rect(Rect2(318 + i * 29, 312, 6, 30), Color("80a8c8"))
		on.draw_circle(Vector2(321 + i * 29, 306), 6, Color("ffe890"), true, -1.0, true)
	for x: int in [70, 180, 560, 640]:
		on.draw_colored_polygon(PackedVector2Array([Vector2(x, 372), Vector2(x + 34, 372), Vector2(x + 28, 420), Vector2(x + 6, 420)]), Color("e8e4da"))
	# An old print: brown in the shadows, burnt out by the flash.
	on.draw_rect(Rect2(Vector2.ZERO, s), Color(0.75, 0.42, 0.12, 0.17))
	for i: int in 26:
		on.draw_rect(Rect2(Vector2.ONE * (i * 3.0 - 40.0), s - Vector2.ONE * (i * 6.0 - 80.0)), Color(0.12, 0.05, 0.0, 0.03), false, 60.0)


func _guest(on: Office80Drawing, at: Vector2, scale_: float, skin: Color, hair: Color, shirt: Color, style: int, tie: bool, faces_you: bool) -> void:
	on.draw_set_transform(at, 0.0, Vector2.ONE * scale_)
	var look := Vector2.ZERO if faces_you else Vector2(clampf((394.0 - at.x) / 24.0, -9.0, 9.0), 7)
	if style > 0: # Long or full hair goes behind.
		on.draw_circle(Vector2(0, -6), 50 if style != 2 else 43, hair, true, -1.0, true)
		if style == 2:
			on.draw_rect(Rect2(-43, -8, 86, 78), hair)
		elif style == 1:
			on.draw_circle(Vector2(-34, 20), 24, hair, true, -1.0, true)
			on.draw_circle(Vector2(34, 20), 24, hair, true, -1.0, true)
	on.draw_colored_polygon(PackedVector2Array([Vector2(-22, 50), Vector2(22, 50), Vector2(58, 72), Vector2(68, 220), Vector2(-68, 220), Vector2(-58, 72)]), shirt)
	on.draw_rect(Rect2(-13, 28, 26, 30), skin.darkened(0.12))
	on.draw_colored_polygon(PackedVector2Array([Vector2(-20, 50), Vector2(20, 50), Vector2(0, 78)]), Color("f0ece0") if tie else skin.darkened(0.06))
	if tie:
		on.draw_colored_polygon(PackedVector2Array([Vector2(-6, 58), Vector2(6, 58), Vector2(12, 128), Vector2(0, 142), Vector2(-12, 128)]), shirt.darkened(0.45))
	on.draw_set_transform(at, 0.0, Vector2(scale_, scale_ * 1.16))
	on.draw_circle(Vector2.ZERO, 34, skin, true, -1.0, true)
	on.draw_arc(Vector2(0, -3), 31, PI + 0.1, TAU - 0.1, 18, hair, 15.0, true)
	for side: float in [-1.0, 1.0]:
		on.draw_circle(Vector2(side * 12, -1) + look * 0.7, 3.4 if not faces_you else 4.2, Color("1c1410"), true, -1.0, true)
	if faces_you:
		on.draw_line(Vector2(-7, 16), Vector2(7, 16), Color("8a4a40"), 2.5, true)
	else:
		on.draw_arc(look * 0.7 + Vector2(0, 9), 10, 0.3, PI - 0.3, 8, Color("8a3a30"), 3.5, true)
	on.draw_set_transform(Vector2.ZERO)
