class_name PosterArt
extends Control
## Draws the posters for films that never existed. Each picture is made once,
## then kept as a texture that every case shares.

const SIZE := Vector2(600, 900)
const DETAIL := 1.5
const INK := Color(0.07, 0.04, 0.045)
const CREAM := Color(0.95, 0.88, 0.72)
const OXBLOOD := Color(0.42, 0.05, 0.07)
const RED := Color(0.72, 0.12, 0.09)
const GOLD := Color(0.86, 0.63, 0.27)

static var _pictures: Dictionary[String, Texture2D] = {}
static var _words: Dictionary = {}

var film := ""

var _fonts: Dictionary[String, Font] = {} # A font nobody holds loses its letters.


static func about(id: String) -> Dictionary:
	if _words.is_empty():
		_words = Building.read_json("res://data/theater/posters.json").posters
	return _words.get(id, {})


## Gives `use` the poster's picture, now or once it is drawn.
static func picture(id: String, from: Node, use: Callable) -> void:
	if _pictures.has(id):
		use.call(_pictures[id])
		return
	if DisplayServer.get_name() == "headless" or about(id).is_empty():
		return
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIZE * DETAIL)
	viewport.size_2d_override = Vector2i(SIZE)
	viewport.size_2d_override_stretch = true
	viewport.disable_3d = true
	viewport.msaa_2d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var art := PosterArt.new()
	art.film = id
	art.size = SIZE
	viewport.add_child(art)
	from.add_child(viewport)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(viewport):
		return
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	image.generate_mipmaps()
	_pictures[id] = ImageTexture.create_from_image(image)
	if use.is_valid():
		use.call(_pictures[id])


func _draw() -> void:
	match film:
		"last_audience":
			_last_audience()
		"row_f":
			_row_f()
		"projectionists_wife":
			_projectionists_wife()
		"midnight":
			_midnight()
		"quiet_reel":
			_quiet_reel()
		"intermission":
			_intermission()
		"green_guest":
			_green_guest()
		"thirteenth_stop":
			_thirteenth_stop()
		"moon_local":
			_moon_local()
		"cold_coffee":
			_cold_coffee()
		"same_popcorn":
			_same_popcorn()
		"gull_rock":
			_gull_rock()
	_age()


# Pictures ---------------------------------------------------------------

func _last_audience() -> void:
	_shade(Rect2(0, 0, 600, 900), Color(0.16, 0.02, 0.035), INK)
	# The light of the screen, falling on everybody.
	var screen := Rect2(105, 262, 390, 236)
	for i: int in 14:
		draw_rect(screen.grow(8.0 * (14 - i)), Color(1.0, 0.78, 0.45, 0.018 + i * 0.004))
	draw_rect(screen, Color(1.0, 0.94, 0.76))
	for i: int in 9: # Curtains to each side of it.
		for side: float in [-1.0, 1.0]:
			var x := 300.0 + side * (205 + i * 12)
			draw_rect(Rect2(x - 6, 234, 12, 300), OXBLOOD.darkened(0.55 if i % 2 == 0 else 0.15))
	draw_rect(Rect2(74, 222, 452, 16), GOLD.darkened(0.3))
	for row: int in 5:
		var near := row / 4.0
		var y := 545.0 + row * 62 + near * near * 60
		var wide := lerpf(39, 100, near)
		var tint := Color(0.22, 0.05, 0.05).lerp(INK, near)
		var count := ceili(620.0 / wide) + 1
		var shift := (row % 2) * wide / 2.0
		for i: int in count:
			var x := i * wide - shift
			var head := wide * 0.27
			var facing := row == 3 and i == 5
			var up := sin(i * 5.3 + row * 2.1) * wide * 0.06
			_oval(Vector2(x, y + up), Vector2(head * 0.84, head), CREAM if facing else tint)
			_oval(Vector2(x, y + up + head * 2.05), Vector2(wide * 0.46, head * 1.15), tint)
			if facing: # One of them has turned round.
				_oval(Vector2(x, y + up - head * 0.72), Vector2(head * 0.92, head * 0.36), tint)
				for side: float in [-1.0, 1.0]:
					_oval(Vector2(x + side * head * 0.34, y + up + head * 0.12), Vector2(head * 0.15, head * 0.15), INK)
			elif row < 4: # A rim of screen light on their hair.
				draw_arc(Vector2(x, y + up), head * 0.93, PI * 1.15, PI * 1.85, 16, Color(1.0, 0.8, 0.5, 0.5 - near * 0.32), 2.0, true)
		draw_rect(Rect2(0, y + wide * 0.62, 600, 200), Color(tint, 0.86))
	_centered("THE LAST", 300, 104, "deco", 76, CREAM)
	_fit("AUDIENCE", 202, "deco", 508, GOLD)
	_billing(CREAM, 838)


