class_name MobyLibraryCetology
extends Prop
## Whales to be shelved as folios, octavos and duodecimos, by what the
## thirty-second chapter says of each. One more volume fits nowhere.

const SHELVES := preload("res://game/props/penthouse/library_shelves.gd")
const PLATES := "res://art/textures/moby_library/plates.jpg"
const HINT := "[A] [D]  Another whale      [W] [S]  Choose a shelf      [E]  Shelve it      [Esc]  Step away"
const HINT_DONE := "[A] [D]  Look at them again      [Q]  Take them all down      [Esc]  Step away"
const PLATE := Vector3(-0.72, 1.76, 0.1)
const CARD := Vector3(-0.72, 1.24, 0.12)
## The floor of each book's shelf, and how thick, tall and deep its volumes are.
const FLOORS: Array[float] = [0.98, 1.49, 1.85]
const VOLUMES: Array[Vector3] = [Vector3(0.088, 0.4, 0.26), Vector3(0.064, 0.27, 0.18), Vector3(0.046, 0.18, 0.12)]
const LEFT := 0.17
const RIGHT := 1.29
const FRONT := 0.17
const LAST := 14 ## The volume that belongs nowhere.
const CLOTHS: Array[String] = ["#5a2a1f", "#34453f", "#6b4a2a", "#26323c", "#4a2430", "#7a5a2a", "#2f3d36"]
## Where the last volume ends up.
const ON_TOP := Vector3(0.9, 2.255, 0.02)

var placed: Array[int] = []
var refused: Array[int] = []
var is_done := false
var current := 0
var shelf := 0

var _whales: Array
var _station: PropStation
var _paint: StandardMaterial3D
var _plate: MeshInstance3D
var _name: Label3D
var _clue: Label3D
var _volumes: Dictionary[int, Node3D] = {}
var _mark: Node3D
var _busy := 0.0


func _ready() -> void:
	remember()
	_whales = MobyLibraryShapes.words().whales
	_paint = StandardMaterial3D.new()
	_paint.albedo_texture = load(PLATES) as Texture2D
	_paint.roughness = 0.85
	_paint.uv1_scale = Vector3(0.5, 1.0 / 7.0, 1)
	_paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = Vector2(1.12, 0.525)
	quad.material = _paint
	_plate = part(quad, PLATE)
	_name = words("", 0.05, PLATE + Vector3(0, -0.315, 0.012), Color("2a2018"), "serif_bold")
	_name.shaded = true
	_clue = words("", 0.034, CARD, Color("2a2018"), "serif")
	_clue.width = 1.06 / _clue.pixel_size
	_clue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_clue.shaded = true
	for i: int in 3:
		var strip := words(String(MobyLibraryShapes.words().books[i].name).replace("BOOK ", "").to_upper(), 0.026, Vector3((LEFT + RIGHT) / 2.0, FLOORS[i] - 0.0155, 0.2005), Color("e2c27a"), "serif_bold")
		strip.shaded = true
		strip.visibility_range_end = 6.0
	_mark = pivot(Vector3.ZERO)
	part(Ironwork.join([
		[Shapes.prism(PackedVector2Array([Vector2(0, -0.022), Vector2(0, 0.022), Vector2(0.05, 0)]), 0.008, Blocks.material("#c9a04a r0.3 m0.8")), Vector3.ZERO],
	]), Vector3.ZERO, _mark)
	_station = station("Put the whales in order", HINT, Vector3(2.7, 1.5, 0.1), Vector3(0, 1.6, 0.3), Vector3(-0.02, 1.58, 2.15), Vector3(-0.02, 1.56, 0))
	_station.field_of_view = 50.0
	_station.wants_mouse = true
	_station.began.connect(func() -> void: _station.say_hint(HINT_DONE if is_done else HINT))
	_station.pressed.connect(_on_pressed)
	_show_whale()


func capture() -> Variant:
	return {"placed": placed, "refused": refused, "done": is_done}


func restore(state: Variant) -> void:
	var kept := state as Dictionary
	placed.clear()
	refused.clear()
	for i: Variant in kept.get("placed", []):
		placed.append(int(i))
	for i: Variant in kept.get("refused", []):
		refused.append(int(i))
	is_done = bool(kept.get("done", false))
	_set_out()


