class_name CasinoLoungeBar
extends Prop
## The working side of the Tail Light's bar, where the player tends it and faces the room.
## Every pour is timed by hand: a brass lamp comes on for each half ounce. Bottles can be
## tossed and caught, tins shaken in time and a peel lit, and the house scores the show as
## kindly as the drink, up to five comets.
##
## The origin is on the floor under the inner edge of the bar. Guests sit toward +Z. Parts
## stand on `_desk`, whose +Z is toward the bartender.

signal served(id: String, comets: int)

const TOP := 0.92 # The working shelf.
const SHELF := 1.1 # The guests' side, where the back row of bottles stands.
const FLOW := 1.0 # Ounces a second.
const TILT := 0.22 # Seconds for a bottle to come over.
const TIN_AT := Vector3(-0.13, TOP, 0.2)
const GLASS_AT := Vector3(0.1, TOP, 0.2)
const TIN_FULL := 9.0
const AIR := 0.95 # Seconds a tossed bottle flies, and when it can be caught.
const CATCH := 0.62
const HITS := 8 # Shakes for a drink.
const QUICK := 60.0
const LAMPS := 8

class Item:
	var id := ""
	var kind := ""
	var title := ""
	var node: Node3D
	var home := Transform3D.IDENTITY
	var middle := Vector3.ZERO
	var size := Vector2.ONE * 0.09

var tin := CasinoLoungeDrink.new()
var drink := CasinoLoungeDrink.new() ## In the serving glass.
var card := 0 ## The recipe on the stand.
var best: Dictionary = {} ## For each drink, the most comets and fewest counts.
var show := 0 ## Tosses caught, steady shakes and flames in this drink.

var _desk: Node3D
var _station: PropStation
var _items: Array[Item] = []
var _at: Item
var _busy: Item
var _down := false
var _reach := 0.0
var _poured := 0.0 # Ounces since this bottle came over.
var _air := -1.0
var _clock := -1.0
var _hits := 0
var _since := 0.0 # Seconds since the last shake.
var _beats: Array[float] = []
var _stirred := 0.0
var _has_glass := false
var _glass: CasinoLoungeGlass
var _tin_node: Node3D
var _tin_top: MeshInstance3D
var _stream: MeshInstance3D
var _lamps: Array[MeshInstance3D] = []
var _tag: Label3D
var _plate: MeshInstance3D
var _note: Label3D
var _card: Label3D
var _fire: Node3D
var _pouring: AudioStreamPlayer3D
var _fizzing: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_desk = pivot(Vector3.ZERO)
	_desk.rotation.y = PI
	_build_bottles()
	await FloorManager.breathe(self)
	_build_tools()
	_station = station("Tend the bar", "", Vector3(1.9, 0.5, 0.45), Vector3(0, 1.1, -0.2), Vector3(0, 1.63, -1.0), Vector3(0, 1.08, 0.06))
	# It is used from behind the bar, so it faces that way.
	var eye := _station.transform * _station.view.transform
	_station.rotation.y = PI
	_station.view.transform = _station.transform.affine_inverse() * eye
	_station.wants_mouse = true
	_station.field_of_view = 60.0
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	set_process(false)
	Blocks.light_from_probes(self)
	_refresh()


func capture() -> Variant:
	return {"best": best, "card": card}


func restore(state: Variant) -> void:
	best = (state.get("best", {}) as Dictionary).duplicate(true)
	card = int(state.get("card", 0))
	_show_card()


# --- Building


## The bar curves, so what stands further out stands nearer to the bartender.
static func _curve(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z + x * x / 6.8)


## Outlines over the straight part that carries the label: how wide against the body, and how
## high from its top (0) to where the neck begins (1).
const SHAPES: Array[Array] = [
	[[0.985, 0.08], [0.9, 0.3], [0.7, 0.58], [0.45, 0.82]],
	[[0.9, 0.05], [0.66, 0.3], [0.46, 0.6], [0.36, 0.9]],
	[[0.99, 0.2], [0.93, 0.42], [0.78, 0.62], [0.5, 0.76]],
	[[0.95, 0.03], [0.9, 0.1], [0.55, 0.42], [0.4, 0.8]],
]