func _row_f() -> void:
	draw_rect(Rect2(0, 0, 600, 900), RED)
	# Rows of seats seen from above, all shut but one.
	for row: int in 7:
		for i: int in 7:
			var at := Vector2(22 + i * 82, 296 + row * 70)
			var kept := row == 4 and i == 4
			_seat(at, Color(0.27, 0.025, 0.04) if not kept else CREAM, Color(0.4, 0.045, 0.055) if not kept else Color(1.0, 0.97, 0.86))
	var spot := PackedVector2Array([Vector2(470, 0), Vector2(520, 0), Vector2(454, 600), Vector2(330, 600)])
	draw_colored_polygon(spot, Color(1.0, 0.92, 0.65, 0.22))
	_oval(Vector2(383, 603), Vector2(66, 48), Color(1.0, 0.92, 0.65, 0.18))
	draw_rect(Rect2(0, 0, 600, 250), CREAM)
	draw_rect(Rect2(0, 250, 600, 10), INK)
	draw_string(_font("bold"), Vector2(32, 208), "ROW", HORIZONTAL_ALIGNMENT_LEFT, -1, 214, INK)
	draw_circle(Vector2(482, 128), 98, OXBLOOD)
	_centered("F", 482, 192, "deco", 176, CREAM)
	draw_rect(Rect2(0, 796, 600, 104), INK)
	_billing(CREAM, 838)


func _projectionists_wife() -> void:
	_shade(Rect2(0, 0, 600, 900), Color(0.02, 0.1, 0.11), Color(0.01, 0.025, 0.035))
	var lamp := Vector2(70, 190)
	for i: int in 9: # The beam, in flat deco bands.
		var spread := 0.085 * (9 - i)
		var middle := 0.98
		var far := PackedVector2Array([lamp, lamp + Vector2.from_angle(middle - spread) * 1100, lamp + Vector2.from_angle(middle + spread) * 1100])
		draw_colored_polygon(far, Color(0.98, 0.83, 0.5, 0.05 + 0.012 * i))
	var dust := RandomNumberGenerator.new()
	dust.seed = 7
	for i: int in 260:
		var away := dust.randf_range(90, 900)
		var at := lamp + Vector2.from_angle(0.98 + dust.randf_range(-0.5, 0.5)) * away
		draw_circle(at, dust.randf_range(0.5, 1.9), Color(1, 0.93, 0.7, dust.randf_range(0.15, 0.6)))
	# Her, made of the light: pale on the lit side, nothing on the other.
	var gown := PackedVector2Array([
		Vector2(318, 390), Vector2(296, 408), Vector2(286, 452), Vector2(300, 520), Vector2(288, 610), Vector2(262, 720),
		Vector2(236, 800), Vector2(500, 800), Vector2(430, 712), Vector2(392, 610), Vector2(376, 520), Vector2(392, 452),
		Vector2(386, 408), Vector2(362, 390)])
	draw_colored_polygon(gown, CREAM)
	var dark := PackedVector2Array([
		Vector2(350, 390), Vector2(348, 452), Vector2(352, 520), Vector2(366, 610), Vector2(404, 712), Vector2(460, 800),
		Vector2(500, 800), Vector2(430, 712), Vector2(392, 610), Vector2(376, 520), Vector2(392, 452), Vector2(386, 408), Vector2(362, 390)])
	draw_colored_polygon(dark, Color(0.06, 0.2, 0.2))
	for i: int in 6:
		draw_line(Vector2(318 + i * 6, 530), Vector2(262 + i * 32, 800), Color(0.75, 0.6, 0.36, 0.55), 1.6, true)
	draw_colored_polygon(PackedVector2Array([Vector2(328, 340), Vector2(352, 340), Vector2(356, 394), Vector2(324, 394)]), CREAM)
	_oval(Vector2(339, 312), Vector2(30, 39), CREAM)
	# A bobbed cap of hair, and one closed eye.
	draw_colored_polygon(PackedVector2Array([
		Vector2(304, 322), Vector2(300, 290), Vector2(316, 266), Vector2(344, 260), Vector2(372, 274), Vector2(384, 304),
		Vector2(378, 344), Vector2(358, 350), Vector2(362, 316), Vector2(344, 296), Vector2(320, 296)]), INK)
	draw_arc(Vector2(326, 313), 7, 0.2, PI - 0.2, 10, INK, 2.2, true)
	draw_line(Vector2(320, 336), Vector2(331, 336), RED, 4.0, true)
	# Her raised arm, reaching for the lens.
	draw_polyline(PackedVector2Array([Vector2(304, 412), Vector2(240, 392), Vector2(172, 300)]), CREAM, 15.0, true)
	draw_circle(Vector2(240, 392), 7.5, CREAM)
	for i: int in 4:
		draw_line(Vector2(172, 300), Vector2(148 + i * 8, 262 + absf(i - 1.5) * 5), CREAM, 4.0, true)
	for i: int in 5: # The lens.
		draw_arc(lamp, 22 + i * 13, 0, TAU, 48, Color(GOLD, 0.95 - i * 0.17), 3.5, true)
	draw_circle(lamp, 19, Color(1.0, 0.97, 0.85))
	draw_string(_font("deco"), Vector2(176, 84), "THE", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, GOLD)
	draw_string(_font("script"), Vector2(172, 150), "Projectionist's", HORIZONTAL_ALIGNMENT_LEFT, -1, 66, CREAM)
	draw_string(_font("deco"), Vector2(398, 224), "WIFE", HORIZONTAL_ALIGNMENT_LEFT, -1, 60, GOLD)
	draw_rect(Rect2(0, 800, 600, 4), GOLD)
	_billing(CREAM, 846)


