class_name RestFoyerDesk
extends Prop
## Anselme's stand. The player seats the evening: eight parties ask for tables, on cards
## and by telephone, and their name cards go on the plan until every wish holds. Table 7 is
## always M. Personne's.

const GROUP := &"rest_foyer_desk"
const PLAN := Vector3(-0.27, 1.8, -0.203) # The middle of the plan.
const SHRINK := 0.0475 # The dining room is 24 m wide, and the plan 1.2.
const MIDDLE_OF_ROOM := Vector2(0, 10.25)
const CARD := Vector3(0.275, 0.075, 0.004)
const SET := 0.72 # How big a name card is on the plan.
const TICKETS := 4

class Item:
	var id := ""
	var at := Vector3.ZERO
	var size := Vector2.ONE * 0.1

var seating: Dictionary = {}
var done := false

var _station: PropStation
var _items: Array[Item] = []
var _cards: Dictionary[String, Node3D] = {}
var _beads: Dictionary[String, MeshInstance3D] = {}
var _at: Item
var _in_hand := ""
var _halo: MeshInstance3D
var _who: Label3D
var _asks: Label3D
var _state: Label3D
var _from: Label3D


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_draw_plan()
	await FloorManager.breathe(self)
	for i: int in RestFoyerSeating.parties().size():
		_make_card(RestFoyerSeating.parties()[i], i)
	await FloorManager.breathe(self)
	var ink := Color("26201a")
	_who = words("", 0.05, Vector3(0.645, 1.99, -0.2), Color("14565c"), "script")
	_from = words("", 0.028, Vector3(0.645, 1.932, -0.2), Color("7a5a2a"), "serif_italic")
	_asks = _paragraph(0.043, Vector3(0.42, 1.9, -0.2), ink, "hand")
	_state = _paragraph(0.034, Vector3(0.42, 1.475, -0.2), Color("7a2a22"), "serif_italic")
	_halo = rounded(Vector3.ONE, 0.01, PLAN, "#ffcf70 g1.4")
	_halo.mesh = Blocks.box_mesh(Vector3.ONE, "#ffcf70 g1.4")
	_halo.hide()
	_station = station("Seat the evening", "", Vector3(1.9, 0.95, 0.06), Vector3(0, 1.66, -0.17), Vector3(0, 1.62, 1.14), Vector3(0, 1.6, -0.2))
	_station.wants_mouse = true
	_station.field_of_view = 53.0
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"reservation":
				_show())
	set_process(false)
	FloorManager.when_complete(_show)
	Blocks.light_from_probes(self)


func _paragraph(height: float, at: Vector3, color: Color, font: String) -> Label3D:
	var label := words("", height, at, color, font)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.width = 0.45 / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.line_spacing = -6.0
	return label


func _draw_plan() -> void:
	var ink := Color("4a3a28")
	for about: Array in [["Windows", Vector2(-7.2, 14.65)], ["Kitchen", Vector2(10.4, 5.95)], ["Foyer", Vector2(0, 5.95)], ["Violin", Vector2(-11.0, 10.2)], ["Garden", Vector2(10.9, 10.2)]]:
		words(about[0], 0.03, _spot(about[1]) + Vector3(0, 0, 0.001), ink, "serif_italic")
	var lines := pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.004, 0.46, 0.001), PLAN + Vector3(side * 0.59, 0, 0), "#6a4c2c r0.8", lines)
		box(Vector3(1.18, 0.004, 0.001), PLAN + Vector3(0, side * 0.23, 0), "#6a4c2c r0.8", lines)
	for x: float in [-10.0, -6.0, -2.0, 2.0, 6.0, 10.0]:
		box(Vector3(0.1, 0.01, 0.002), _spot(Vector2(x, 15.1)), "#5f93a8 r0.4", lines)
	HotelPaper.merge(lines)
	var discs := pivot(Vector3.ZERO)
	for key: String in RestFoyerSeating.data().tables:
		var about: Dictionary = RestFoyerSeating.data().tables[key]
		var at := _spot(Vector2(about.at[0], about.at[1]))
		var chairs := int(about.seats)
		var wide := 0.026 + chairs * 0.0018
		for i: int in chairs:
			var turn := TAU * (i + 0.5) / chairs
			_disc(0.007, at + Vector3(cos(turn), sin(turn), 0) * (wide + 0.01), "#6a4c2c r0.6", discs)
		_disc(wide + 0.003, at, "#b08a45 r0.34 m0.85", discs)
		_disc(wide, at + Vector3(0, 0, 0.002), "#14565c r0.3" if key != "7" else "#4b2440 r0.3", discs)
		words(key, 0.034, at + Vector3(0, 0.001, 0.0055), Color("f0e4c4"), "deco")
		var item := _item("table:" + key, at + Vector3(0, -0.025, 0), Vector2(0.2, 0.125))
		if key == "7":
			_name_card(self, "M. Personne", _set_at(7), SET)
			item.size = Vector2(0.2, 0.125)
	HotelPaper.merge(discs)
	var clear := pivot(Vector3(0.645, 1.255, -0.2))
	rounded(Vector3(0.3, 0.05, 0.006), 0.002, Vector3.ZERO, "#4b2440 r0.6", clear)
	words("Take up all the cards", 0.029, Vector3(0, 0, 0.004), Color("f0e4c4"), "serif_italic", clear)
	_item("clear", clear.position, Vector2(0.3, 0.05))
	_item("phone", Vector3(-0.78, 1.19, 0.0), Vector2(0.14, 0.22))