static func _shape(which: int, wide: float, tall: float, neck: float) -> Array[Vector2]:
	var points: Array[Vector2] = [Vector2(0, 0), Vector2(wide * 0.94, 0), Vector2(wide, 0.006), Vector2(wide, tall)]
	for at: Array in SHAPES[which]:
		points.append(Vector2(maxf(wide * float(at[0]), 0.0132), lerpf(tall, neck, float(at[1]))))
	points.append_array([Vector2(0.0132, neck + 0.008), Vector2(0.0125, neck + 0.036), Vector2(0.0155, neck + 0.04), Vector2(0.0155, neck + 0.048), Vector2(0, neck + 0.05)])
	return points


func _build_bottles() -> void:
	var bottles: Array = CasinoLoungeDrink.data().bottles
	for i: int in bottles.size():
		var facts: Dictionary = bottles[i]
		var back := i < 8
		var node := pivot(_curve((i % 8 - 3.5) * (0.235 if back else 0.15), SHELF if back else TOP, -0.13 if back else 0.055), _desk)
		var wide: float = facts.wide
		var tall: float = facts.tall
		var neck := tall + wide * 1.1
		lathe(_shape(i % SHAPES.size(), wide, tall, neck), Vector3.ZERO, String(facts.glass) + " r0.1 g0.3", node)
		lathe([Vector2(wide + 0.0006, tall * 0.22), Vector2(wide + 0.0006, tall * 0.84)], Vector3.ZERO, String(facts.label) + " r0.8", node)
		var dark := Color(String(facts.label)).get_luminance() > 0.4
		var words_on := words(String(facts.maker).replace(" ", "\n"), 0.0125, Vector3(0, tall * 0.53, wide + 0.0018), Color("2a1c14") if dark else Color("f2ddb0"), "sign", node)
		words_on.line_spacing = -10.0
		words_on.visibility_range_end = 2.0
		var across := CasinoLoungeDrink.width_of(words_on)
		if across > wide * 1.7:
			words_on.pixel_size *= wide * 1.7 / across
		lathe([Vector2(0.0136, neck + 0.022), Vector2(0.0136, neck + 0.038)], Vector3.ZERO, String(facts.label) + " r0.8", node)
		cylinder(0.005, 0.045, Vector3(0, neck + 0.065, 0), "chrome", node)
		cylinder(0.013, 0.014, Vector3(0, neck + 0.05, 0), "#1c1a18 r0.5", node)
		CasinoLoungeJoin.join(node, 16.0)
		node.set_meta(&"mouth", neck + 0.088)
		_item(facts.id, "bottle", facts.name, node, Vector3(0, 0.13, 0), Vector2(0.14 if back else 0.11, 0.24))


