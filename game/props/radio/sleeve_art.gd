class_name SleeveArt
extends Control
## Draws the record sleeves: a front, a disc label and a back for every entry in
## data/radio/records.json. "art" names the design of the front.
##
## Fronts and labels are drawn once, onto two sheets that all records share.

enum Face {FRONT, LABEL, BACK}

## Every design is drawn on a square this wide.
const WIDE := 512.0

static var _materials: Dictionary[String, StandardMaterial3D] = {}

var side := Face.FRONT
var record: Dictionary = {}
var paper: Color
var ink: Color
var accent: Color


static func front(for_slug: String) -> StandardMaterial3D:
	return _material(for_slug, Face.FRONT)


static func label(for_slug: String) -> StandardMaterial3D:
	return _material(for_slug, Face.LABEL)


static func back(for_slug: String) -> StandardMaterial3D:
	return _material(for_slug, Face.BACK)


## A viewport that shows one design. Whoever asks for it has to add it to the tree.
static func page(for_slug: String, for_side: Face, pixels: int) -> SubViewport:
	return page_of(RadioRecord.find(for_slug), for_side, pixels)


## The same for a record that is not in the station's list.
static func page_of(for_record: Dictionary, for_side: Face, pixels: int) -> SubViewport:
	var sheet := _viewport(pixels)
	sheet.add_child(_design(for_record, for_side, pixels, Vector2.ZERO))
	return sheet


static func _material(for_slug: String, for_side: Face) -> StandardMaterial3D:
	var key := "%s/%d" % [for_slug, for_side]
	if not _materials.has(key):
		_make_sheet(for_side)
	return _materials.get(key, Blocks.paint("#6b5a44 r0.8"))


## Draws every record's design on one sheet and shares it out.
static func _make_sheet(for_side: Face) -> void:
	var records := RadioRecord.all()
	var across := ceili(sqrt(records.size()))
	var cell := (2048 if for_side == Face.FRONT else 1024) / across
	var sheet := _viewport(cell * across)
	var made: Array[StandardMaterial3D] = []
	for i: int in records.size():
		var spot := Vector2(i % across, i / across)
		sheet.add_child(_design(records[i], for_side, cell, spot * cell))
		var material := StandardMaterial3D.new()
		material.roughness = 0.5
		material.albedo_color = RadioRecord.colors_of(records[i].slug)[0]
		material.uv1_scale = Vector3(1.0 / across, 1.0 / across, 1.0)
		material.uv1_offset = Vector3(spot.x / across, spot.y / across, 0.0)
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if for_side == Face.LABEL:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_materials["%s/%d" % [records[i].slug, for_side]] = material
		made.append(material)
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child.call_deferred(sheet)
	if DisplayServer.get_name() == "headless":
		sheet.queue_free()
		return
	await sheet.ready
	for i: int in 2:
		await RenderingServer.frame_post_draw
	var picture := sheet.get_texture().get_image()
	sheet.queue_free()
	if picture == null or picture.is_empty():
		return
	picture.generate_mipmaps()
	var texture := ImageTexture.create_from_image(picture)
	for material: StandardMaterial3D in made:
		material.albedo_texture = texture
		material.albedo_color = Color.WHITE


static func _viewport(pixels: int) -> SubViewport:
	var sheet := SubViewport.new()
	sheet.size = Vector2i(pixels, pixels)
	sheet.disable_3d = true
	sheet.transparent_bg = true
	sheet.msaa_2d = Viewport.MSAA_4X
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	return sheet


static func _design(for_record: Dictionary, for_side: Face, pixels: int, at: Vector2) -> SleeveArt:
	var made := SleeveArt.new()
	made.side = for_side
	made.record = for_record
	var colors := RadioRecord.colors_in(for_record)
	made.paper = colors[0]
	made.ink = colors[1]
	made.accent = colors[2]
	made.size = Vector2.ONE * WIDE
	made.scale = Vector2.ONE * pixels / WIDE
	made.position = at
	made.clip_contents = true
	return made