func _midnight() -> void:
	_shade(Rect2(0, 0, 600, 900), Color(0.03, 0.035, 0.13), Color(0.3, 0.06, 0.11))
	for i: int in 24: # Searchlights behind the tower.
		var angle := -PI + PI * (i + 0.5) / 24.0
		var tint := Color(0.95, 0.7, 0.32, 0.15 if i % 2 == 0 else 0.04)
		draw_colored_polygon(PackedVector2Array([Vector2(300, 640), Vector2(300, 640) + Vector2.from_angle(angle - 0.05) * 1000,
			Vector2(300, 640) + Vector2.from_angle(angle + 0.05) * 1000]), tint)
	draw_circle(Vector2(300, 338), 118, Color(0.97, 0.88, 0.65))
	draw_arc(Vector2(300, 338), 106, 0, TAU, 64, OXBLOOD, 2.5, true)
	for i: int in 12: # The moon is a clock.
		var way := Vector2.from_angle(TAU * i / 12.0)
		draw_line(Vector2(300, 338) + way * 90, Vector2(300, 338) + way * 101, OXBLOOD, 5.0, true)
	draw_line(Vector2(300, 338), Vector2(300, 254), INK, 7.0, true)
	draw_line(Vector2(300, 338), Vector2(300, 278), INK, 11.0, true)
	var steps: Array[Vector2] = [Vector2(250, 640), Vector2(196, 590), Vector2(140, 530), Vector2(86, 470), Vector2(40, 412)]
	for i: int in steps.size(): # The setback tower.
		var half := steps[i].x / 2.0
		var top := 900.0 - steps[i].y - 8.0
		var face := Color(0.1, 0.035, 0.07).lightened(i * 0.018)
		draw_rect(Rect2(300 - half, top, half * 2, 900 - top), face)
		draw_rect(Rect2(300 - half, top, half * 2, 4), GOLD)
	var seen := RandomNumberGenerator.new()
	seen.seed = 12
	for row: int in 17:
		var y := 372.0 + row * 24
		for i: int in 11:
			var x := 300.0 + (i - 5) * 22
			var half := 20.0
			for step: Vector2 in steps:
				if y > 900.0 - step.y:
					half = maxf(half, step.x / 2.0 - 8)
			if absf(x - 300) > half - 5:
				continue
			var dark := row == 10
			draw_rect(Rect2(x - 4, y, 8, 14), Color(0.03, 0.01, 0.03) if dark else Color(1.0, 0.8, 0.42, seen.randf_range(0.55, 1.0)))
	# The marquee, and people going in.
	draw_rect(Rect2(120, 700, 360, 54), OXBLOOD)
	draw_rect(Rect2(128, 708, 344, 38), CREAM)
	_centered("TONIGHT", 300, 738, "sign", 34, INK)
	for i: int in 25:
		for y: float in [700.0, 754.0]:
			draw_circle(Vector2(120 + i * 15, y), 4.2, Color(1.0, 0.9, 0.6))
	draw_rect(Rect2(0, 758, 600, 142), INK)
	for i: int in 15:
		var x := 52.0 + i * 36
		draw_circle(Vector2(x, 770), 7.5, INK.lightened(0.24))
		draw_rect(Rect2(x - 9, 776, 18, 34), INK.lightened(0.24))
	_fit("MIDNIGHT", 116, "neon", 540, Color(1.0, 0.85, 0.5))
	_centered("AT THE HALCYON", 300, 172, "deco", 44, CREAM)
	_billing(CREAM, 846)


