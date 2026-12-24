class_name PosterArt
extends Control
## The theater's posters. Real ones are pictures in art/theater_posters, which
## tools/assets/vintage_posters.py fetches. The two for films that never existed
## belong to the manager's office, and are drawn here once, then shared.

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
	if about(id).has("picture"):
		_pictures[id] = load("res://art/theater_posters/%s.webp" % about(id).picture)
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