func _draw() -> void:
	match side:
		Face.LABEL:
			_draw_label(Vector2.ONE * 256.0, 252.0)
		Face.BACK:
			_draw_back()
		_:
			_rect(0, 0, WIDE, WIDE, paper)
			var design := "_front_" + String(record.get("art", ""))
			if has_method(design):
				call(design)
				_wear()
			else:
				_front_paper()


# Fronts


func _front_blue_hour_standing() -> void:
	# Dusk in bands, with the sun going down behind blinds.
	for i: int in 9:
		_rect(0, 232 + i * 32, WIDE, 32, paper.lerp(Color("3f7f96"), 0.1 + i * 0.075))
	draw_circle(Vector2(318, 296), 150, accent, true, -1.0, true)
	for i: int in 7:
		_rect(150, 306 + i * 22, 340, 3 + i * 2.6, paper.lerp(Color("3f7f96"), 0.25 + i * 0.07))
	# The quartet's leader, on his feet.
	_shape([[112, 512], [119, 398], [110, 352], [114, 300], [128, 284], [146, 284], [160, 300], [166, 356], [157, 400], [164, 512]], Color("0a1622"))
	draw_circle(Vector2(137, 262), 18, Color("0a1622"), true, -1.0, true)
	_shape([[108, 252], [168, 252], [160, 246], [152, 230], [124, 230], [117, 246]], Color("0a1622"))
	_type("round", "BLUE", Vector2(30, 98), 96, ink)
	_type("round", "HOUR,", Vector2(30, 178), 96, ink)
	_type("script", "standing", Vector2(300, 196), 66, accent)
	_type("sign", "THE ANSEL PRYOR QUARTET", Vector2(34, 32), 15, ink)
	_mark(Vector2(478, 486), ink)


func _front_bossa_empty_pool() -> void:
	draw_circle(Vector2(398, 104), 62, ink.lerp(paper, 0.0), true, -1.0, true)
	draw_circle(Vector2(398, 104), 46, paper, true, -1.0, true)
	draw_circle(Vector2(398, 104), 30, ink, true, -1.0, true)
	var near := 470.0
	_shape([[36, near], [476, near], [398, 254], [150, 254]], accent)
	_shape([[60, near - 14], [452, near - 14], [386, 268], [162, 268]], ink)
	_shape([[108, near - 44], [404, near - 44], [366, 312], [182, 312]], ink.lightened(0.16))
	for i: int in 9: # Tiles down the walls, and the lane line nobody swims.
		var part := i / 8.0
		_line(Vector2(162 + 224 * part, 268), Vector2(182 + 184 * part, 312), ink.lightened(0.3), 1.5)
		_line(Vector2(60 + 392 * part, near - 14), Vector2(108 + 296 * part, near - 44), ink.lightened(0.3), 1.5)
	_shape([[250, 312], [298, 312], [306, near - 44], [206, near - 44]], ink.lightened(0.08))
	_shape([[266, 312], [282, 312], [272, near - 44], [240, near - 44]], accent.darkened(0.06))
	_shape([[0, 330], [118, 318], [118, 330], [0, 346]], accent) # The diving board.
	_shape([[0, 346], [118, 330], [118, 334], [0, 354]], ink.darkened(0.3))
	for y: float in [286.0, 300.0]:
		_line(Vector2(352, y), Vector2(372, y), accent, 4)
	for x: float in [352.0, 372.0]:
		_line(Vector2(x, 244), Vector2(x, 306), accent, 4)
	_type("round", "bossa", Vector2(30, 104), 104, ink)
	_type("round", "for an empty pool", Vector2(34, 150), 35, accent)
	_type("sign", "LUCIO AMARANTE TRIO", Vector2(34, 194), 17, ink)
	_mark(Vector2(478, 492), ink)