func _quiet_reel() -> void:
	draw_rect(Rect2(0, 0, 600, 900), Color(0.9, 0.82, 0.64))
	var eye := Vector2(300, 440)
	for i: int in 26: # A spiral of black film winding into the pupil.
		var ring := 420.0 - i * 13.5
		draw_circle(eye, ring, INK if i % 2 == 0 else Color(0.9, 0.82, 0.64).lerp(RED, i / 26.0))
	draw_circle(eye, 128, INK)
	draw_circle(eye, 118, Color(0.8, 0.13, 0.1))
	for i: int in 5: # The reel's holes make the iris.
		_oval(eye + Vector2.from_angle(TAU * i / 5.0 - PI / 2.0) * 78, Vector2(27, 27), INK)
	draw_circle(eye, 40, INK)
	draw_circle(eye, 9, CREAM)
	for lid: float in [-1.0, 1.0]: # Two lids close over it.
		var edge := PackedVector2Array([Vector2(-10, 440 + lid * 560), Vector2(-10, 440)])
		for i: int in 41:
			var x := -10.0 + 620.0 * i / 40.0
			edge.append(Vector2(x, 440 + lid * 232 * sin(PI * i / 40.0)))
		edge.append(Vector2(610, 440 + lid * 560))
		draw_colored_polygon(edge, Color(0.9, 0.82, 0.64))
		var rim := edge.slice(2, 43)
		draw_polyline(rim, INK, 10.0, true)
	for i: int in 13: # Lashes of loose film.
		var along := 0.12 + 0.76 * i / 12.0
		var from := Vector2(-10 + 620 * along, 440 - 232 * sin(PI * along))
		var way := Vector2((along - 0.5) * 1.5, -1).normalized()
		draw_line(from, from + way * (34 + 12 * sin(i * 2.4)), INK, 7.0, true)
	draw_rect(Rect2(0, 0, 600, 8), INK)
	_centered("THE", 118, 104, "serif_bold", 50, RED)
	_centered("QUIET", 376, 116, "serif_bold", 108, INK)
	_fit("REEL", 772, "serif_bold", 380, INK)
	_billing(INK, 836)


func _intermission() -> void:
	draw_rect(Rect2(0, 0, 600, 900), OXBLOOD)
	for i: int in 30: # A curtain, right down to the boards.
		var x := i * 20.0
		_shade_across(Rect2(x, 0, 10, 742), Color(0.36, 0.03, 0.05), Color(0.72, 0.11, 0.1))
		_shade_across(Rect2(x + 10, 0, 10, 742), Color(0.72, 0.11, 0.1), Color(0.36, 0.03, 0.05))
	for i: int in 4: # Swags along the top.
		var middle := Vector2(75 + i * 150, -14)
		for j: int in 6:
			_oval(middle, Vector2(88 - j * 13, 104 - j * 17), OXBLOOD.lerp(Color(0.8, 0.16, 0.12), j / 7.0).darkened(0.3 if j % 2 == 0 else 0.0))
		draw_arc(middle, 98, 0.35, PI - 0.35, 30, GOLD, 6.0, true)
	draw_rect(Rect2(0, 734, 600, 8), GOLD)
	draw_rect(Rect2(0, 742, 600, 158), Color(0.2, 0.1, 0.05))
	for i: int in 7:
		draw_line(Vector2(300 + (i - 3) * 90, 742), Vector2(300 + (i - 3) * 190, 900), Color(0.1, 0.045, 0.03), 3.0, true)
	for side: float in [-1.0, 1.0]: # Somebody is standing behind it.
		var x := 418.0 + side * 25
		draw_rect(Rect2(x - 9, 712, 18, 25), CREAM)
		_oval(Vector2(x + side * 9, 744), Vector2(28, 12), INK)
		_oval(Vector2(x + side * 17, 740), Vector2(10, 4), Color(0.6, 0.55, 0.5))
	# The card on an easel.
	draw_line(Vector2(116, 540), Vector2(70, 790), INK, 9.0, true)
	draw_line(Vector2(264, 540), Vector2(310, 790), INK, 9.0, true)
	draw_rect(Rect2(76, 262, 448, 300), INK)
	draw_rect(Rect2(84, 254, 440, 300), CREAM)
	draw_rect(Rect2(96, 266, 416, 276), GOLD.darkened(0.25), false, 4.0)
	_fit_at("INTERMISSION", 304, 348, "deco", 376, INK)
	var clock := Vector2(304, 448)
	draw_circle(clock, 66, INK)
	draw_circle(clock, 59, Color(1.0, 0.97, 0.88))
	for i: int in 12:
		var way := Vector2.from_angle(TAU * i / 12.0)
		draw_line(clock + way * 46, clock + way * 54, INK, 4.0, true)
	draw_circle(clock, 6, INK) # It has no hands.
	_billing(CREAM, 838)