func _disc(radius: float, at: Vector3, paint: String, parent: Node3D) -> void:
	var facets := 8 if radius < 0.01 else 20
	part(Shapes.lathe(PackedVector2Array([Vector2(radius, 0), Vector2(radius, 0.004), Vector2(0, 0.004)]), Blocks.material(paint), facets), at - Vector3(0, 0, 0.002), parent).rotation.x = PI / 2.0


func _spot(place: Vector2) -> Vector3:
	return PLAN + Vector3((place.x - MIDDLE_OF_ROOM.x) * SHRINK, -(place.y - MIDDLE_OF_ROOM.y) * SHRINK, 0)


## Where the name card of a table hangs, just under it.
func _set_at(number: int) -> Vector3:
	var about := RestFoyerSeating.table(number)
	return _spot(Vector2(about.at[0], about.at[1])) + Vector3(0, -0.062, 0.006)


func _name_card(parent: Node3D, text: String, at: Vector3, scale_by := 1.0) -> Node3D:
	var card := pivot(at, parent)
	card.scale = Vector3.ONE * scale_by
	box(CARD, Vector3.ZERO, "#f6efdc r0.8", card)
	box(Vector3(CARD.x - 0.012, 0.0025, 0.0005), Vector3(0, -0.029, 0.0022), "#b08a45 r0.34 m0.85", card)
	words(text, 0.041, Vector3(0, 0.002, 0.0026), Color("26201a"), "script", card)
	return card


func _make_card(about: Dictionary, i: int) -> void:
	var home := Vector3(PLAN.x + (i % 4 - 1.5) * 0.295, 1.41 if i < 4 else 1.305, -0.19)
	var card := _name_card(self, about.name, home)
	card.set_meta(&"home", home)
	_cards[about.id] = card
	var bead := part(Shapes.sphere(Vector3.ONE * 0.017, Blocks.material("#6a675e r0.4"), 10), Vector3(CARD.x / 2.0 - 0.003, CARD.y / 2.0 - 0.003, 0.004), card)
	_beads[about.id] = bead
	_item("party:" + String(about.id), home, Vector2(CARD.x, CARD.y))


func _item(id: String, at: Vector3, size: Vector2) -> Item:
	var item := Item.new()
	item.id = id
	item.at = at
	item.size = size
	_items.append(item)
	return item


func item_called(id: String) -> Item:
	for item: Item in _items:
		if item.id == id:
			return item
	return null


# --- Using it


func capture() -> Dictionary:
	return {"seating": seating, "done": done}


func restore(state: Dictionary) -> void:
	seating = {}
	var saved: Dictionary = state.get("seating", {})
	for id: String in saved:
		if not RestFoyerSeating.party(id).is_empty():
			seating[id] = int(saved[id])
	done = bool(state.get("done", false))
	_show()


func phone() -> RestFoyerPhone:
	return get_tree().get_first_node_in_group(RestFoyerPhone.GROUP) as RestFoyerPhone


## Parties who telephone have no card until somebody has answered.
func has_asked(id: String) -> bool:
	return not RestFoyerSeating.party(id).get("telephone", false) or phone() == null or phone().answered.has(id)