## Puts every volume where it now belongs.
func _set_out() -> void:
	for i: int in _volumes:
		_volumes[i].queue_free()
	_volumes.clear()
	for i: int in placed:
		_volume(i).position = _slot(i)
	if is_done:
		_volume(LAST).position = ON_TOP
	current = LAST if placed.size() == LAST else 0
	while current in placed:
		current += 1
	_show_whale()


func _on_pressed(event: InputEvent) -> void:
	if Time.get_ticks_msec() / 1000.0 < _busy:
		return
	if event.is_action_pressed(&"left"):
		show_another(-1)
	elif event.is_action_pressed(&"right"):
		show_another(1)
	elif event.is_action_pressed(&"extra") and is_done:
		take_down()
	elif is_done:
		return
	elif event.is_action_pressed(&"forward"):
		_choose(shelf + 1)
	elif event.is_action_pressed(&"back"):
		_choose(shelf - 1)
	elif event is InputEventMouse:
		var under := _shelf_under((event as InputEventMouse).position)
		if under >= 0 and under != shelf:
			_choose(under)
		if under >= 0 and event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			put(shelf)
	elif event.is_action_pressed(&"fire"):
		put(shelf)


## The shelf that a point on the screen lies over, or -1.
func _shelf_under(point: Vector2) -> int:
	var camera := get_viewport().get_camera_3d()
	var from := to_local(camera.project_ray_origin(point))
	var way := global_basis.inverse() * camera.project_ray_normal(point)
	if absf(way.z) < 0.001:
		return -1
	var at := from + way * ((FRONT - from.z) / way.z)
	if at.x < LEFT - 0.05 or at.x > RIGHT + 0.05 or at.y < FLOORS[0] - 0.04 or at.y > FLOORS[2] + 0.26:
		return -1
	return 0 if at.y < FLOORS[1] - 0.03 else 1 if at.y < FLOORS[2] - 0.03 else 2


func _choose(to: int) -> void:
	shelf = clampi(to, 0, 2)
	_place_mark()
	sound("moby_library_card", Vector3(0.6, FLOORS[shelf], 0.2), -18.0, 1.3)


func _place_mark() -> void:
	_mark.visible = not is_done
	_mark.position = Vector3(0.075, FLOORS[shelf] - 0.013, 0.215)


## The next whale that has no place yet, or any of them once all have.
func show_another(way: int) -> void:
	var to := current
	for i: int in LAST + 1:
		to = wrapi(to + way, 0, LAST + 1)
		if is_done or (to < LAST and to not in placed) or placed.size() == LAST:
			break
	if to == current or (to == LAST and placed.size() < LAST):
		return
	current = to
	sound("moby_library_card", PLATE, -9.0, randf_range(0.95, 1.05))
	_show_whale()


func _show_whale() -> void:
	_place_mark()
	_plate.visible = current < LAST
	if current == LAST:
		_name.text = "NO TITLE" if not is_done else "THE SYSTEM"
		_say_card("One volume more. There is nothing on its back, and nobody recalls buying it." if not is_done else "“%s”" % MobyLibraryShapes.words().unfinished)
		return
	_paint.uv1_offset = Vector3(0.5 * (current % 2), (current / 2) / 7.0, 0)
	_name.text = String(_whales[current].name).to_upper()
	_say_card("“%s”" % _whales[current].clue)


## Sets words as large as the card allows.
func _say_card(text: String) -> void:
	for points: float in [0.05, 0.043, 0.038, 0.034, 0.03]:
		_clue.pixel_size = points / 64.0
		_clue.width = 1.06 / _clue.pixel_size
		var tall := _clue.font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, _clue.width, _clue.font_size).y * _clue.pixel_size
		if tall < 0.34:
			break
	_clue.text = text