func _green_guest() -> void:
	_shade(Rect2(0, 0, 600, 900), Color(0.95, 0.62, 0.2), Color(0.75, 0.16, 0.1))
	draw_circle(Vector2(300, 400), 250, Color(1.0, 0.85, 0.45, 0.55))
	var green := Color(0.16, 0.33, 0.17)
	var lit := Color(0.35, 0.55, 0.24)
	# He stands behind the towers and leans over them.
	_oval(Vector2(300, 640), Vector2(200, 250), green)
	for side: float in [-1.0, 1.0]:
		draw_polyline(PackedVector2Array([Vector2(300 + side * 150, 500), Vector2(300 + side * 236, 420), Vector2(300 + side * 214, 560)]), green, 76.0, true)
		draw_circle(Vector2(300 + side * 236, 420), 38, green)
		_oval(Vector2(300 + side * 72, 262), Vector2(22, 46), green)
	_oval(Vector2(300, 372), Vector2(142, 118), green)
	_oval(Vector2(300, 352), Vector2(122, 86), lit)
	for side: float in [-1.0, 1.0]:
		draw_circle(Vector2(300 + side * 48, 346), 34, CREAM)
		draw_circle(Vector2(300 + side * 42, 356), 14, INK)
		draw_line(Vector2(300 + side * 86, 296), Vector2(300 + side * 20, 312), INK, 9.0, true)
	draw_arc(Vector2(300, 400), 52, 0.25, PI - 0.25, 24, INK, 9.0, true)
	for i: int in 4:
		var x := 266.0 + i * 23
		draw_colored_polygon(PackedVector2Array([Vector2(x - 7, 438), Vector2(x + 7, 438), Vector2(x, 454)]), CREAM)
	var luck := RandomNumberGenerator.new()
	luck.seed = 33
	for row: int in 2: # Two rows of towers, the near one darker.
		var x := -20.0
		while x < 600.0:
			var wide := luck.randf_range(48, 86)
			var top := luck.randf_range(520, 640) + row * 90 + (70 if absf(x + wide / 2.0 - 300) < 120 else 0)
			var face := Color(0.3, 0.07, 0.09) if row == 0 else INK
			draw_rect(Rect2(x, top, wide - 4, 900 - top), face)
			draw_rect(Rect2(x + wide * 0.3, top - 24, wide * 0.35, 26), face)
			for window: int in int((800 - top) / 22):
				for column: int in int((wide - 16) / 14):
					if luck.randf() < 0.45:
						draw_rect(Rect2(x + 8 + column * 14, top + 12 + window * 22, 7, 11), Color(1.0, 0.8, 0.4))
			x += wide
	for side: float in [-1.0, 1.0]: # Fingers over the roofs.
		for i: int in 3:
			_oval(Vector2(300 + side * (196 + i * 24), 596), Vector2(13, 28), lit)
	draw_rect(Rect2(0, 790, 600, 110), INK)
	_centered("THE", 300, 66, "serif_bold", 44, INK)
	_fit("GREEN GUEST", 158, "sign", 530, INK)
	_billing(CREAM, 836)


func _thirteenth_stop() -> void:
	draw_rect(Rect2(0, 0, 600, 900), Color(0.05, 0.12, 0.13))
	for i: int in 9: # A shaft going down for ever.
		var inside := Rect2(0, 0, 600, 900).grow_individual(-i * 30, -230 - i * 17, -i * 30, -90 - i * 26)
		draw_rect(inside, Color(0.05, 0.12, 0.13).lerp(Color(0.01, 0.015, 0.02), i / 8.0))
		draw_rect(inside, Color(GOLD, 0.5 - i * 0.045), false, 2.5)
	# The dial over the doors.
	var hub := Vector2(300, 306)
	draw_circle(hub, 214, INK)
	for i: int in 7:
		draw_arc(hub, 210 - i * 5, PI, TAU, 60, GOLD.darkened(i * 0.12), 4.0, true)
	draw_rect(Rect2(76, 306, 448, 230), Color(0.05, 0.12, 0.13))
	draw_rect(Rect2(76, 304, 448, 7), GOLD)
	var stops: Array[String] = ["10", "11", "12", "14", "15", "16"]
	for i: int in stops.size():
		var way := Vector2.from_angle(PI + PI * (i + 0.5) / 6.0)
		var at := hub + way * 144
		_centered(stops[i], at.x, at.y + 14, "deco", 40, CREAM)
	var arrow := Vector2.from_angle(PI + PI * 3.0 / 6.0)
	draw_line(hub, hub + arrow * 158, RED, 9.0, true)
	draw_colored_polygon(PackedVector2Array([hub + arrow * 186, hub + arrow * 146 + Vector2(15, 0), hub + arrow * 146 - Vector2(15, 0)]), RED)
	draw_circle(hub, 20, GOLD)
	# Doors, open by the width of a hand.
	draw_rect(Rect2(150, 352, 300, 420), INK)
	for side: float in [-1.0, 1.0]:
		var from := 300.0 + side * 24 if side > 0 else 160.0
		_shade_across(Rect2(from, 362, 116, 410), Color(0.55, 0.38, 0.16), Color(0.86, 0.63, 0.27))
		for i: int in 4:
			draw_line(Vector2(from + 14 + i * 29, 370), Vector2(from + 14 + i * 29, 768), Color(0.25, 0.14, 0.05), 3.0, true)
	draw_rect(Rect2(276, 362, 48, 410), Color(1.0, 0.93, 0.7))
	for i: int in 4: # Somebody's fingers round the edge.
		_oval(Vector2(320, 548 + i * 19), Vector2(20, 8), INK)
	draw_rect(Rect2(0, 772, 600, 128), INK)
	_centered("THE THIRTEENTH", 300, 836 - 756, "deco", 52, CREAM)
	_billing(CREAM, 838)
	draw_rect(Rect2(196, 640, 208, 76), RED)
	_centered("STOP", 300, 700, "deco", 62, CREAM)


