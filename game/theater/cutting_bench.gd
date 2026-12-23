class_name CuttingBench
extends ScreenStation
## A flatbed editor. Pick shots from the films in the vault, put them in order,
## run them, and make a print to show in the auditorium.
##
## The origin is the middle of the glowing table top.

const KEY := "theater_cut"
const SHOT := 7.0 # Seconds.
const MOST := 10
const STILLS := 24
const STILL := Vector2(160, 120)
const PAPER := Color(0.93, 0.89, 0.78)
const INK := Color(0.17, 0.12, 0.09)
const FIRST_CUT: Array[Array] = [
	["subway", 0.0], ["skyscrapers", 142.35], ["usher", 104.5], ["manhatta", 403.4], ["usher", 316.5],
]

signal printed

var film := "skyscrapers"
var cut: Array[Dictionary] = []

var _preview: FilmPrint
var _bench: Control
var _message := ""
var _sheets: Dictionary[String, Texture2D] = {} # Held, or the stills draw as blanks.


static func saved_cut() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var kept: Variant = Save.section("stations").get(KEY)
	if kept is Array:
		for shot: Variant in kept:
			if shot is Dictionary and FilmPrint.films().has(shot.get("film", "")):
				result.append(shot)
	if result.is_empty():
		for shot: Array in FIRST_CUT:
			result.append(shot_at(shot[0], shot[1]))
	return result


static func shot_at(from_film: String, second: float) -> Dictionary:
	var end: float = FilmPrint.films()[from_film].seconds
	var start := clampf(second, 0.0, end - SHOT)
	return {"film": from_film, "from": start, "to": start + SHOT}


func _init() -> void:
	super()
	prompt = "Cut a film"
	screen_size = Vector2(1.12, 0.7)
	pixels = Vector2i(1280, 800)
	view_distance = 0.62
	hint = ""


func _ready() -> void:
	cut = saved_cut()
	super()
	_place_view()


func _place_view() -> void:
	view.position.z = screen_size.y / 2.0 / tan(deg_to_rad(Settings.field_of_view) / 2.0) * 1.14


func use(by: Player) -> void:
	_place_view()
	super(by)


func _make_interface() -> Control:
	_bench = Control.new()
	_bench.size = pixels
	_bench.mouse_filter = Control.MOUSE_FILTER_STOP
	_bench.draw.connect(_draw_bench)
	_bench.gui_input.connect(_on_input)
	_preview = FilmPrint.new()
	_preview.with_leader = false
	_preview.position = Vector2(40, 70)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.load_clips(cut)
	_preview.ended.connect(func() -> void:
		_preview.rewind()
		_preview.running = false
		_bench.queue_redraw())
	_bench.add_child(_preview)
	return _bench


func _finish() -> void:
	_preview.running = false
	super()


func _still_rect(i: int) -> Rect2:
	return Rect2(Vector2(480 + (i % 6) * 128, 120 + (i / 6) * 98), Vector2(122, 92))


func _slot_rect(i: int) -> Rect2:
	return Rect2(Vector2(40 + i * 120, 590), Vector2(114, 86))


func _film_rect(i: int) -> Rect2:
	return Rect2(Vector2(480 + (i % 3) * 256, 22 + (i / 3) * 46), Vector2(250, 40))


func _button_rect(i: int) -> Rect2:
	return Rect2(Vector2(40 + i * 212, 392), Vector2(200, 56))


func _on_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var names := FilmPrint.films().keys()
	for i: int in names.size():
		if _film_rect(i).has_point(click.position):
			film = names[i]
	for i: int in STILLS:
		if _still_rect(i).has_point(click.position):
			add_shot(film, (i + 0.5) / STILLS * float(FilmPrint.films()[film].seconds) - SHOT / 2.0)
	for i: int in cut.size():
		if _slot_rect(i).has_point(click.position):
			remove_shot(i)
			break
	if _button_rect(0).has_point(click.position):
		_preview.running = not _preview.running
	elif _button_rect(1).has_point(click.position):
		make_print()
	_bench.queue_redraw()