func _front_coat_check_waltz() -> void:
	var numbers: Array[int] = [38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49]
	for i: int in 12:
		var middle := Vector2(72 + (i % 4) * 122.7, 212 + (i / 4) * 108.0)
		var lucky := numbers[i] == 41
		draw_set_transform(middle, 0.22 if lucky else [-0.03, 0.02, 0.0, 0.03][i % 4])
		var tint := accent if lucky else ink
		_round_rect(-46, -42, 92, 84, 9, tint)
		draw_circle(Vector2(0, -29), 6, paper, true, -1.0, true)
		_type("serif_bold", str(numbers[i]), Vector2(-46, 26), 50, paper, 92, HORIZONTAL_ALIGNMENT_CENTER)
		draw_set_transform(Vector2.ZERO)
		for hook: int in 1: # A pin for each ticket.
			draw_arc(middle + Vector2(0, -44), 9, PI, TAU, 14, ink.darkened(0.35), 3.0, true)
	_type("script", "The Coat Check Waltz", Vector2(28, 86), 53, ink, 456)
	_rect(30, 112, 452, 2, accent)
	_type("serif", "ODILE FARROW and STRINGS", Vector2(30, 138), 20, accent, 452, HORIZONTAL_ALIGNMENT_CENTER)
	_mark(Vector2(478, 492), ink)


func _front_last_cab_no_fare() -> void:
	# Two headlights and the roof light, coming out of the dark.
	for i: int in 14:
		var glow := accent
		glow.a = 0.022
		draw_circle(Vector2(256, 250), 60 + i * 15, glow, true, -1.0, true)
	_shape([[60, 372], [96, 292], [150, 284], [184, 222], [328, 222], [362, 284], [416, 292], [452, 372]], accent)
	_shape([[164, 284], [192, 232], [320, 232], [348, 284]], paper)
	_round_rect(204, 192, 104, 30, 6, ink)
	_type("sign", "OFF DUTY", Vector2(204, 214), 20, paper, 104, HORIZONTAL_ALIGNMENT_CENTER)
	for x: float in [112.0, 400.0]:
		draw_circle(Vector2(x, 328), 27, paper, true, -1.0, true)
		draw_circle(Vector2(x, 328), 22, ink.lightened(0.5), true, -1.0, true)
	_round_rect(168, 312, 176, 34, 8, paper)
	for i: int in 9:
		_rect(178 + i * 18.4, 318, 8, 22, accent.darkened(0.45))
	draw_circle(Vector2(288, 262), 13, accent.darkened(0.62), true, -1.0, true) # The driver.
	_shape([[268, 284], [274, 272], [302, 272], [308, 284]], accent.darkened(0.62))
	for row: int in 2:
		for i: int in 16:
			_rect(i * 32, 386 + row * 20, 32, 20, accent if (i + row) % 2 == 0 else paper)
	_type("bold", "LAST CAB,", Vector2(26, 104), 108, accent, 460)
	_type("bold", "NO FARE", Vector2(26, 160), 60, ink)
	_type("typed", "Sonny Leclair, trumpet", Vector2(28, 468), 24, ink)
	_mark(Vector2(478, 490), ink)


func _front_moth_lagoon() -> void:
	draw_circle(Vector2(256, 226), 178, ink, true, -1.0, true)
	draw_circle(Vector2(256, 226), 168, paper.lightened(0.07), true, -1.0, true)
	for i: int in 6: # Water.
		var wave := PackedVector2Array()
		for x: int in 65:
			wave.append(Vector2(x * 8.0, 392 + i * 20 + sin(x * 0.55 + i * 1.7) * 6.0))
		draw_polyline(wave, ink if i % 2 == 0 else accent, 5.0, true)
	for way: float in [-1.0, 1.0]:
		_wing(Vector2(256, 232), way, Vector2(176, -96), 74.0, ink)
		_wing(Vector2(256, 232), way, Vector2(158, -86), 58.0, accent)
		_wing(Vector2(256, 232), way, Vector2(132, -72), 38.0, paper)
		_wing(Vector2(256, 250), way, Vector2(112, 92), 50.0, ink)
		_wing(Vector2(256, 250), way, Vector2(98, 80), 36.0, accent)
		var eye := Vector2(256 + way * 104, 178)
		draw_circle(eye, 21, ink, true, -1.0, true)
		draw_circle(eye, 13, paper.darkened(0.4), true, -1.0, true)
		draw_circle(eye + Vector2(-4, -4), 4, ink, true, -1.0, true)
		draw_arc(Vector2(256 + way * 34, 150), 34, PI * (1.0 if way > 0 else 1.5), PI * (1.5 if way > 0 else 2.0), 16, ink, 4.0, true)
	_ellipse(Vector2(256, 240), Vector2(13, 66), ink)
	for i: int in 5:
		_rect(245, 232 + i * 14, 22, 4, accent)
	draw_circle(Vector2(256, 176), 14, ink, true, -1.0, true)
	_type("deco", "MOTH LAGOON", Vector2(16, 56), 62, ink, 480, HORIZONTAL_ALIGNMENT_CENTER)
	_type("sign", "ARTHUR KELP AND HIS ISLANDERS", Vector2(16, 506), 15, ink, 480, HORIZONTAL_ALIGNMENT_CENTER)