func _start() -> void:
	set_process(true)
	if phone() != null:
		phone().seat(true)
		if not phone().rang.is_connected(_say_hint):
			phone().rang.connect(_say_hint)
	_point_at(_items[0] if _at == null else _at)
	_say_hint()


func _stop() -> void:
	_in_hand = ""
	if is_inside_tree() and phone() != null:
		phone().seat(false)
	_halo.hide()
	_show()
	set_process(false)


func _say_hint() -> void:
	if not _station.in_use():
		return
	var words_now := "Click a card, then a table.  Or WASD and Space.   [Q]  Step back"
	if not _in_hand.is_empty():
		words_now = "Choose a table for " + String(RestFoyerSeating.party(_in_hand).name)
	elif phone() != null and phone().is_ringing():
		words_now = "The telephone is ringing.  Click it, or press [R]"
	elif done:
		words_now = "Everybody is seated.   [Q]  Step back"
	elif phone() != null and not phone().caller().is_empty() and not phone()._lifted:
		words_now = "Click a card, then a table.   [R]  Pick up the telephone   [Q]  Step back"
	_station.say_hint(words_now)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point_with((event as InputEventMouseMotion).position)
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
			_point_with(button.position)
			if _at != null:
				press(_at.id)
		return
	if event.is_action_pressed(&"extra"):
		_station.leave()
		return
	if event.is_echo():
		return
	if event is InputEventKey and event.is_pressed() and (event as InputEventKey).physical_keycode == KEY_R:
		press("phone")
	elif event.is_action_pressed(&"fire") and _station.is_held() and _at != null:
		press(_at.id)
	for way: Array in [[&"left", Vector2.LEFT], [&"right", Vector2.RIGHT], [&"forward", Vector2.UP], [&"back", Vector2.DOWN]]:
		if event.is_action_pressed(way[0]):
			_step(way[1])


func _is_there(item: Item) -> bool:
	if item.id.begins_with("party:"):
		var id := item.id.get_slice(":", 1)
		return has_asked(id) and not seating.has(id) and _in_hand != id
	return true


func _step(way: Vector2) -> void:
	var from := Vector2(_at.at.x, -_at.at.y) if _at != null else Vector2.ZERO
	var best: Item
	var nearest := INF
	for item: Item in _items:
		var there := Vector2(item.at.x, -item.at.y) - from
		var ahead := there.dot(way)
		if item == _at or ahead < 0.015 or not _is_there(item):
			continue
		var cost := ahead + absf(there.dot(way.orthogonal())) * 2.2
		if cost < nearest:
			nearest = cost
			best = item
	if best != null:
		_point_at(best)


