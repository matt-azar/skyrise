class_name MuseumCatalogue
extends Prop
## The card catalogue. Arrows leaf through cards and drawers, and typing looks
## words up. The cards are in data/museum_office_cards.json, in drawers.

const PATH := "res://data/museum_office_cards.json"
const PIXELS := Vector2i(900, 560)
const COLUMNS := 4
const ROWS := 3
const CELL := Vector2(0.262, 0.2)
const FIRST := Vector3(-0.393, 1.1, 0.235)
const HINT := "[Left] [Right]  Cards     [Up] [Down]  Drawers     Type to search     [Enter]  Next match"

var drawer := 0
var card := 0
var query := ""

var _drawers: Array = []
var _station: PropStation
var _sheet: SubViewport
var _page: ColorRect
var _paper: MeshInstance3D
var _pulled: Node3D
var _tag: Label3D
var _search: Label3D
var _tween: Tween


func _ready() -> void:
	remember()
	_drawers = Building.read_json(PATH).drawers
	var plates := MuseumStores.Batch.new()
	for i: int in COLUMNS * ROWS:
		var at := _front(i)
		plates.box(Vector3(CELL.x - 0.012, CELL.y - 0.012, 0.018), at, "museum_walnut")
		plates.box(Vector3(0.085, 0.036, 0.006), at + Vector3(0, 0.028, 0.011), "museum_brass")
		plates.box(Vector3(0.076, 0.028, 0.006), at + Vector3(0, 0.028, 0.012), "#e9e0c8 r0.8")
		plates.box(Vector3(0.05, 0.012, 0.024), at + Vector3(0, -0.03, 0.018), "museum_brass")
	plates.done(self)
	for i: int in COLUMNS * ROWS:
		var title := String(_drawers[i].label) if i < _drawers.size() else ""
		words(title, 0.0135, _front(i) + Vector3(0, 0.028, 0.0165), Color("2a2622"), "typed")
	# The open drawer, standing out over the leaf.
	_pulled = pivot(Vector3(0, 1.03, 0.4))
	var tray := MuseumStores.Batch.new()
	tray.box(Vector3(0.19, 0.012, 0.36), Vector3(0, 0.006, 0), "museum_walnut")
	for side: float in [-1.0, 1.0]:
		tray.box(Vector3(0.012, 0.075, 0.36), Vector3(side * 0.09, 0.0375, 0), "museum_walnut")
		tray.box(Vector3(0.19, 0.075, 0.012), Vector3(0, 0.0375, side * 0.175), "museum_walnut")
	for i: int in 58:
		var tone := "#e2d7ba r0.9" if i % 3 else "#d3c6a4 r0.9"
		tray.box(Vector3(0.155, 0.088 + (i * 7 % 5) * 0.0008, 0.0016), Vector3(0, 0.055, -0.155 + i * 0.0035), tone)
	tray.done(_pulled)
	_tag = words("", 0.022, Vector3(0, 0.042, 0.183), Color("e9d9a8"), "typed", _pulled)
	_make_card()
	_station = station("Look something up", HINT, Vector3(1.1, 0.75, 0.3), Vector3(0, 1.05, 0.35),
			Vector3(0, 1.44, 0.86), Vector3(0, 1.21, 0.38))
	_station.event_name = &"item_read"
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_show.bind(0))
	_station.finished.connect(_put_away)
	_put_away()


func capture() -> Dictionary:
	return {"drawer": drawer, "card": card}


func restore(state: Dictionary) -> void:
	drawer = clampi(int(state.get("drawer", 0)), 0, _drawers.size() - 1)
	card = clampi(int(state.get("card", 0)), 0, (_drawers[drawer].cards as Array).size() - 1)


func current() -> Dictionary:
	return _drawers[drawer].cards[card]


func leaf(step: int) -> void:
	card += step
	if card < 0 or card >= (_drawers[drawer].cards as Array).size():
		drawer = posmod(drawer + step, _drawers.size())
		card = 0 if step > 0 else (_drawers[drawer].cards as Array).size() - 1
	_show(step)


func pull_drawer(step: int) -> void:
	drawer = posmod(drawer + step, _drawers.size())
	card = 0
	_show(step)
	sound("museum_off_drawer", _pulled.position, -16.0, 1.4)