func _front_evening_office() -> void:
	# A rank of pipes. One is missing.
	for i: int in 13:
		if i == 9:
			continue
		var tall := 150.0 + absf(i - 6) * 24.0
		var x := 34.0 + i * 34.4
		var shade := accent.lerp(ink, 0.55 * absf(sin(i * 1.3)))
		var top := 420 - tall
		_shape([[x, 420], [x, top], [x + 13.5, top - 14], [x + 27, top], [x + 27, 420]], shade)
		_rect(x + 19, top, 8, tall, shade.darkened(0.25))
		_shape([[x + 5, 384], [x + 13.5, 356], [x + 22, 384]], paper)
	_rect(0, 420, WIDE, 7, ink)
	draw_arc(Vector2(256, 420), 252, PI, TAU, 72, ink, 3.0, true)
	draw_arc(Vector2(256, 420), 240, PI, TAU, 72, accent, 1.5, true)
	_type("serif_bold", "EVENING OFFICE", Vector2(16, 66), 54, ink, 480, HORIZONTAL_ALIGNMENT_CENTER)
	_type("serif", "E. Thackeray Boone at the organ of Saint Orrin's", Vector2(16, 104), 19, accent, 480, HORIZONTAL_ALIGNMENT_CENTER)
	_type("serif", "2,203 pipes", Vector2(16, 470), 26, ink, 480, HORIZONTAL_ALIGNMENT_CENTER)


func _front_small_hours_tock() -> void:
	var middle := Vector2(286, 292)
	# A music box disc: holes punched on a spiral that runs out.
	draw_circle(middle, 196, ink, true, -1.0, true)
	for i: int in 190:
		var turn := i * 0.29
		var away := 40.0 + i * 0.78
		if (i * 7 + i / 5) % 5 < 3:
			draw_circle(middle + Vector2.from_angle(turn) * away, 4.4, paper if i < 176 else accent, true, -1.0, true)
	draw_circle(middle, 30, accent, true, -1.0, true)
	draw_circle(middle + Vector2(11, -6), 25, ink, true, -1.0, true) # The moon.
	for i: int in 22: # The comb.
		_rect(0, 150 + i * 13, 58 + i * 2.2, 8, accent if i % 2 == 0 else ink.lightened(0.25))
	_type("script", "Lullabies", Vector2(24, 74), 78, ink)
	_type("script", "for the small hours", Vector2(222, 98), 34, ink)
	_type("sign_light", "WILHELMINA TOCK, music box", Vector2(24, 500), 16, ink)


func _front_both_lanes() -> void:
	var stripes: Array[Color] = [Color("f7c948"), accent.lerp(ink, 0.8), ink, accent.lerp(ink, 0.4), accent, accent.darkened(0.35)]
	for i: int in 6:
		draw_circle(Vector2(256, 262), 176 - i * 26, stripes[i], true, -1.0, true)
	_rect(0, 262, WIDE, 250, Color("0d0d1c"))
	for i: int in 6: # Two sets of stripes, coming and going.
		var spread := 26.0
		for way: float in [-1.0, 1.0]:
			var far := 256 + way * (10 + i * 5.0)
			var close := 256 + way * (104 + i * spread * 1.6)
			_shape([[far, 262], [far + way * 4.0, 262], [close + way * 30, 512], [close, 512]], stripes[i])
	for i: int in 5:
		var y := 280.0 + i * i * 13.0
		var tall := 6.0 + i * 11.0
		_shape([[256 - 1 - i * 1.6, y], [256 + 1 + i * 1.6, y], [257 + (i + 1) * 1.9, y + tall], [255 - (i + 1) * 1.9, y + tall]], Color("fff1cf"))
	draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-0.24, 1), Vector2(26, 0)))
	_type("sign", "NIGHT ROAD,", Vector2(8, 58), 66, Color("fff1cf"), 440)
	_type("sign", "BOTH LANES", Vector2(8, 98), 34, ink)
	draw_set_transform(Vector2.ZERO)
	_type("sign_light", "THE VIC TARROW GROUP", Vector2(16, 496), 16, Color("fff1cf"), 480, HORIZONTAL_ALIGNMENT_CENTER)