func add_shot(from_film: String, second: float) -> void:
	if cut.size() >= MOST:
		_message = "The reel is full. Take a shot out first."
		return
	cut.append(shot_at(from_film, second))
	_changed("Shot %d spliced in." % cut.size())


func remove_shot(i: int) -> void:
	cut.remove_at(i)
	_changed("Shot taken out.")


func _changed(words: String) -> void:
	_message = words
	_preview.load_clips(cut)
	_preview.running = false
	Sounds.play(self, "splice", Vector3.ZERO, -10.0)


func make_print() -> void:
	if cut.is_empty():
		_message = "There is nothing on the reel yet."
		return
	Save.section("stations")[KEY] = cut.duplicate(true)
	_message = "Printed. The can is on the bench. Take it to the booth."
	Sounds.play(self, "film_can", Vector3.ZERO, -8.0)
	printed.emit()


func _draw_bench() -> void:
	_bench.draw_rect(Rect2(Vector2.ZERO, pixels), Color(0.86, 0.83, 0.74))
	_bench.draw_rect(Rect2(32, 62, 416, 316), Color(0.1, 0.08, 0.07))
	_preview.visible = _preview.running or cut.is_empty()
	if not _preview.visible:
		_draw_still(cut[0], Rect2(_preview.position, FilmPrint.SIZE))
	_write("THE HALCYON  -  CUTTING ROOM", 26, Vector2(40, 44), "deco")
	_button(0, "Stop" if _preview.running else "Run the cut")
	_button(1, "Make a print")
	_write(_message if not _message.is_empty() else "Click a frame to splice in that shot.", 19, Vector2(40, 484), "typed")
	_write("Click a shot below to take it out.", 19, Vector2(40, 512), "typed")
	var names := FilmPrint.films().keys()
	for i: int in names.size():
		var box := _film_rect(i)
		_bench.draw_rect(box, INK if names[i] == film else PAPER)
		var title: String = FilmPrint.films()[names[i]].title
		_write(title.trim_prefix("The ").left(26), 17, box.position + Vector2(10, 26), "typed", PAPER if names[i] == film else INK)
	for i: int in STILLS:
		var box := _still_rect(i)
		_bench.draw_rect(box.grow(2), INK)
		_bench.draw_texture_rect_region(_sheet(film), box, Rect2(Vector2(i % 8, i / 8) * STILL, STILL))
	# The cut, as a strip of film with its row of holes.
	_bench.draw_rect(Rect2(28, 560, 1224, 146), Color(0.11, 0.075, 0.06))
	for i: int in 61:
		for y: float in [568.0, 688.0]:
			_bench.draw_rect(Rect2(34 + i * 20, y, 10, 9), Color(0.86, 0.83, 0.74))
	for i: int in MOST:
		var box := _slot_rect(i)
		if i < cut.size():
			_draw_still(cut[i], box)
		else:
			_bench.draw_rect(box, Color(0.2, 0.14, 0.11))
	_write("%d shots, %d seconds" % [cut.size(), int(cut.size() * SHOT)], 20, Vector2(40, 742), "typed")


func _draw_still(shot: Dictionary, box: Rect2) -> void:
	var still := clampi(int((shot.from + SHOT / 2.0) / float(FilmPrint.films()[shot.film].seconds) * STILLS), 0, STILLS - 1)
	_bench.draw_texture_rect_region(_sheet(shot.film), box, Rect2(Vector2(still % 8, still / 8) * STILL, STILL))


func _sheet(of_film: String) -> Texture2D:
	if not _sheets.has(of_film):
		_sheets[of_film] = load("res://art/films/%s.jpg" % of_film) as Texture2D
	return _sheets[of_film]


func _button(i: int, text: String) -> void:
	var box := _button_rect(i)
	_bench.draw_rect(box, Color(0.42, 0.09, 0.1))
	_write(text, 24, box.position + Vector2(18, 37), "typed", PAPER)


func _write(text: String, font_size: int, at: Vector2, font: String, color := INK) -> void:
	_bench.draw_string(Lettering.font(font), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