func _moon_local() -> void:
	_shade(Rect2(0, 0, 600, 900), Color(0.03, 0.05, 0.16), Color(0.11, 0.22, 0.36))
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	for i: int in 150:
		draw_circle(Vector2(luck.randf() * 600, luck.randf() * 700), luck.randf_range(0.7, 2.6), Color(CREAM, luck.randf_range(0.3, 1.0)))
	draw_circle(Vector2(430, 300), 186, Color(0.96, 0.87, 0.63))
	draw_circle(Vector2(430, 300), 172, Color(1.0, 0.94, 0.75))
	for crater: Vector3 in [Vector3(480, 220, 30), Vector3(368, 262, 20), Vector3(500, 340, 40), Vector3(420, 402, 25), Vector3(426, 208, 13)]:
		draw_circle(Vector2(crater.x, crater.y), crater.z, Color(0.88, 0.76, 0.5))
		draw_arc(Vector2(crater.x, crater.y), crater.z, 2.4, 5.4, 20, Color(0.62, 0.48, 0.28), 3.5, true)
	# The line leaves the city and climbs in one long curve.
	var rail := PackedVector2Array()
	for i: int in 41:
		var t := i / 40.0
		rail.append(Vector2(-30, 790).bezier_interpolate(Vector2(300, 800), Vector2(250, 590), Vector2(382, 330), t))
	draw_polyline(rail, GOLD, 9.0, true)
	for i: int in range(1, 40, 2):
		var across := (rail[i + 1] - rail[i]).orthogonal().normalized() * lerpf(20, 6, i / 40.0)
		draw_line(rail[i] - across, rail[i] + across, GOLD.darkened(0.35), 5.0, true)
	for i: int in range(3, 26, 6): # Trestles.
		draw_line(rail[i], Vector2(rail[i].x, 900), GOLD.darkened(0.55), 5.0, true)
	for car: int in 4:
		var from := 7 + car * 6
		var a := rail[from]
		var b := rail[from + 5]
		var up := (b - a).orthogonal().normalized() * lerpf(62, 36, car / 3.0)
		if up.y > 0:
			up = -up
		var gap := (b - a) * 0.06
		draw_colored_polygon(PackedVector2Array([a + gap + up * 0.14, b - gap + up * 0.14, b - gap + up, a + gap + up]), RED if car < 3 else OXBLOOD)
		for i: int in 4:
			var at := a.lerp(b, 0.2 + i * 0.2) + up * 0.62
			_oval(at, Vector2(up.length() * 0.13, up.length() * 0.18), Color(1.0, 0.86, 0.5))
			if car == 1 and i == 2:
				draw_circle(at + Vector2(0, 2), up.length() * 0.09, INK)
	draw_rect(Rect2(0, 786, 600, 114), INK)
	draw_string(_font("sign"), Vector2(34, 92), "LAST LOCAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 74, CREAM)
	draw_string(_font("sign_light"), Vector2(36, 146), "TO THE", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, GOLD)
	draw_string(_font("sign"), Vector2(34, 226), "MOON", HORIZONTAL_ALIGNMENT_LEFT, -1, 92, CREAM)
	_billing(CREAM, 836)


func _gull_rock() -> void:
	_shade(Rect2(0, 0, 600, 900), Color(0.02, 0.05, 0.09), Color(0.07, 0.24, 0.28))
	var lamp := Vector2(392, 318)
	for i: int in 7:
		for side: float in [-1.0, 1.0]:
			var middle := PI + 0.2 if side < 0 else 0.16
			var spread := 0.045 * (7 - i)
			draw_colored_polygon(PackedVector2Array([lamp, lamp + Vector2.from_angle(middle - spread) * 900, lamp + Vector2.from_angle(middle + spread) * 900]), Color(1.0, 0.86, 0.5, 0.075))
	draw_colored_polygon(PackedVector2Array([Vector2(358, 356), Vector2(426, 356), Vector2(452, 690), Vector2(332, 690)]), CREAM)
	for i: int in 3: # Its bands.
		var top := 410.0 + i * 100
		var half := lerpf(38, 58, i / 2.7)
		draw_colored_polygon(PackedVector2Array([Vector2(392 - half, top), Vector2(392 + half, top), Vector2(392 + half + 4, top + 46), Vector2(392 - half - 4, top + 46)]), RED)
	draw_rect(Rect2(346, 346, 92, 11), INK)
	draw_rect(Rect2(364, 290, 56, 56), Color(1.0, 0.93, 0.65))
	draw_colored_polygon(PackedVector2Array([Vector2(354, 292), Vector2(392, 250), Vector2(430, 292)]), INK)
	for x: float in [364.0, 392.0, 420.0]:
		draw_line(Vector2(x, 290), Vector2(x, 346), INK, 3.5, true)
	draw_circle(Vector2(382, 322), 7, INK) # The keeper, or somebody.
	draw_rect(Rect2(375, 328, 14, 18), INK)
	draw_colored_polygon(PackedVector2Array([Vector2(180, 800), Vector2(250, 716), Vector2(320, 676), Vector2(470, 672), Vector2(540, 726), Vector2(600, 744), Vector2(600, 800)]), INK)
	for row: int in 6: # The sea, cut in scallops.
		var y := 716.0 + row * 19
		var tint := Color(0.05, 0.2, 0.25).lerp(Color(0.4, 0.62, 0.6), row / 6.0 if row % 2 == 0 else 0.12)
		for i: int in 14:
			draw_circle(Vector2(i * 48 - (row % 2) * 24, y + 22), 26, tint)
	# An empty boat.
	draw_colored_polygon(PackedVector2Array([Vector2(82, 734), Vector2(226, 726), Vector2(202, 766), Vector2(106, 770)]), Color(0.45, 0.2, 0.1))
	draw_line(Vector2(82, 734), Vector2(226, 726), GOLD, 4.0, true)
	draw_rect(Rect2(0, 792, 600, 108), INK)
	_centered("THE LIGHT AT", 210, 92, "serif_bold", 46, CREAM)
	_fit("GULL ROCK", 196, "serif_bold", 520, GOLD)
	_billing(CREAM, 838)


func _cold_coffee() -> void:
	draw_rect(Rect2(0, 0, 600, 900), Color(0.08, 0.09, 0.12))
	for i: int in 9: # Street light through a blind.
		var y := 250.0 + i * 46
		draw_colored_polygon(PackedVector2Array([Vector2(0, y), Vector2(600, y - 90), Vector2(600, y - 66), Vector2(0, y + 24)]), Color(0.95, 0.72, 0.36, 0.5))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 668), Vector2(600, 612), Vector2(600, 900), Vector2(0, 900)]), Color(0.34, 0.05, 0.06))
	draw_line(Vector2(0, 668), Vector2(600, 612), GOLD, 6.0, true)
	_oval(Vector2(290, 706), Vector2(190, 42), Color(0.12, 0.02, 0.03))
	_oval(Vector2(300, 692), Vector2(184, 40), CREAM)
	_oval(Vector2(300, 688), Vector2(130, 26), CREAM.darkened(0.2))
	draw_arc(Vector2(418, 584), 44, -1.5, 1.7, 24, CREAM, 17.0, true)
	var cup := PackedVector2Array()
	for i: int in 21:
		var a := PI * i / 20.0
		cup.append(Vector2(300 + cos(a) * 118, 544 + pow(sin(a), 0.7) * 146))
	draw_colored_polygon(cup, CREAM)
	_oval(Vector2(300, 544), Vector2(118, 27), CREAM.lightened(0.4))
	_oval(Vector2(300, 547), Vector2(104, 20), Color(0.15, 0.06, 0.03))
	draw_arc(Vector2(252, 566), 15, 0.1, PI - 0.1, 14, RED, 9.0, true) # Lipstick.
	for curl: int in 3: # The steam is nearly a face.
		var line := PackedVector2Array()
		for i: int in 30:
			var t := i / 29.0
			line.append(Vector2(262 + curl * 38 + sin(t * 7.0 + curl * 2.0) * (10 + 34 * t), 528 - t * 236))
		draw_polyline(line, Color(1, 0.97, 0.9, 0.5), 9.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(436, 744), Vector2(560, 724), Vector2(576, 772), Vector2(450, 792)]), Color(0.93, 0.86, 0.7))
	draw_line(Vector2(456, 762), Vector2(548, 747), INK, 2.5, true)
	draw_line(Vector2(460, 776), Vector2(520, 766), INK, 2.5, true)
	_fit("COLD", 104, "bold", 190, CREAM)
	_fit("COFFEE", 238, "bold", 400, RED.lightened(0.1))
	_billing(CREAM, 846)