func _front_rain_one_note() -> void:
	for row: int in 13:
		for i: int in 21:
			var seed_here := (row * 31 + i * 17 + row * i * 7) % 11
			var x := 26.0 + i * 23.0
			var y := 26.0 + row * 26.0
			if row == 7 and i == 14:
				continue
			_line(Vector2(x, y), Vector2(x, y + 5 + seed_here * 1.5), ink if seed_here > 3 else accent, 3.0)
	draw_circle(Vector2(26 + 14 * 23.0, 26 + 7 * 26.0 + 8), 17, Color("d9502e"), true, -1.0, true)
	_rect(26, 388, 460, 2.5, ink)
	_type("sign", "Rain,", Vector2(26, 432), 46, ink)
	_type("sign", "with one note", Vector2(26, 474), 46, ink)
	_type("sign_light", "Field Recordings", Vector2(364, 416), 16, ink)
	_type("sign_light", "Volume Six", Vector2(364, 436), 16, ink)
	_type("sign_light", "40 minutes", Vector2(364, 474), 16, accent)


func _front_know_your_equipment() -> void:
	var middle := Vector2(256, 268)
	for i: int in 8:
		draw_circle(middle, 180 - i * 22, [accent, paper][i % 2], true, -1.0, true)
	for i: int in 36:
		var way := Vector2.from_angle(TAU * i / 36.0)
		_line(middle + way * 188, middle + way * (206 if i % 3 == 0 else 197), Color(record.colors[2]), 2.5)
	_rect(0, 266, WIDE, 4, accent)
	_rect(254, 62, 4, 412, accent)
	_type("bold", "L", Vector2(32, 330), 170, accent)
	_type("bold", "R", Vector2(396, 330), 170, accent)
	draw_circle(middle, 27, accent, true, -1.0, true)
	draw_circle(middle, 9, paper, true, -1.0, true)
	var bars: Array[Color] = [accent, Color("c8391f"), Color("dd8a28"), Color("e9c84a"), Color("4c8c6a"), Color("2f6d8c"), Color("5a4a86")]
	for i: int in 7:
		_rect(26 + i * 65.7, 478, 65.7, 16, bars[i])
	_rect(0, 0, WIDE, 58, ink)
	_type("sign", "KNOW YOUR EQUIPMENT", Vector2(24, 42), 36, paper, 464, HORIZONTAL_ALIGNMENT_CENTER)
	_type("typed", "STEREO TEST RECORD", Vector2(26, 86), 17, accent)
	_type("typed", "BANDS 1 TO 4", Vector2(366, 86), 17, accent)


func _front_captain_button() -> void:
	var steps: Array[Color] = [accent, Color("f6b83c"), ink, Color("27566b")]
	for i: int in 10: # Ten stairs. Count them.
		_rect(i * 51.2, 482 - i * 23, 51.2, 40 + i * 23, steps[i % 4])
		_type("round", str(i + 1), Vector2(i * 51.2, 508 - i * 23), 20, Color("27566b") if i % 4 != 3 else ink, 51.2, HORIZONTAL_ALIGNMENT_CENTER)
	var face := Vector2(186, 300)
	draw_circle(face, 82, accent.darkened(0.25), true, -1.0, true)
	draw_circle(face - Vector2(0, 4), 80, accent, true, -1.0, true)
	draw_circle(face - Vector2(0, 4), 62, accent.lightened(0.14), true, -1.0, true)
	for spot: Vector2 in [Vector2(-20, -20), Vector2(20, -20), Vector2(-20, 14), Vector2(20, 14)]:
		draw_circle(face + spot, 9, Color("27566b"), true, -1.0, true)
	draw_arc(face + Vector2(0, 14), 32, 0.35, PI - 0.35, 20, Color("27566b"), 5.0, true)
	_shape([[106, 246], [266, 246], [252, 226], [120, 226]], Color("27566b")) # His cap.
	_shape([[116, 226], [256, 226], [272, 190], [186, 172], [100, 190]], ink)
	draw_circle(Vector2(186, 204), 11, Color("f6b83c"), true, -1.0, true)
	var title := "CAPTAIN BUTTON"
	for i: int in title.length():
		_type("round", title[i], Vector2(20 + i * 34.4, 70 + sin(i * 1.4) * 8.0), 49, ink if i % 2 == 0 else Color("ffd35a"), 36, HORIZONTAL_ALIGNMENT_CENTER)
	_type("round", "counts the stairs", Vector2(24, 124), 34, ink)