func _point_with(mouse: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var best: Item
	var nearest := INF
	for item: Item in _items:
		if not _is_there(item):
			continue
		var middle := camera.unproject_position(to_global(item.at))
		var corner := camera.unproject_position(to_global(item.at + Vector3(item.size.x, item.size.y, 0) / 2.0))
		var half := (corner - middle).abs()
		var off := (mouse - middle).abs()
		if off.x <= half.x and off.y <= half.y and off.length() < nearest:
			nearest = off.length()
			best = item
	if best != null:
		_point_at(best)


func _point_at(item: Item) -> void:
	if item == _at and _halo.visible:
		return
	_at = item
	_halo.visible = item.id != "phone"
	_halo.position = item.at + Vector3(0, 0, -0.004 if not item.id.begins_with("table:") else -0.0005)
	_halo.scale = Vector3(item.size.x + 0.012, item.size.y + 0.012, 0.001)
	_tell()


func press(id: String) -> void:
	var kind := id.get_slice(":", 0)
	match kind:
		"phone":
			if phone() != null and _station.player != null:
				phone().answer(_station.player)
		"clear":
			seating.clear()
			_in_hand = ""
			done = false
			sound("hotel_cards", PLAN, -8.0)
		"party":
			var who := id.get_slice(":", 1)
			if has_asked(who):
				_in_hand = "" if _in_hand == who else who
				seating.erase(who)
				done = false
				sound("hotel_card_flip", PLAN, -10.0)
		"table":
			_use_table(id.get_slice(":", 1).to_int())
	_show()
	_say_hint()
	if not done and RestFoyerSeating.is_done(seating):
		_finish()


func _use_table(number: int) -> void:
	if number == RestFoyerSeating.NOBODY:
		Captions.say(self, "M. Personne has this table every evening.")
		sound("hotel_card", PLAN, -14.0, 0.8)
		return
	var sitting := RestFoyerSeating.who(seating, number)
	if _in_hand.is_empty() and sitting.is_empty():
		var chairs := int(RestFoyerSeating.table(number).seats)
		Captions.say(self, "Table %d seats %d." % [number, chairs])
		return
	seating.erase(sitting) # Whoever sat here is taken up, and the other takes the chair.
	if not _in_hand.is_empty():
		seating[_in_hand] = number
		sound("hotel_card", _set_at(number), -4.0, randf_range(0.95, 1.05))
	else:
		sound("hotel_card_flip", PLAN, -10.0)
	_in_hand = sitting
	done = false


func _finish() -> void:
	done = true
	sound("desk_bell", Vector3(0, 1.1, 0), -4.0)
	Captions.say(self, "All eight parties have suitable tables. The orders are going to the kitchen.", 5.0)
	_say_hint()
	_show()
	if phone() != null:
		phone().expect("plan")
	var restaurant := Personne.of(self)
	if restaurant == null:
		return
	restaurant.memory["seating"] = seating.duplicate()
	restaurant.tell(&"seated", {"seating": seating.duplicate()})
	var sent: Array[String] = []
	for about: Dictionary in RestFoyerSeating.parties(): # The kitchen hears of what it hasn't cooked yet.
		var course := String(about.course)
		if sent.size() < TICKETS and not sent.has(course) and not restaurant.has_served(course):
			sent.append(course)
			restaurant.tell(&"ticket", {"course": course, "table": int(seating[about.id]), "for": about.name})
			await get_tree().create_timer(0.8, false).timeout


# --- Showing it


func _show() -> void:
	for id: String in _cards:
		var card := _cards[id]
		card.visible = has_asked(id)
		if seating.has(id):
			var number := int(seating[id])
			card.position = _set_at(number)
			card.rotation = Vector3.ZERO
			card.scale = Vector3.ONE * SET
			_beads[id].set_surface_override_material(0, Blocks.material("#e8b03a r0.2 g1.2" if RestFoyerSeating.trouble(id, seating).is_empty() else "#7a2a22 r0.4"))
		elif id != _in_hand:
			card.position = card.get_meta(&"home")
			card.rotation = Vector3.ZERO
			card.scale = Vector3.ONE
		_beads[id].visible = seating.has(id)
	_tell()


## The card on the right: what a party asked for, and how they like their place.
func _tell() -> void:
	var id := _in_hand
	if _at != null:
		var here := RestFoyerSeating.who(seating, _at.id.get_slice(":", 1).to_int()) if _at.id.begins_with("table:") else ""
		if _at.id.begins_with("party:") and id.is_empty():
			here = _at.id.get_slice(":", 1)
		if not here.is_empty() and id.is_empty():
			id = here
	if id.is_empty():
		var left := 0
		for about: Dictionary in RestFoyerSeating.parties():
			if not has_asked(about.id):
				left += 1
		_who.text = "This evening"
		_from.text = "%d of %d seated" % [seating.size(), RestFoyerSeating.parties().size()]
		_asks.text = "Eight parties are coming at eight o'clock.\nGive each one a table that suits them."
		_state.text = "%s still to telephone." % ("One party has" if left == 1 else "%d parties have" % left) if left > 0 else "Every party has a suitable table." if done else ""
		_state.modulate = Color("7a5a2a")
		return
	var about := RestFoyerSeating.party(id)
	_who.text = about.name
	_from.text = "%s, %s" % ["for %d" % int(about.guests), "by telephone" if about.get("telephone", false) else "by card"]
	_asks.text = about.ask
	_state.text = ""
	if seating.has(id):
		var trouble := RestFoyerSeating.trouble(id, seating)
		_state.text = trouble if not trouble.is_empty() else "This table suits them."
		_state.modulate = Color("7a2a22") if not trouble.is_empty() else Color("14565c")


## The card in hand floats beside whatever is pointed at.
func _process(delta: float) -> void:
	if _in_hand.is_empty() or _at == null:
		return
	var card := _cards[_in_hand]
	card.position = card.position.lerp(_at.at + Vector3(0.05, 0.075, 0.09), 1.0 - exp(-14.0 * delta))
	card.rotation.z = lerpf(card.rotation.z, 0.09, 1.0 - exp(-8.0 * delta))
	card.scale = card.scale.lerp(Vector3.ONE * 0.8, 1.0 - exp(-10.0 * delta))