func _build_tools() -> void:
	rounded(Vector3(0.46, 0.006, 0.17), 0.003, Vector3(-0.015, TOP + 0.002, 0.2), "#1a1420 r0.9", _desk)
	var glasses: Dictionary = CasinoLoungeDrink.data().glasses
	for i: int in glasses.size():
		var id: String = glasses.keys()[i]
		var one := CasinoLoungeGlass.new(id)
		_desk.add_child(one)
		one.position = _curve(-0.86 + 0.125 * i, TOP, 0.14)
		_item(id, "glass", glasses[id].name, one, Vector3(0, one.height() * 0.6, 0), Vector2(0.11, one.height()))
	_tin_node = pivot(TIN_AT, _desk)
	lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.004), Vector2(0.046, 0.15), Vector2(0.044, 0.15), Vector2(0.034, 0.008), Vector2(0, 0.008)], Vector3.ZERO, "chrome", _tin_node)
	_tin_top = lathe([Vector2(0.046, 0.0), Vector2(0.048, 0.006), Vector2(0.036, 0.07), Vector2(0.018, 0.085), Vector2(0.018, 0.11), Vector2(0, 0.115)], Vector3(0.0, 0.15, 0), "chrome", _tin_node)
	_item("tin", "tin", "Shaker", _tin_node, Vector3(0, 0.09, 0), Vector2(0.1, 0.18))
	var spot := pivot(GLASS_AT, _desk)
	_item("serving", "serving", "Glass", spot, Vector3(0, 0.07, 0), Vector2(0.12, 0.15))
	var gun := pivot(_curve(-0.33, TOP, 0.24), _desk)
	cylinder(0.016, 0.1, Vector3(0, 0.05, 0), "#1c1a18 r0.5", gun)
	rounded(Vector3(0.04, 0.05, 0.035), 0.01, Vector3(0, 0.12, 0), "chrome", gun)
	tube([Vector3(0, 0.14, 0), Vector3(0.0, 0.17, 0.01), Vector3(0.03, 0.18, 0.02)], 0.007, "chrome", gun)
	tube([Vector3(0, 0.01, 0), Vector3(-0.05, 0.01, 0.0), Vector3(-0.07, 0.01, -0.05), Vector3(-0.05, 0.01, -0.12)], 0.007, "#1c1a18 r0.6", gun)
	CasinoLoungeJoin.join(gun, 8.0)
	_item("soda", "soda", "Soda gun", gun, Vector3(0, 0.1, 0), Vector2(0.09, 0.18))
	var spoon := pivot(_curve(0.235, TOP + 0.004, 0.2), _desk)
	spoon.rotation.z = -0.1
	cylinder(0.003, 0.26, Vector3(0, 0.13, 0), "chrome", spoon)
	ball(0.009, Vector3(0, 0.262, 0), "#c8452f r0.3", spoon)
	cylinder(0.02, 0.05, Vector3(0, 0.025, 0), "pent_brass", _desk).position = _curve(0.235, TOP + 0.025, 0.2)
	CasinoLoungeJoin.join(spoon, 8.0)
	_item("spoon", "spoon", "Bar spoon", spoon, Vector3(0, 0.14, 0), Vector2(0.07, 0.25))
	var strainer := pivot(_curve(0.33, TOP + 0.008, 0.24), _desk)
	cylinder(0.04, 0.004, Vector3.ZERO, "chrome", strainer)
	rounded(Vector3(0.022, 0.004, 0.08), 0.002, Vector3(0, 0.002, 0.07), "chrome", strainer)
	CasinoLoungeJoin.join(strainer, 8.0)
	_item("strainer", "strainer", "Strainer", strainer, Vector3(0, 0.01, 0.02), Vector2(0.09, 0.08))
	var bucket := pivot(_curve(0.46, TOP, 0.18), _desk)
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.066, 0.1), Vector2(0.07, 0.104), Vector2(0.062, 0.1), Vector2(0.058, 0.07), Vector2(0, 0.07)], Vector3.ZERO, "pent_brass", bucket)
	for i: int in 9:
		var cube := rounded(Vector3.ONE * 0.028, 0.005, Vector3(cos(i * 2.4) * 0.02 * (i % 3), 0.085 + 0.01 * (i % 2), sin(i * 2.4) * 0.02 * (i % 3)), "#e4f2f6 r0.06 a0.6", bucket)
		cube.rotation = Vector3(i, i * 1.3, i * 0.7)
	CasinoLoungeJoin.join(bucket, 8.0)
	_item("ice", "ice", "Ice", bucket, Vector3(0, 0.07, 0), Vector2(0.14, 0.13))
	var garnishes: Dictionary = CasinoLoungeDrink.data().garnishes
	for i: int in garnishes.size():
		var id: String = garnishes.keys()[i]
		var dish := pivot(_curve(0.6 + (i % 3) * 0.1, TOP, 0.12 + 0.12 * (i / 3)), _desk)
		lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.039, 0.022), Vector2(0.036, 0.022), Vector2(0.022, 0.005), Vector2(0, 0.005)], Vector3.ZERO, "#2fa39b r0.3", dish)
		for j: int in 4:
			var bit := HotelGlass.garnish("twist" if id == "peel" else id)
			bit.position = Vector3(cos(j * 2.4) * 0.012, 0.016 + j * 0.003, sin(j * 2.4) * 0.012)
			bit.rotation = Vector3(j * 0.4, j * 1.9, 1.2 if id != "mint" else 0.0)
			dish.add_child(bit)
		CasinoLoungeJoin.join(dish, 6.0)
		_item(id, "garnish", garnishes[id], dish, Vector3(0, 0.02, 0), Vector2(0.095, 0.06))
	var pail := pivot(_curve(-0.33, TOP, 0.33), _desk)
	lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.046, 0.03), Vector2(0.042, 0.03), Vector2(0.034, 0.005), Vector2(0, 0.005)], Vector3.ZERO, "#8a4a2a r0.3 m0.9", pail)
	_item("pail", "pail", "Slops", pail, Vector3(0, 0.02, 0), Vector2(0.1, 0.05))
	# The recipe on its stand.
	var stand := pivot(_curve(-0.72, TOP, 0.3), _desk)
	stand.rotation = Vector3(-0.75, 0.15, 0)
	rounded(Vector3(0.27, 0.13, 0.008), 0.004, Vector3(0, 0.07, 0), "pent_brass", stand)
	box(Vector3(0.256, 0.116, 0.003), Vector3(0, 0.07, 0.005), "#f2ead2 r0.9 g0.12", stand)
	_card = words("", 0.018, Vector3(-0.12, 0.12, 0.0075), Color("2a1c14"), "bold", stand)
	_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_card.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_card.width = 0.24 / _card.pixel_size
	_card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_item("card", "card", "Recipe card", stand, Vector3(0, 0.05, 0.03), Vector2(0.27, 0.12))
	for i: int in LAMPS:
		_lamps.append(ball(0.0065, Vector3(-0.155 + i * 0.04, TOP + 0.008, 0.31), "#5b4a30 r0.4 m0.4", _desk))
	_note = words("", 0.017, Vector3(-0.015, TOP + 0.004, 0.36), Color("ffd9a0"), "typed", _desk)
	_note.rotation.x = -0.9
	_note.position.y += 0.012
	_tag = words("", 0.022, Vector3.ZERO, Color("fff0cc"), "bold", _desk)
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.render_priority = 10
	var backing := StandardMaterial3D.new()
	backing.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	backing.albedo_color = Color(0.06, 0.03, 0.05)
	backing.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	backing.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	backing.no_depth_test = true
	backing.render_priority = 8
	var sheet := QuadMesh.new()
	sheet.material = backing
	_plate = part(sheet, Vector3.ZERO, _tag)
	_plate.visibility_range_end = 0.0
	_tag.hide()
	_stream = cylinder(0.003, 1.0, Vector3.ZERO, "#ffffff", _desk)
	_stream.visibility_range_end = 0.0
	_stream.hide()
	_fire = pivot(Vector3.ZERO, _desk)
	for i: int in 5:
		ball(0.012 + 0.006 * (i % 3), Vector3(0.012 * (i - 2), 0.012 * (i % 3), 0.008 * (i % 2)), ["#ffb23a g3 r1", "#ff7a2a g3 r1", "#fff0b0 g3 r1"][i % 3], _fire)
	_fire.hide()
	_pouring = loop("loop_bowling_bar_pour", Vector3(0, TOP, -0.2), -10.0, 8.0)
	_fizzing = loop("loop_soda", Vector3(0, TOP, -0.2), -12.0, 8.0)