func _front_room_four_am() -> void:
	_shape([[0, 0], [512, 0], [372, 128], [140, 128]], paper.lightened(0.2))
	_shape([[0, 0], [140, 128], [140, 330], [0, 512]], paper.darkened(0.12))
	_shape([[512, 0], [372, 128], [372, 330], [512, 512]], paper.darkened(0.05))
	_shape([[0, 512], [140, 330], [372, 330], [512, 512]], accent)
	_shape([[404, 206], [452, 178], [452, 434], [404, 372]], ink) # A door, and the light that comes in at it.
	_shape([[404, 372], [452, 434], [250, 452], [262, 384]], paper.lightened(0.45))
	for i: int in 9:
		_line(Vector2(140 + i * 29.0, 330), Vector2(i * 64.0, 512), ink.lerp(accent, 0.6), 1.2)
	draw_arc(Vector2(230, 188), 17, 0, TAU, 32, ink, 2.5, true)
	_line(Vector2(230, 188), Vector2(238, 193), ink, 2.5) # Four o'clock.
	_line(Vector2(230, 188), Vector2(230, 176), ink, 2.0)
	_type("typed", "ROOM, 4 A.M.", Vector2(26, 484), 27, paper.lightened(0.6))
	_type("typed", "no performer", Vector2(336, 484), 18, paper.lightened(0.6))


## Four plain designs for the reference copies on the tall shelves.
func _front_shelf_0() -> void:
	for i: int in 7:
		draw_circle(Vector2(256, 512), 330 - i * 44, accent if i % 2 == 0 else paper, true, -1.0, true)
	_shelf_title(ink)


func _front_shelf_1() -> void:
	for i: int in 6:
		_shape([[0, 210 + i * 54], [512, 150 + i * 54], [512, 178 + i * 54], [0, 238 + i * 54]], accent if i % 2 == 0 else ink)
	_shelf_title(ink)


func _front_shelf_2() -> void:
	for row: int in 3:
		for i: int in 5:
			var middle := Vector2(56 + i * 100, 232 + row * 100)
			draw_circle(middle, 42, accent if (i + row) % 2 == 0 else ink, true, -1.0, true)
			_rect(middle.x - 42, middle.y, 84, 43, paper)
	_shelf_title(ink)


func _front_shelf_3() -> void:
	_rect(0, 176, WIDE, 336, accent)
	for i: int in 8:
		_shape([[i * 64, 512], [i * 64 + 64, 512], [i * 64 + 32, 200 + (i * 5 % 4) * 46]], paper if i % 2 == 0 else ink)
	_shelf_title(ink)


func _shelf_title(tint: Color) -> void:
	_type("bold", String(record.get("title", "")).to_upper(), Vector2(26, 92), 82, tint, 460)
	_type("sign", String(record.get("artist", "")), Vector2(28, 132), 26, tint, 456)


## A sleeve for something that has not been recorded yet.
func _front_blank() -> void:
	_type("hand", String(record.get("title", "")), Vector2(300, 480), 38, Color(ink, 0.6), 190, HORIZONTAL_ALIGNMENT_RIGHT)