func _same_popcorn() -> void:
	_shade(Rect2(0, 0, 600, 900), Color(0.1, 0.03, 0.12), Color(0.36, 0.05, 0.12))
	for i: int in 10:
		draw_circle(Vector2(300, 480), 300.0 - i * 20, Color(1.0, 0.72, 0.4, 0.035))
	var luck := RandomNumberGenerator.new()
	luck.seed = 21
	for i: int in 90: # Popcorn, heaped and jumping.
		var at := Vector2(luck.randf_range(196, 404), luck.randf_range(434, 506))
		at.y += absf(at.x - 300) * 0.28
		if i > 78:
			at = Vector2(luck.randf_range(150, 450), luck.randf_range(270, 400))
		for j: int in 3:
			draw_circle(at + Vector2.from_angle(j * 2.1 + i) * 9, 11, Color(1.0, 0.95, 0.76).darkened(luck.randf() * 0.2))
		draw_circle(at, 4, GOLD)
	for i: int in 8: # A striped box.
		var top := 188.0 + i * 28
		var bottom := 220.0 + i * 20
		draw_colored_polygon(PackedVector2Array([Vector2(top, 512), Vector2(top + 28, 512), Vector2(bottom + 20, 776), Vector2(bottom, 776)]), RED if i % 2 == 0 else CREAM)
	# A hand from each side, and one from above.
	_hand(Vector2(-20, 330), Vector2(214, 446), CREAM, INK)
	_hand(Vector2(620, 330), Vector2(386, 446), Color(0.72, 0.42, 0.27), Color(0.1, 0.2, 0.3))
	_hand(Vector2(330, 196), Vector2(304, 404), Color(0.42, 0.5, 0.47), Color(0.03, 0.01, 0.04))
	draw_rect(Rect2(0, 790, 600, 110), INK)
	_centered("The Same", 300, 92, "script", 78, CREAM)
	_fit("POPCORN", 188, "deco", 520, GOLD)
	_billing(CREAM, 836)