func _item(id: String, kind: String, title: String, node: Node3D, middle: Vector3, size: Vector2) -> void:
	var item := Item.new()
	item.id = id
	item.kind = kind
	item.title = title
	item.node = node
	item.home = node.transform
	item.middle = node.position + middle
	item.size = size
	_items.append(item)


func find(id: String) -> Item:
	for item: Item in _items:
		if item.id == id:
			return item
	return null


# --- Pointing


func _start() -> void:
	set_process(true)
	_point_at(find("gin") if _at == null else _at)
	_show_card()
	_station.say_hint("Hold to pour: a lamp is half an ounce.   [R]  Toss the bottle, then press to catch it   [Tab]  Next recipe")


func _stop() -> void:
	_down = false
	_put_back()
	_tag.hide()
	set_process(false)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _busy == null:
			_point_with((event as InputEventMouseMotion).position)
		return
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
			toss()
		elif button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed and _busy == null:
				_point_with(button.position)
			_down = button.pressed
			if button.pressed:
				press(_at.id if _at != null else "")
		return
	if event.is_echo():
		return
	if event.is_action_pressed(&"extra"):
		_station.leave()
		return
	var key := event as InputEventKey
	if key != null and key.pressed and key.physical_keycode == KEY_R:
		toss()
	elif key != null and key.pressed and key.physical_keycode == KEY_TAB:
		press("card")
	elif event.is_action_pressed(&"fire") and _station.is_held() and _at != null:
		press(_at.id)
	else:
		for way: Array in [[&"left", Vector2.LEFT], [&"right", Vector2.RIGHT], [&"forward", Vector2.UP], [&"back", Vector2.DOWN]]:
			if event.is_action_pressed(way[0]) and _busy == null:
				_step(way[1])