## Shellac records came in plain paper with a hole to read the label through.
func _front_paper() -> void:
	var kraft := Color("b99a6b").lerp(paper, 0.22)
	_rect(0, 0, WIDE, WIDE, kraft)
	for i: int in 26:
		_rect(0, i * 20, WIDE, 1.2, kraft.darkened(0.06))
	for i: int in 3:
		draw_rect(Rect2(16 + i * 9, 16 + i * 9, WIDE - 32 - i * 18, WIDE - 32 - i * 18), paper.darkened(0.3), false, [4.0, 1.5, 1.5][i])
	draw_circle(Vector2(256, 262), 134, kraft.darkened(0.35), true, -1.0, true)
	draw_circle(Vector2(256, 264), 130, Color("14100e"), true, -1.0, true)
	_draw_label(Vector2(256, 264), 118.0)
	for corner: Vector2 in [Vector2(76, 92), Vector2(436, 92), Vector2(76, 440), Vector2(436, 440)]:
		for i: int in 5:
			draw_arc(corner, 8.0 + i * 6.0, 0, TAU, 32, paper.darkened(0.25), 2.0, true)
	_type("deco", _company(), Vector2(110, 96), 42, paper.darkened(0.35), 292, HORIZONTAL_ALIGNMENT_CENTER)
	_type("serif", "Play with a fresh needle", Vector2(110, 446), 19, paper.darkened(0.35), 292, HORIZONTAL_ALIGNMENT_CENTER)


# The disc label and the back


func _draw_label(middle: Vector2, radius: float) -> void:
	var part := radius / 252.0
	var ring := paper if paper.get_luminance() < 0.75 or side == Face.FRONT else paper.darkened(0.04)
	draw_circle(middle, radius, ring, true, -1.0, true)
	draw_arc(middle, radius * 0.94, 0, TAU, 96, accent, 5.0 * part, true)
	draw_arc(middle, radius * 0.38, 0, TAU, 64, accent.lerp(ring, 0.5), 2.0 * part, true)
	var left := middle.x - radius
	var wide := radius * 2.0
	draw_set_transform(Vector2.ZERO)
	_type("deco", _company(), Vector2(left + wide * 0.16, middle.y - 118 * part), 52 * part, ink, wide * 0.68, HORIZONTAL_ALIGNMENT_CENTER)
	_type("sign", "SIDE ONE", Vector2(left + 40 * part, middle.y + 8 * part), 21 * part, ink)
	_type("sign", "%d RPM" % int(record.get("speed", 33)), Vector2(middle.x + 104 * part, middle.y + 8 * part), 21 * part, ink, 108 * part, HORIZONTAL_ALIGNMENT_RIGHT)
	_type("sign", String(record.get("title", "")), Vector2(left + wide * 0.09, middle.y + 108 * part), 40 * part, ink, wide * 0.82, HORIZONTAL_ALIGNMENT_CENTER)
	_type("sign_light", String(record.get("artist", "")), Vector2(left + wide * 0.15, middle.y + 146 * part), 25 * part, ink, wide * 0.7, HORIZONTAL_ALIGNMENT_CENTER)
	_type("sign_light", str(int(record.get("year", 0))), Vector2(left, middle.y + 194 * part), 22 * part, accent if accent.get_luminance() > ring.get_luminance() + 0.1 else ink, wide, HORIZONTAL_ALIGNMENT_CENTER)
	draw_circle(middle, 11 * part, Color("0a0a0a"), true, -1.0, true)