## Finds the next card with the words in it, starting after this one if `on`.
func look_up(text: String, on := false) -> bool:
	var places: Array[Vector2i] = []
	var start := 0
	for i: int in _drawers.size():
		for j: int in (_drawers[i].cards as Array).size():
			if i == drawer and j == card:
				start = places.size()
			places.append(Vector2i(i, j))
	# Headings count before the small print.
	for whole: bool in [false, true]:
		for step: int in places.size():
			var place := places[(start + step + (1 if on else 0)) % places.size()]
			var found: Dictionary = _drawers[place.x].cards[place.y]
			var words_on_it := String(found.title)
			if whole:
				words_on_it += " %s %s %s" % [found.get("text", ""), found.get("number", ""), found.get("place", "")]
			if words_on_it.to_lower().contains(text.to_lower()):
				drawer = place.x
				card = place.y
				_show(1)
				return true
	return false


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null:
		if not key.pressed:
			return
		match key.physical_keycode:
			KEY_LEFT:
				leaf(-1)
			KEY_RIGHT:
				leaf(1)
			KEY_UP:
				pull_drawer(-1)
			KEY_DOWN:
				pull_drawer(1)
			KEY_BACKSPACE:
				query = query.left(-1)
				_say_query(true)
			KEY_ENTER, KEY_KP_ENTER:
				if not query.is_empty():
					look_up(query, true)
			_:
				if key.unicode >= 32 and key.unicode < 127 and query.length() < 18:
					query += char(key.unicode)
					_say_query(look_up(query))
	elif event.is_action_pressed(&"left"):
		leaf(-1)
	elif event.is_action_pressed(&"right"):
		leaf(1)
	elif event.is_action_pressed(&"forward"):
		pull_drawer(-1)
	elif event.is_action_pressed(&"back"):
		pull_drawer(1)


func _say_query(found: bool) -> void:
	_search.text = "" if query.is_empty() else "%s_%s" % [query, "" if found else "   no card"]


func _front(i: int) -> Vector3:
	return FIRST + Vector3((i % COLUMNS) * CELL.x, -floorf(float(i) / COLUMNS) * CELL.y, 0)


func _put_away() -> void:
	query = ""
	_search.text = ""
	_paper.visible = false
	_pulled.position.z = 0.4


func _show(step: int) -> void:
	_paper.visible = true
	_tag.text = _drawers[drawer].label
	_draw_card()
	sound("page", Vector3(0, 1.2, 0.4), -14.0, randf_range(1.2, 1.4))
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_paper.position = Vector3(0, 1.17, 0.36 + signf(step) * 0.05)
	_tween.tween_property(_paper, "position", Vector3(0, 1.245, 0.44), 0.16)


func _make_card() -> void:
	_sheet = SubViewport.new()
	_sheet.size = PIXELS
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sheet)
	_page = ColorRect.new()
	_page.color = Color("e6dcc0")
	_page.size = PIXELS
	_sheet.add_child(_page)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.36, 0.224)
	var material := StandardMaterial3D.new()
	material.albedo_texture = _sheet.get_texture()
	material.emission_enabled = true
	material.emission_texture = _sheet.get_texture()
	material.emission_energy_multiplier = 0.22
	material.roughness = 0.8
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mesh.material = material
	_paper = part(mesh, Vector3(0, 1.245, 0.44))
	_paper.rotation_degrees.x = -24.0
	_search = words("", 0.026, Vector3(-0.17, 0.135, 0.004), Color("f3dc9a"), "typed", _paper)
	_search.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _draw_card() -> void:
	for old: Node in _page.get_children():
		old.queue_free()
	var data := current()
	var rule := ColorRect.new()
	rule.color = Color("b5473c")
	rule.position = Vector2(0, 118)
	rule.size = Vector2(PIXELS.x, 3)
	_page.add_child(rule)
	for i: int in 7:
		var line := ColorRect.new()
		line.color = Color("a9b8bd", 0.6)
		line.position = Vector2(0, 172 + i * 52)
		line.size = Vector2(PIXELS.x, 2)
		_page.add_child(line)
	var hole := ColorRect.new()
	hole.color = Color("3a3026")
	hole.position = Vector2(PIXELS.x / 2.0 - 15, PIXELS.y - 44)
	hole.size = Vector2(30, 30)
	_page.add_child(hole)
	_line(data.title, Vector2(44, 30), 42, "typed", "26241f", 610)
	var number := _line(_filled(data.get("number", "")), Vector2(620, 40), 28, "typed", "26241f", 240)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_line(_filled(data.get("text", "")), Vector2(44, 132), 30, "typed", "26241f", 812)
	_line("Location:  " + String(data.get("place", "")), Vector2(44, 446), 30, "typed", "7a2a22", 812)
	if data.has("hand"):
		var note := _line(data.hand, Vector2(500, 372), 44, "hand", "25356b", 380)
		note.rotation_degrees = -4.0
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


## Writes the real date where a card asks for it.
func _filled(text: String) -> String:
	var now := Time.get_date_dict_from_system()
	const MONTHS: Array[String] = ["Jan.", "Feb.", "Mar.", "Apr.", "May", "June", "July", "Aug.", "Sept.", "Oct.", "Nov.", "Dec."]
	return text.replace("{today}", "%s %d, %d" % [MONTHS[int(now.month) - 1], now.day, now.year])


func _line(text: String, at: Vector2, points: int, font: String, color: String, wide: float) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.size.x = wide
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Lettering.apply(label, font, points, Color(color))
	_page.add_child(label)
	return label