func _step(way: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var flat := func(item: Item) -> Vector2:
		var seen := camera.to_local(_desk.to_global(item.middle))
		return Vector2(seen.x, -seen.y) / -seen.z
	var from: Vector2 = flat.call(_at)
	var choice: Item
	var nearest := INF
	for item: Item in _items:
		var there: Vector2 = flat.call(item) - from
		var ahead := there.dot(way)
		var off := absf(there.dot(way.orthogonal()))
		if item == _at or ahead < 0.02 or off > ahead * 1.6 + 0.03:
			continue
		if ahead + off * 2.0 < nearest:
			nearest = ahead + off * 2.0
			choice = item
	if choice != null:
		_point_at(choice)


func _point_with(at: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var choice: Item
	var nearest := 1.0
	for item: Item in _items:
		var middle := _desk.to_global(item.middle)
		var center := camera.unproject_position(middle)
		var across := camera.unproject_position(middle + camera.global_basis.x * item.size.x / 2.0).x - center.x
		var up := center.y - camera.unproject_position(middle + camera.global_basis.y * item.size.y / 2.0).y
		var off := ((at - center) / Vector2(maxf(across, 1.0), maxf(up, 1.0))).abs()
		if maxf(off.x, off.y) * 0.8 < nearest:
			nearest = maxf(off.x, off.y) * 0.8
			choice = item
	if choice != null:
		_point_at(choice)


func _point_at(item: Item) -> void:
	_at = item
	_label()


func _label() -> void:
	if _at == null or _tag == null:
		return
	_tag.visible = _station.in_use()
	_tag.text = "%s\n%s" % [_at.title, _action_of(_at)]
	var shape := _tag.font.get_multiline_string_size(_tag.text, HORIZONTAL_ALIGNMENT_CENTER, -1, _tag.font_size) * _tag.pixel_size
	(_plate.mesh as QuadMesh).size = shape + Vector2(0.026, 0.01)
	_tag.position = _at.middle + Vector3(0, _at.size.y / 2.0 + 0.045, 0.05)


func _action_of(item: Item) -> String:
	match item.kind:
		"bottle":
			return "Press to catch" if _air >= 0.0 else "Hold to pour"
		"soda":
			return "Hold to top up the glass" if _has_glass else "Needs a glass"
		"glass":
			return "Use this one"
		"serving":
			return "Pick one on the left" if not _has_glass else "Serve it" if drink.volume() > 0.05 else "Waiting for the drink"
		"tin":
			return "Keep pressing, in time" if tin.volume() > 0.05 else "Empty"
		"spoon":
			return "Hold to stir"
		"strainer":
			return "Strain into the glass"
		"ice":
			return "Into the shaker" if not tin.ice else "Into the glass"
		"garnish":
			return "Light it" if item.id == "peel" else "Add"
		"pail":
			return "Start over"
	return "Next recipe"


# --- Working


## What pressing on something does. Pouring and stirring go on while the button is held.
func press(id: String) -> void:
	if _air >= 0.0:
		_catch()
		return
	if _busy != null:
		if _busy.kind == "tin":
			_shake(true)
		return
	var item := find(id)
	if item == null:
		return
	match item.kind:
		"bottle", "soda":
			if item.kind == "soda" and not _has_glass:
				Captions.say(self, "Pick a glass first.")
				return
			_busy = item
			_poured = 0.0
			_reach = 0.0
			_begin_clock()
		"tin":
			if tin.volume() < 0.05 or not tin.ice:
				Captions.say(self, "The shaker is empty." if tin.volume() < 0.05 else "Add ice before shaking.")
				return
			_busy = item
			_hits = 0
			_beats.clear()
			_shake(true)
		"spoon":
			if tin.volume() < 0.05 or not tin.ice:
				Captions.say(self, "The shaker is empty." if tin.volume() < 0.05 else "Add ice before stirring.")
				return
			_busy = item
			_stirred = 0.0
		"glass":
			_choose(id)
		"serving":
			if drink.volume() > 0.05:
				serve()
				return
		"strainer":
			strain()
		"ice":
			if not tin.ice and drink.volume() < 0.05:
				tin.ice = true
			elif _has_glass:
				drink.ice = true
			sound("hotel_clink", Vector3(0, TOP, -0.2), -8.0, 1.2)
		"garnish":
			_add_garnish(id)
		"pail":
			_empty()
			sound("splat", Vector3(0, TOP, -0.2), -14.0, 0.7)
		"card":
			card = (card + 1) % (CasinoLoungeDrink.data().recipes as Array).size()
			sound("hotel_card", Vector3(0, TOP, -0.2), -14.0)
	_refresh()


func _begin_clock() -> void:
	if _clock < 0.0:
		_clock = 0.0


func _choose(id: String) -> void:
	if drink.volume() > 0.05:
		Captions.say(self, "That glass already has a drink in it. Serve it or start over.")
		return
	if _glass != null:
		_glass.queue_free()
	drink = CasinoLoungeDrink.new()
	drink.glass = id
	_glass = CasinoLoungeGlass.new(id)
	_glass.drink = drink
	_desk.add_child(_glass)
	_glass.position = GLASS_AT
	_has_glass = true
	sound("bowling_bar_set", Vector3(0, TOP, -0.2), -8.0)


func strain() -> void:
	if not _has_glass:
		Captions.say(self, "Pick a glass first.")
		return
	if tin.volume() < 0.05:
		Captions.say(self, "The shaker is empty.")
		return
	var room_left := _glass.full() - drink.volume()
	if tin.volume() > room_left: # The rest goes down the drain, in proportion.
		var share := maxf(room_left, 0.0) / tin.volume()
		for id: String in tin.parts:
			tin.parts[id] *= share
	var kept_ice := drink.ice
	var on_top := drink.garnish
	tin.pour_into(drink)
	drink.ice = kept_ice
	drink.garnish = on_top
	sound("hotel_pour", Vector3(0, TOP, -0.2), -6.0, 1.2)


func _add_garnish(id: String) -> void:
	if not _has_glass:
		Captions.say(self, "Pick a glass first.")
		return
	drink.garnish = id
	if id != "peel":
		sound("bowling_bar_clink", Vector3(0, TOP, -0.2), -16.0, 1.5)
		return
	show += 1
	sound("casino_lounge_flame", Vector3(0, TOP, -0.2), -2.0)
	_fire.position = GLASS_AT + Vector3(0.03, _glass.height() + 0.05, 0)
	_fire.scale = Vector3.ONE * 0.2
	_fire.show()
	var glow := lamp(_fire.position + Vector3(0, 0.1, 0.05), Color("ffab5a"), 1.6, 2.5, _desk)
	var tween := create_tween()
	tween.tween_property(_fire, "scale", Vector3(1.6, 2.2, 1.6), 0.16)
	tween.tween_property(_fire, "scale", Vector3.ONE * 0.05, 0.45)
	tween.parallel().tween_property(glow, "light_energy", 0.0, 0.45)
	tween.tween_callback(func() -> void:
		_fire.hide()
		glow.queue_free())


## Throws the bottle pointed at. It has to be caught on its way down.
func toss() -> void:
	if _busy != null or _at == null or _at.kind != "bottle":
		return
	_busy = _at
	_air = 0.0
	_begin_clock()
	sound("casino_lounge_toss", Vector3(0, 1.2, -0.2), -6.0)
	_label()


func _catch() -> void:
	if _air < CATCH:
		return # Too eager. There is still time.
	show += 1
	_air = -1.0
	_reach = 0.0
	_poured = 0.0
	sound("casino_lounge_catch", Vector3(0, 1.1, -0.2), -2.0, 1.1)
	_label()


func _shake(by_hand: bool) -> void:
	if by_hand and _hits > 0:
		_beats.append(_since)
	_hits += 1
	_since = 0.0
	sound("casino_lounge_shake", Vector3(0, 1.1, -0.2), -4.0, 1.0 if _hits % 2 == 0 else 0.9)
	if _hits == HITS:
		tin.method = "shaken"
		if _is_steady():
			show += 1
			Captions.say(self, "You kept an even rhythm.", 3.0)


## True if the shakes came by hand and evenly.
func _is_steady() -> bool:
	if _beats.size() < HITS - 2:
		return false
	var middle := 0.0
	for beat: float in _beats:
		middle += beat / _beats.size()
	for beat: float in _beats:
		if absf(beat - middle) > middle * 0.3:
			return false
	return true


func _empty() -> void:
	tin.clear()
	if _glass != null:
		_glass.queue_free()
		_glass = null
	drink = CasinoLoungeDrink.new()
	_has_glass = false
	show = 0
	_clock = -1.0


## Slides the drink over, scores it and puts it in the player's hand.
func serve() -> void:
	var made := drink
	var counts := maxi(roundi(_clock), 1)
	var showy := show > 0 or (_clock >= 0.0 and _clock <= QUICK)
	var said := made.verdict(showy)
	var player := _station.player
	var comets: int = said.comets
	var id: String = said.id
	_glass.queue_free()
	_glass = null
	_empty()
	if not id.is_empty():
		var old: Dictionary = best.get(id, {})
		best[id] = {"comets": maxi(comets, int(old.get("comets", 0))), "counts": mini(counts, int(old.get("counts", 999)))}
		Casino.pay(self, comets)
	_refresh()
	if player != null:
		_station.leave()
		CasinoLoungeGlass.hand_over(player, made, said.name, said.line)
	sound("bowling_bar_clink", Vector3(0, TOP, -0.2), -4.0)
	var stars := "★".repeat(comets)
	Captions.say(self, "%s  %s\n%s  %d counts%s" % [said.name, stars, said.line, counts, ", with a trick." if show_words(comets, showy) else "."], 6.0)
	if made.is_a_perihelion():
		sound("casino_star", Vector3(0, 1.4, 0), 0.0)
		Casino.win(self, "cocktail", comets)
	served.emit(id, comets)


static func show_words(comets: int, showy: bool) -> bool:
	return showy and comets > 1


func _refresh() -> void:
	if _glass != null:
		_glass.refresh()
	_tin_top.visible = _busy != null and _busy.kind == "tin"
	_note.text = CasinoLoungeDrink.written(tin.parts) if not tin.parts.is_empty() else CasinoLoungeDrink.written(drink.parts)
	if tin.ice:
		_note.text += ("  +  " if not _note.text.is_empty() else "") + "ice"
	var wide := CasinoLoungeDrink.width_of(_note)
	_note.scale = Vector3.ONE * minf(1.0, 0.75 / maxf(wide, 0.01))
	_show_card()
	_label()


## The card on the stand. The house drink's has only what the player has read on the torn coaster.
func _show_card() -> void:
	var recipe: Dictionary = CasinoLoungeDrink.data().recipes[card]
	var lines := PackedStringArray([String(recipe.name).to_upper()])
	if recipe.id == "perihelion":
		var found := 0
		for i: int in 3:
			if has_coaster(i):
				found += 1
				lines.append(["1½ gin, 1 apricot brandy", "¾ lemon, ¼ grenadine. Shake", "Coupe. A peel, over a flame"][i])
		if found < 3:
			lines.append("The recipe is on a coaster torn in three pieces." if found == 0 else "%d of 3 pieces read." % found)
	else:
		lines.append(CasinoLoungeDrink.written(recipe.parts))
		lines.append("%s. %s%s, %s." % ["Shake" if recipe.method == "shaken" else "Stir", CasinoLoungeDrink.data().glasses[recipe.glass].name, ", ice" if recipe.ice else "", String(CasinoLoungeDrink.data().garnishes[recipe.garnish]).to_lower()])
	if best.has(recipe.id):
		lines.append("Yours: %d of 5 comets, %d counts" % [int(best[recipe.id].comets), int(best[recipe.id].counts)])
	_card.text = "\n".join(lines)


## Whether the player has read this piece of the coaster.
func has_coaster(i: int) -> bool:
	var floors := FloorManager.containing(self)
	return floors != null and Facts.has("item_read:%d/Generated/Props/LoungeCoaster%s/Document" % [floors.base, ["A", "B", "C"][i]])


# --- Time


func _process(delta: float) -> void:
	if _clock >= 0.0:
		_clock += delta
	_since += delta
	var held := _down or _station.is_held()
	if _busy == null:
		return
	if _air >= 0.0:
		_fly(delta)
	elif _busy.kind == "bottle" or _busy.kind == "soda":
		_pour(delta, held)
	elif _busy.kind == "tin":
		_tin_node.position = TIN_AT + Vector3(0.05, 0.28 + 0.07 * cos(minf(_since * 14.0, PI)), 0.05)
		_tin_node.rotation.z = -0.9 + 0.35 * cos(minf(_since * 14.0, PI))
		_tin_top.show()
		if held and _since > 0.3:
			_shake(false)
		elif not held and _since > 0.75:
			if _hits < HITS:
				Captions.say(self, "It is not cold yet. Keep shaking.")
			_put_back()
	elif _busy.kind == "spoon":
		if held:
			_stirred += delta
			var turn := _stirred * 9.0
			_busy.node.position = TIN_AT + Vector3(cos(turn) * 0.018, 0.04, sin(turn) * 0.018)
			_busy.node.rotation.z = -0.1 - 0.06 * cos(turn)
			if fmod(_stirred, 0.7) < delta:
				sound("bowling_bar_stir", Vector3(0, TOP, -0.2), -10.0)
			if _stirred >= 1.8 and tin.method != "stirred":
				tin.method = "stirred"
				sound("hotel_clink", Vector3(0, TOP, -0.2), -14.0, 1.5)
				Captions.say(self, "The drink is cold.", 2.5)
		else:
			if _stirred < 1.8:
				Captions.say(self, "It is not cold yet. Keep stirring.")
			_put_back()


func _fly(delta: float) -> void:
	_air += delta
	var along := _air / AIR
	var home := _busy.home.origin
	var spin := TAU * minf(along, 1.0)
	_busy.node.transform = Transform3D(Basis(Vector3.BACK, -spin), home.lerp(Vector3(0, TOP + 0.12, 0.28), minf(along * 1.6, 1.0)) + Vector3(0, 0.62 * sin(PI * minf(along, 1.0)), 0))
	_busy.node.translate_object_local(Vector3(0, -0.1 * sin(PI * along), 0))
	_tag.modulate = Color("7dffb0") if _air >= CATCH else Color("fff0cc")
	if _air >= AIR:
		_air = -1.0
		_tag.modulate = Color("fff0cc")
		sound("casino_lounge_catch", Vector3(0, 1.0, -0.2), -10.0, 0.75)
		Captions.say(self, "You missed the bottle. It did not break.", 3.0)
		_put_back()


## The bottle tips over, runs, and runs on a moment after it is let go.
func _pour(delta: float, held: bool) -> void:
	_tag.modulate = Color("fff0cc")
	_reach = move_toward(_reach, 1.0 if held else 0.0, delta / TILT)
	var soda := _busy.kind == "soda"
	var into := drink if soda else tin
	var mouth_at := (GLASS_AT + Vector3(0, 0.22, 0)) if soda else (TIN_AT + Vector3(0, 0.23, 0))
	var facts := CasinoLoungeDrink.liquid(_busy.id)
	var eased := smoothstep(0.0, 1.0, _reach)
	if soda:
		_busy.node.transform = Transform3D(Basis(Vector3.BACK, -2.6 * eased), _busy.home.origin.lerp(mouth_at + Vector3(-0.05, 0.12, 0), eased))
	else:
		var tilt := -2.05 * eased
		var up: Vector3 = Vector3(sin(-tilt), cos(tilt), 0) * float(_busy.node.get_meta(&"mouth"))
		_busy.node.transform = Transform3D(Basis(Vector3.BACK, tilt), _busy.home.origin.lerp(mouth_at - up, eased))
	var room_left := (_glass.full() if soda else TIN_FULL) - into.volume()
	var running := _reach > 0.7 and room_left > 0.0
	var speaker := _fizzing if soda else _pouring
	if running:
		var flow := FLOW * inverse_lerp(0.7, 1.0, _reach)
		if facts.get("dash", false): # One shake, one dash.
			var was := _poured
			_poured += delta
			if held and (was == 0.0 or floori(_poured / 0.45) > floori(was / 0.45)):
				into.parts[_busy.id] = into.parts.get(_busy.id, 0.0) + CasinoLoungeDrink.DASH
				sound("casino_lounge_count", Vector3(0, TOP, -0.2), -10.0, 1.7)
		else:
			var before := _poured
			_poured += minf(flow * delta, room_left)
			into.parts[_busy.id] = into.parts.get(_busy.id, 0.0) + _poured - before
			if floori(_poured * 2.0) > floori(before * 2.0):
				sound("casino_lounge_count", Vector3(0, TOP, -0.2), -6.0, 1.0 + 0.06 * floori(_poured * 2.0))
		if not speaker.playing:
			speaker.play()
	elif speaker.playing:
		speaker.stop()
	_stream.visible = running and not facts.get("dash", false)
	if _stream.visible:
		(_stream.mesh as CylinderMesh).material = Blocks.material(String(facts.color) + " r0.1 g0.3")
		var base := (GLASS_AT if soda else TIN_AT) + Vector3(0, 0.03, 0)
		_stream.position = (mouth_at + base) / 2.0
		_stream.scale = Vector3(1, mouth_at.y - base.y, 1)
	for i: int in LAMPS:
		_lamps[i].material_override = Blocks.material("#ffc978 g3") if not facts.get("dash", false) and _poured >= (i + 1) * 0.5 else null
	if soda and _glass != null and running:
		_glass.refresh()
	if not held and _reach <= 0.0:
		_put_back()


func _put_back() -> void:
	if _busy == null:
		return
	var item := _busy
	_busy = null
	_air = -1.0
	_pouring.stop()
	_fizzing.stop()
	_stream.hide()
	item.node.transform = item.home
	if item.kind == "bottle":
		sound("bowling_bar_set", Vector3(0, TOP, -0.2), -12.0)
	_refresh()