func _draw_back() -> void:
	var sheet := Color("ece3cd").lerp(paper, 0.08)
	var dark := Color("2a2521")
	_rect(0, 0, WIDE, WIDE, sheet)
	_rect(0, 0, WIDE, 14, paper)
	_rect(0, 14, WIDE, 4, accent)
	_type("sign", String(record.get("title", "")), Vector2(30, 66), 34, dark, 452)
	_type("sign_light", String(record.get("artist", "")), Vector2(30, 92), 19, dark, 452)
	_rect(30, 106, 452, 1.5, dark)
	var y := 138.0
	var body := Lettering.font("serif")
	for note: String in record.get("notes", []):
		var tall := body.get_multiline_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, 452, 23).y
		draw_multiline_string(body, Vector2(30, y), note, HORIZONTAL_ALIGNMENT_LEFT, 452, 23, -1, dark)
		y += tall + 14
	_rect(30, 426, 452, 1.5, dark)
	_type("deco", _company(), Vector2(30, 462), 30, dark, 260)
	_type("sign_light", "%d RPM   %d" % [int(record.get("speed", 33)), int(record.get("year", 0))], Vector2(300, 460), 17, dark, 182, HORIZONTAL_ALIGNMENT_RIGHT)
	_type("sign_light", String(record.get("credit", "")), Vector2(30, 486), 13, dark.lightened(0.25), 452)
	if y < 340.0:
		draw_set_transform(Vector2(378, 388), -0.16)
		draw_rect(Rect2(-92, -24, 184, 40), Color(accent if accent.get_luminance() < 0.6 else Color("a8402a"), 0.75), false, 2.5)
		_type("bold", "HALFLIGHT 108.3", Vector2(-86, 6), 26, Color(accent if accent.get_luminance() < 0.6 else Color("a8402a"), 0.75), 172, HORIZONTAL_ALIGNMENT_CENTER)
		draw_set_transform(Vector2.ZERO)


# Pens


## The old recordings are the station's own copies. Who first issued them is in
## the credit on the back.
func _company() -> String:
	return "HALFLIGHT ARCHIVE" if int(record.get("speed", 33)) == 78 else String(record.get("label", "")).to_upper()


## The ring a record presses into its sleeve after years on a shelf.
func _wear() -> void:
	draw_arc(Vector2(256, 258), 238, 0.3, 2.7, 60, Color(1, 1, 1, 0.05), 5.0, true)
	draw_arc(Vector2(256, 258), 238, 3.6, 5.6, 60, Color(0, 0, 0, 0.06), 4.0, true)
	draw_rect(Rect2(1, 1, WIDE - 2, WIDE - 2), Color(1, 1, 1, 0.13), false, 2.5)


## The company's mark, in a corner.
func _mark(at: Vector2, tint: Color) -> void:
	_type("sign_light", String(record.get("label", "")).to_upper(), at - Vector2(220, 0), 12, tint, 220, HORIZONTAL_ALIGNMENT_RIGHT)


func _rect(x: float, y: float, w: float, h: float, tint: Color) -> void:
	draw_rect(Rect2(x, y, w, h), tint)


func _round_rect(x: float, y: float, w: float, h: float, radius: float, tint: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(int(radius))
	draw_style_box(style, Rect2(x, y, w, h))


func _shape(points: Array, tint: Color) -> void:
	var outline := PackedVector2Array()
	for point: Array in points:
		outline.append(Vector2(point[0], point[1]))
	draw_colored_polygon(outline, tint)


func _line(from: Vector2, to: Vector2, tint: Color, thick: float) -> void:
	draw_line(from, to, tint, thick, true)


func _ellipse(middle: Vector2, half: Vector2, tint: Color) -> void:
	var outline := PackedVector2Array()
	for i: int in 48:
		outline.append(middle + Vector2.from_angle(TAU * i / 48.0) * half)
	draw_colored_polygon(outline, tint)


## A petal from `root` out to `root + reach`, mirrored by `way`.
func _wing(root: Vector2, way: float, reach: Vector2, fat: float, tint: Color) -> void:
	var tip := Vector2(reach.x * way, reach.y)
	var across := tip.orthogonal().normalized()
	var outline := PackedVector2Array()
	for i: int in 24:
		var part := i / 24.0
		outline.append(root + tip * part + across * fat * sin(PI * pow(part, 1.7)))
	for i: int in 24:
		var part := 1.0 - i / 24.0
		outline.append(root + tip * part - across * fat * 0.75 * sin(PI * pow(part, 1.7)))
	draw_colored_polygon(outline, tint)


## Words on a line. With `wide`, they shrink until they fit.
func _type(font: String, words: String, at: Vector2, points: float, tint: Color, wide := -1.0,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var face := Lettering.font(font)
	var full := face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(points)).x
	if wide > 0.0 and full > wide:
		points *= wide / full * 0.99
	draw_string(face, at, words, align, wide, maxi(roundi(points), 1), tint)