## Tries the whale in view on a shelf. True if it stays there.
func put(on: int) -> bool:
	if is_done or (current in placed):
		return false
	shelf = on
	_place_mark()
	if current == LAST:
		_refuse_last(on)
		return false
	var right := int(_whales[current].book) == on
	var book := _volume(current) if right else _loose(current, on)
	var to := _slot(current) if right else Vector3(LEFT + 0.05 + _count(on) * (VOLUMES[on].x + 0.012), FLOORS[on], FRONT)
	book.position = to + Vector3(0, 0, 0.3)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(book, "position", to, 0.35)
	sound("moby_library_shelve", to, -6.0, 0.9 + on * 0.12)
	if right:
		_busy = Time.get_ticks_msec() / 1000.0 + 0.5
		placed.append(current)
		_station_say("%s. %s" % [_whales[current].name, ["A folio.", "An octavo.", "A duodecimo."][on]])
		if placed.size() == LAST:
			current = LAST
		else:
			while current in placed:
				current = (current + 1) % LAST
		tween.tween_callback(_show_whale)
		return true
	_busy = Time.get_ticks_msec() / 1000.0 + 1.1
	tween.tween_interval(0.25)
	tween.tween_callback(func() -> void: sound("moby_library_refuse", to, -8.0))
	tween.tween_property(book, "position", to + Vector3(0, 0, 0.32), 0.4)
	tween.tween_callback(book.queue_free)
	_station_say("It slides out again. " + ["Folios are the largest.", "Octavos are of the middle size.", "Duodecimos are the smallest: four or five feet, as a rule."][on])
	return false


func _refuse_last(on: int) -> void:
	var book := _volume(LAST)
	var to := Vector3(LEFT + 0.1 + _count(on) * (VOLUMES[on].x + 0.012), FLOORS[on], FRONT)
	book.position = to + Vector3(0, 0, 0.3)
	_busy = Time.get_ticks_msec() / 1000.0 + 1.2
	if on not in refused:
		refused.append(on)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(book, "position", to, 0.35)
	tween.tween_interval(0.2)
	tween.tween_callback(func() -> void: sound("moby_library_refuse", to, -7.0, 0.85))
	tween.tween_property(book, "position", to + Vector3(0, 0, 0.32), 0.45)
	sound("moby_library_shelve", to, -6.0, 0.9)
	if refused.size() < 3:
		_station_say(["Too small for a folio. Or too large.", "Too large for an octavo. Or too small.", "Too large for a duodecimo. It was smaller a moment ago."][on])
		return
	is_done = true
	_station_say("It will not go. It can stay on the top.")
	tween.tween_property(book, "position", ON_TOP + Vector3(0, 0.05, 0.25), 0.7)
	tween.tween_property(book, "position", ON_TOP, 0.4)
	tween.tween_callback(func() -> void:
		_show_whale()
		_station.say_hint(HINT_DONE)
		Pequod.enter(self, "cetology"))


func take_down() -> void:
	placed.clear()
	refused.clear()
	is_done = false
	sound("moby_library_shelve", Vector3(0.7, 1.4, 0.2), -4.0, 0.8)
	_set_out()
	_station.say_hint(HINT)


func _station_say(text: String) -> void:
	Captions.say(self, text, 3.5)


func _count(on: int) -> int:
	return placed.filter(func(i: int) -> bool: return i < LAST and int(_whales[i].book) == on).size()


## Volumes stand in the chapter's order, whatever order they arrive in.
func _slot(whale: int) -> Vector3:
	var on := int(_whales[whale].book)
	var before := range(whale).filter(func(i: int) -> bool: return int(_whales[i].book) == on).size()
	return Vector3(LEFT + VOLUMES[on].x / 2.0 + before * (VOLUMES[on].x + 0.012), FLOORS[on], FRONT)


func _volume(whale: int) -> Node3D:
	if not _volumes.has(whale):
		var title: String = _whales[whale].name if whale < LAST else ""
		var size := VOLUMES[int(_whales[whale].book)] if whale < LAST else Vector3(0.055, 0.3, 0.2)
		_volumes[whale] = SHELVES.single(self, title, CLOTHS[whale % CLOTHS.size()] if whale < LAST else "#7d745f", size, Vector3.ZERO, 0.026)
	return _volumes[whale]


func _loose(whale: int, on: int) -> Node3D:
	return SHELVES.single(self, _whales[whale].name, CLOTHS[whale % CLOTHS.size()], VOLUMES[on], Vector3.ZERO, 0.026)