## An arm in a sleeve, ending in four fingers and a thumb.
func _hand(from: Vector2, to: Vector2, skin: Color, sleeve: Color) -> void:
	var way := (to - from).normalized()
	var side := way.orthogonal()
	var wrist := to - way * 52
	draw_line(from, wrist - way * 16, sleeve, 58.0, true)
	draw_line(wrist - way * 24, wrist - way * 12, CREAM, 50.0, true)
	draw_line(wrist - way * 14, wrist + way * 12, skin, 30.0, true)
	draw_circle(wrist + way * 24, 25, skin)
	for i: int in 4:
		var root := wrist + way * 34 + side * (i - 1.5) * 12
		draw_line(root, root + way * (38 - absf(i - 1.5) * 6) + side * (1.5 - i) * 3, skin, 11.0, true)
		draw_line(root + side * 6, root + way * 28 + side * 6, skin.darkened(0.3), 1.6, true)
	draw_line(wrist + way * 14 + side * 20, wrist + way * 42 + side * 34, skin, 12.0, true)


# Parts ------------------------------------------------------------------

func _font(id: String) -> Font:
	if not _fonts.has(id):
		_fonts[id] = Lettering.font(id)
	return _fonts[id]


func _billing(color: Color, y: float) -> void:
	var words := about(film)
	_centered(words.tagline, 300, y, "serif", 24, color)
	_centered("%s      %s      %s" % [String(words.studio).to_upper(), words.credits, words.year], 300, y + 34, "sign_light", 17, Color(color, 0.85))


func _centered(text: String, x: float, y: float, font: String, height: int, color: Color) -> void:
	var face := _font(font)
	var wide := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	draw_string(face, Vector2(x - wide / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)


## Words as large as fit a width.
func _fit(text: String, y: float, font: String, wide: float, color: Color) -> void:
	_fit_at(text, 300, y, font, wide, color)


func _fit_at(text: String, x: float, y: float, font: String, wide: float, color: Color) -> void:
	var at_100 := _font(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
	_centered(text, x, y, font, int(100.0 * wide / at_100), color)


func _oval(at: Vector2, half: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i: int in 40:
		points.append(at + Vector2.from_angle(TAU * i / 40.0) * half)
	draw_colored_polygon(points, color)


func _seat(at: Vector2, dark: Color, light: Color) -> void:
	var back := PackedVector2Array()
	for i: int in 13:
		back.append(at + Vector2(32, 26) + Vector2.from_angle(PI + PI * i / 12.0) * Vector2(31, 25))
	back.append(at + Vector2(63, 44))
	back.append(at + Vector2(1, 44))
	draw_colored_polygon(back, light)
	draw_rect(Rect2(at + Vector2(3, 46), Vector2(58, 12)), dark)
	for x: float in [-4.0, 60.0]:
		draw_rect(Rect2(at + Vector2(x, 28), Vector2(8, 32)), INK)


func _shade(area: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(_corners(area), PackedColorArray([top, top, bottom, bottom]))


func _shade_across(area: Rect2, left: Color, right: Color) -> void:
	draw_polygon(_corners(area), PackedColorArray([left, right, right, left]))


func _corners(area: Rect2) -> PackedVector2Array:
	return PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])


## Paper grain, the folds it was posted with, and a border.
func _age() -> void:
	var grain := RandomNumberGenerator.new()
	grain.seed = film.hash()
	for i: int in 2600:
		var at := Vector2(grain.randf() * 600, grain.randf() * 900)
		var dark := grain.randf() < 0.5
		draw_rect(Rect2(at, Vector2.ONE * grain.randf_range(0.7, 1.8)), Color(0, 0, 0, 0.13) if dark else Color(1, 0.95, 0.85, 0.09))
	for y: float in [225.0, 450.0, 675.0]:
		draw_rect(Rect2(0, y, 600, 1.4), Color(1, 0.95, 0.85, 0.12))
		draw_rect(Rect2(0, y + 1.4, 600, 1.4), Color(0, 0, 0, 0.16))
	draw_rect(Rect2(299, 0, 1.4, 900), Color(1, 0.95, 0.85, 0.08))
	draw_rect(Rect2(7, 7, 586, 886), CREAM, false, 14.0)
