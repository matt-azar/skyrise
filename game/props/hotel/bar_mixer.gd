class_name HotelBarMixer
extends Prop
## The back bar of The Long Hour, where drinks are really mixed. The player
## points at bottles and holds to pour, then shakes or stirs, strains and adds
## a garnish. A slate keeps count. What is in the glass is up to HotelDrink.

const POUR := 0.7 # Ounces a second.
const TOP := 0.96 # The height of the work surface.
const MIXING_AT := Vector3(-0.27, TOP, 0.16)
const GLASS_AT := Vector3(-0.06, TOP, 0.16)
const MIXING_FULL := 12.0
const SHAKE_SECONDS := 1.4

## One thing on the bar to point at.
class Item:
	var id := ""
	var kind := ""
	var title := ""
	var action := ""
	var holds := false ## Works for as long as the button is held.
	var node: Node3D
	var home := Transform3D.IDENTITY
	var middle := Vector3.ZERO
	var size := Vector2(0.09, 0.1)

var mixing := HotelDrink.new()
var drink := HotelDrink.new()
var into_glass := false

var _station: PropStation
var _items: Array[Item] = []
var _at: Item
var _busy: Item # The bottle or tool in hand.
var _reach := 0.0 # From 0, on its shelf, to 1, over the glass.
var _mouse_down := false
var _worked := 0.0
var _ticked := 0
var _mixing_glass: HotelGlass
var _glass: HotelGlass
var _tin: Node3D
var _stream: MeshInstance3D
var _pouring: AudioStreamPlayer3D
var _shaking: AudioStreamPlayer3D
var _fizzing: AudioStreamPlayer3D
var _slate: Label3D
var _tag: Label3D
var _plate: MeshInstance3D # Behind the tag, so it reads against anything.
var _mat: MeshInstance3D


func _ready() -> void:
	_build_bottles()
	await FloorManager.breathe(self)
	_build_tools()
	await FloorManager.breathe(self)
	_station = station("Mix a drink", "", Vector3(1.5, 0.95, 0.3), Vector3(0, 1.38, 0.2), Vector3(0, 1.6, 1.02), Vector3(0, 1.3, -0.05))
	_station.wants_mouse = true
	_station.field_of_view = 54.0
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	await FloorManager.breathe(self)
	_build_clock()
	await FloorManager.breathe(self)
	set_process(false)
	Blocks.light_from_probes(self)


# --- Building


func _build_bottles() -> void:
	var bottles: Array = HotelDrink.data().bottles
	for i: int in bottles.size():
		var facts: Dictionary = bottles[i]
		var front := i >= 9
		var at := Vector3(-0.54 + (i % 9) * 0.135, 1.114 if front else 1.434, -0.055 if front else -0.185)
		var node := _bottle(facts, i)
		node.position = at
		var item := _item(facts.id, "bottle", facts.name, "Pour", node, Vector3(0, 0.12, 0), Vector2(0.125, 0.26))
		item.holds = true


## Bottles are wide or narrow, tall or squat, so each can be told apart.
func _bottle(facts: Dictionary, i: int) -> Node3D:
	var node := pivot(Vector3.ZERO)
	var body := String(facts.glass) + " r0.1 g0.22"
	var paper := String(facts.label) + " r0.8"
	var wide: float = [0.036, 0.034, 0.042, 0.04, 0.046, 0.035, 0.035, 0.042, 0.04][i % 9]
	var tall: float = [0.17, 0.2, 0.13, 0.15, 0.11, 0.19, 0.18, 0.15, 0.14][i % 9]
	if facts.kind in ["sour", "sugar"]: # Plain bar bottles with a paper band.
		wide = 0.033
		tall = 0.15
	elif facts.kind == "dash":
		wide = 0.023
		tall = 0.1
	var neck := tall + wide * 1.1
	lathe([Vector2(0, 0), Vector2(wide * 0.94, 0), Vector2(wide, 0.006), Vector2(wide, tall), Vector2(wide * 0.75, tall + wide * 0.55), Vector2(0.013, neck), Vector2(0.012, neck + 0.05), Vector2(0, neck + 0.05)], Vector3.ZERO, body, node)
	if facts.kind != "odd":
		lathe([Vector2(wide + 0.0006, tall * 0.24), Vector2(wide + 0.0006, tall * 0.86)], Vector3.ZERO, paper, node)
		var short := String(facts.name).split(" ")
		var name_only: String = " ".join(short.slice(0, 2)) if short.size() < 4 else " ".join(short.slice(0, 2))
		var label := words(name_only.replace(" ", "\n"), 0.0145 if facts.kind != "dash" else 0.0085, Vector3(0, tall * 0.55, wide + 0.0016), Color("2a1c14") if Color(String(facts.label)).get_luminance() > 0.4 else Color("e8d29a"), "deco", node)
		label.line_spacing = -8.0
		label.visibility_range_end = 5.0
	cylinder(0.005, 0.045, Vector3(0, neck + 0.065, 0), "chrome", node)
	cylinder(0.014, 0.014, Vector3(0, neck + 0.05, 0), "hotel_gold" if i % 2 == 0 else "#1c1a18 r0.5", node)
	node.set_meta(&"mouth", neck + 0.088)
	return node


func _build_tools() -> void:
	var bar := HotelDrink.data()
	_mat = rounded(Vector3(0.44, 0.006, 0.15), 0.003, Vector3(-0.165, TOP + 0.002, 0.16), "#15110f r0.9")
	var glasses: Dictionary = bar.glasses
	for i: int in glasses.size():
		var id: String = glasses.keys()[i]
		var one := HotelGlass.new(id)
		add_child(one)
		one.position = Vector3(-0.86 + i * 0.105, TOP, 0.16)
		var behind := HotelGlass.new(id)
		add_child(behind)
		behind.position = one.position + Vector3(0.012, 0, -0.11)
		_item(id, "glass", String(glasses[id].name).capitalize(), "Use", one, Vector3(0, one.height() * 0.55, 0), Vector2(0.09, one.height()))
	_mixing_glass = HotelGlass.new("mixing")
	add_child(_mixing_glass)
	_mixing_glass.position = MIXING_AT
	_item("mixing", "mixing", "Mixing glass", "Pour into this", _mixing_glass, Vector3(0, 0.08, 0), Vector2(0.1, 0.17))
	var spot := pivot(GLASS_AT)
	_item("serving", "serving", "Glass", "", spot, Vector3(0, 0.07, 0), Vector2(0.1, 0.15))
	_tin = pivot(Vector3(-0.385, TOP, 0.2))
	lathe([Vector2(0.047, 0), Vector2(0.049, 0.004), Vector2(0.036, 0.15), Vector2(0.03, 0.165), Vector2(0, 0.168)], Vector3.ZERO, "chrome", _tin)
	_item("tin", "tin", "Shaker", "Shake", _tin, Vector3(0, 0.08, 0), Vector2(0.09, 0.17)).holds = true
	var jar := pivot(Vector3(0.09, TOP, 0.12))
	lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.034, 0.1), Vector2(0.031, 0.1), Vector2(0.028, 0.01), Vector2(0, 0.01)], Vector3.ZERO, "hotel_brass", jar)
	var spoon := pivot(Vector3(0.09, TOP + 0.015, 0.12))
	spoon.rotation.z = -0.13
	cylinder(0.0025, 0.26, Vector3(0, 0.13, 0), "chrome", spoon)
	ball(0.007, Vector3(0, 0.262, 0), "chrome", spoon)
	_item("spoon", "spoon", "Bar spoon", "Stir", spoon, Vector3(0.0, 0.13, 0), Vector2(0.07, 0.24)).holds = true
	var strainer := pivot(Vector3(0.19, TOP + 0.008, 0.18))
	cylinder(0.042, 0.003, Vector3.ZERO, "chrome", strainer)
	var coil: Array[Vector3] = []
	for i: int in 25:
		coil.append(Vector3(cos(i * TAU / 24.0) * 0.042, 0, sin(i * TAU / 24.0) * 0.042))
	tube(coil, 0.005, "chrome", strainer)
	rounded(Vector3(0.022, 0.004, 0.09), 0.002, Vector3(0, 0.002, 0.08), "chrome", strainer)
	_item("strainer", "strainer", "Strainer", "Strain", strainer, Vector3(0, 0.01, 0.03), Vector2(0.1, 0.07))
	var bucket := pivot(Vector3(0.33, TOP, 0.13))
	lathe([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.075, 0.12), Vector2(0.079, 0.125), Vector2(0.071, 0.12), Vector2(0.066, 0.085), Vector2(0, 0.085)], Vector3.ZERO, "hotel_brass", bucket)
	for i: int in 11:
		var cube := rounded(Vector3.ONE * 0.03, 0.005, Vector3(cos(i * 2.4) * 0.045 * (i % 3) / 2.0, 0.1 + 0.012 * (i % 2), sin(i * 2.4) * 0.045 * (i % 3) / 2.0), "#e4f2f6 r0.06 a0.6", bucket)
		cube.rotation = Vector3(i, i * 1.3, i * 0.7)
	_item("ice", "ice", "Ice", "Add", bucket, Vector3(0, 0.08, 0), Vector2(0.15, 0.14))
	var pail := pivot(Vector3(0.3, TOP, 0.265))
	lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.052, 0.045), Vector2(0.048, 0.045), Vector2(0.037, 0.006), Vector2(0, 0.006)], Vector3.ZERO, "#8a4a2a r0.3 m0.9", pail)
	_item("pail", "pail", "Slops", "Start over", pail, Vector3(0, 0.02, 0), Vector2(0.1, 0.05))
	var garnishes: Dictionary = bar.garnishes
	for i: int in garnishes.size():
		var id: String = garnishes.keys()[i]
		var dish := pivot(Vector3(0.5 + i * 0.092, TOP, 0.2 - (i % 2) * 0.05))
		lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.039, 0.024), Vector2(0.036, 0.024), Vector2(0.022, 0.005), Vector2(0, 0.005)], Vector3.ZERO, "hotel_china", dish)
		for j: int in 5:
			var bit := HotelGlass.garnish(id)
			bit.position = Vector3(cos(j * 2.4) * 0.016 * (j % 3) / 1.5, 0.018 + j * 0.003, sin(j * 2.4) * 0.016 * (j % 3) / 1.5)
			bit.rotation = Vector3(j * 0.4, j * 1.9, 1.2 if id != "mint" else 0.0)
			dish.add_child(bit)
		_item(id, "garnish", garnishes[id], "Add", dish, Vector3(0, 0.02, 0), Vector2(0.085, 0.055))
	var siphon := pivot(Vector3(-0.8, TOP + 0.0, -0.1))
	lathe([Vector2(0, 0), Vector2(0.046, 0), Vector2(0.05, 0.02), Vector2(0.05, 0.16), Vector2(0.02, 0.21), Vector2(0, 0.21)], Vector3.ZERO, "#9fc6be r0.08 g0.1", siphon)
	lathe([Vector2(0.022, 0.2), Vector2(0.024, 0.24), Vector2(0.012, 0.27), Vector2(0, 0.272)], Vector3.ZERO, "chrome", siphon)
	tube([Vector3(0, 0.25, 0), Vector3(0.05, 0.265, 0.0), Vector3(0.085, 0.25, 0), Vector3(0.09, 0.22, 0)], 0.006, "chrome", siphon)
	tube([Vector3(0, 0.27, 0), Vector3(-0.03, 0.29, 0), Vector3(-0.07, 0.24, 0)], 0.005, "chrome", siphon)
	_item("soda", "soda", bar.soda.name, "Pour", siphon, Vector3(0, 0.14, 0), Vector2(0.12, 0.28)).holds = true
	# The slate that keeps count.
	var slate := pivot(Vector3(0.785, 1.24, -0.1))
	slate.rotation.x = -0.12
	rounded(Vector3(0.29, 0.4, 0.014), 0.004, Vector3.ZERO, "hotel_walnut", slate)
	box(Vector3(0.262, 0.372, 0.004), Vector3(0, 0, 0.007), "#1b2220 r0.9", slate)
	_slate = words("", 0.019, Vector3(-0.118, 0.17, 0.011), Color(0.92, 0.92, 0.86), "serif", slate)
	_slate.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_slate.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_slate.width = 0.238 / _slate.pixel_size
	_slate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_slate.line_spacing = 2.0
	_tag = words("", 0.022, Vector3.ZERO, Color("fff0cc"), "serif_bold")
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.outline_size = 0
	_tag.outline_modulate = Color(0.05, 0.03, 0.02, 0.9)
	_tag.render_priority = 10
	_tag.outline_render_priority = 9
	var backing := StandardMaterial3D.new()
	backing.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	backing.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	backing.albedo_color = Color(0.05, 0.03, 0.02, 1.0)
	backing.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	backing.no_depth_test = true
	backing.render_priority = 8
	var sheet := QuadMesh.new()
	sheet.material = backing
	_plate = part(sheet, Vector3.ZERO, _tag)
	_tag.hide()
	_stream = cylinder(0.0032, 1.0, Vector3.ZERO, "#ffffff")
	_stream.hide()
	_pouring = loop("loop_water_tap", GLASS_AT, -20.0, 8.0)
	_pouring.pitch_scale = 1.6
	_fizzing = loop("loop_soda", GLASS_AT, -14.0, 8.0)
	_shaking = loop("loop_hotel_shaker", GLASS_AT, -8.0, 12.0)
	_write()


## Five minutes to eight, until dinner has been served.
func _build_clock() -> void:
	words("THE LONG HOUR", 0.15, Vector3(0, 2.62, -0.155), Color("ffcf7a"), "deco")
	var face := pivot(Vector3(0, 2.9, -0.15))
	cylinder(0.12, 0.02, Vector3.ZERO, "hotel_gold", face).rotation.x = PI / 2.0
	cylinder(0.106, 0.022, Vector3(0, 0, 0.001), "#f6e8c4 r0.6 g0.35", face).rotation.x = PI / 2.0
	for i: int in 12:
		var way := Vector3(sin(i * TAU / 12.0), cos(i * TAU / 12.0), 0)
		box(Vector3(0.005, 0.018 if i % 3 == 0 else 0.01, 0.002), way * 0.092 + Vector3(0, 0, 0.0125), "#1c1410 r0.6", face).rotation.z = -i * TAU / 12.0
	var hour := pivot(Vector3(0, 0, 0.0145), face)
	box(Vector3(0.008, 0.06, 0.002), Vector3(0, 0.026, 0), "#1c1410 r0.6", hour)
	var minute := pivot(Vector3(0, 0, 0.017), face)
	box(Vector3(0.005, 0.088, 0.002), Vector3(0, 0.038, 0), "#1c1410 r0.6", minute)
	var show_time := func() -> void:
		var hotel := Hotel.of(self)
		var served: bool = hotel != null and int(hotel.memory.get("dinner", 0)) > 0
		hour.rotation.z = -TAU * ((8.0 if served else 7.92) / 12.0)
		minute.rotation.z = -TAU * (0.0 if served else 55.0 / 60.0)
	show_time.call()
	var home := Hotel.of(self)
	if home != null:
		home.restored.connect(show_time)
		home.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"dinner_served":
				show_time.call())


func _item(id: String, kind: String, title: String, action: String, node: Node3D, middle: Vector3, size: Vector2) -> Item:
	var item := Item.new()
	item.id = id
	item.kind = kind
	item.title = title
	item.action = action
	item.node = node
	item.home = node.transform
	item.middle = node.position + middle
	item.size = size
	_items.append(item)
	return item


# --- Using it


func _start() -> void:
	set_process(true)
	_tag.show()
	_point_at(_items[0] if _at == null else _at)
	_station.say_hint("Point and click, or WASD and Space.  Hold to pour.   [Q]  Step back")


func _stop() -> void:
	_mouse_down = false
	_put_back()
	_tag.hide()
	set_process(false)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _busy == null:
			_point_with((event as InputEventMouseMotion).position)
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var button := event as InputEventMouseButton
		if button.pressed and _busy == null:
			_point_with(button.position)
			if _at != null:
				_mouse_down = true
				press(_at.id)
		elif not button.pressed:
			_mouse_down = false
		return
	if event.is_action_pressed(&"extra"):
		_station.leave()
		return
	if event.is_echo():
		return
	if event.is_action_pressed(&"fire") and _station.is_held() and _at != null:
		press(_at.id)
		return
	for way: Array in [[&"left", Vector2.LEFT], [&"right", Vector2.RIGHT], [&"forward", Vector2.UP], [&"back", Vector2.DOWN]]:
		if event.is_action_pressed(way[0]) and _busy == null:
			_step(way[1])


func find(id: String) -> Item:
	for item: Item in _items:
		if item.id == id:
			return item
	return null


## Where something appears, as seen from in front: across, and down.
func _flat(item: Item) -> Vector2:
	return Vector2(item.middle.x, -item.middle.y + (item.middle.z + 0.1) * 0.8)


func _step(way: Vector2) -> void:
	if _at == null:
		_point_at(_items[0])
		return
	var from := _flat(_at)
	var best: Item
	var nearest := INF
	for item: Item in _items:
		var there := _flat(item) - from
		var ahead := there.dot(way)
		if item == _at or ahead < 0.02:
			continue
		var off := absf(there.dot(way.orthogonal()))
		if off > ahead * 1.6 + 0.03:
			continue
		var cost := ahead + off * 2.0
		if cost < nearest:
			nearest = cost
			best = item
	if best != null:
		_point_at(best)


func _point_with(at: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var best: Item
	var nearest := 1.0
	for item: Item in _items:
		var middle := to_global(item.middle)
		var center := camera.unproject_position(middle)
		var across := camera.unproject_position(middle + camera.global_basis.x * item.size.x / 2.0).x - center.x
		var up := center.y - camera.unproject_position(middle + camera.global_basis.y * item.size.y / 2.0).y
		var off := ((at - center) / Vector2(maxf(across, 1.0), maxf(up, 1.0))).abs()
		var miss := maxf(off.x, off.y) * 0.8
		if miss < nearest:
			nearest = miss
			best = item
	_point_at(best)


func _point_at(item: Item) -> void:
	if item == _at and item != null:
		_label()
		return
	_at = item
	if item != null and _station.in_use():
		sound("click", item.middle, -34.0, 1.6)
	_label()


func _label() -> void:
	_tag.visible = _at != null and _station.in_use()
	if _at == null:
		return
	_tag.text = "%s\n%s" % [_at.title, _action_of(_at)] if not _action_of(_at).is_empty() else _at.title
	var shape := _tag.font.get_multiline_string_size(_tag.text, HORIZONTAL_ALIGNMENT_CENTER, -1, _tag.font_size) * _tag.pixel_size
	(_plate.mesh as QuadMesh).size = shape + Vector2(0.024, 0.008)
	_tag.position = _at.middle + Vector3(0, _at.size.y / 2.0 + 0.05, 0.06)


func _action_of(item: Item) -> String:
	var where := "glass" if into_glass and _glass != null else "mixing glass"
	match item.kind:
		"bottle", "soda":
			return "Hold to pour into the " + where
		"mixing":
			return "" if not into_glass else "Pour here next"
		"serving":
			if _glass == null:
				return "Choose a glass on the left"
			return "Take the drink" if drink.volume() > 0.05 else ("Pour here next" if not into_glass else "Pouring here")
		"tin":
			return "Hold to shake"
		"spoon":
			return "Hold to stir"
		"strainer":
			return "Strain into the glass"
		"ice":
			return "Ice for the " + where
		"garnish":
			return "Put on the glass"
	return item.action


## Does what a click on something does. Pouring, shaking and stirring go on
## for as long as the button is held.
func press(id: String) -> void:
	var item := find(id)
	if item.holds:
		if item.kind == "tin" and mixing.volume() < 0.05:
			Captions.say(self, "There is nothing to shake yet.")
			return
		if item.kind == "spoon" and _target().volume() < 0.05:
			Captions.say(self, "There is nothing to stir yet.")
			return
		_busy = item
		_worked = 0.0
		_ticked = 0
		return
	match item.kind:
		"glass":
			_choose(id)
		"mixing":
			into_glass = false
			sound("hotel_clink", MIXING_AT, -20.0, 0.8)
		"serving":
			if _glass != null and drink.volume() > 0.05:
				_take()
				return
			into_glass = _glass != null
		"strainer":
			strain()
		"ice":
			_add_ice()
		"garnish":
			_garnish(id)
		"pail":
			mixing.clear()
			drink.clear()
			into_glass = false
			sound("splat", Vector3(0.3, TOP, 0.265), -14.0, 0.7)
			_refresh()
	_write()
	_label()


func _target() -> HotelDrink:
	return drink if into_glass and _glass != null else mixing


func _choose(id: String) -> void:
	if drink.volume() > 0.05:
		Captions.say(self, "There is a drink waiting. Take it, or start over.")
		return
	if _glass != null:
		_glass.queue_free()
	_glass = HotelGlass.new(id)
	add_child(_glass)
	_glass.position = GLASS_AT
	drink.glass = id
	sound("hotel_clink", GLASS_AT, -12.0, randf_range(0.95, 1.1))
	_refresh()


func _add_ice() -> void:
	sound("ice_drop", MIXING_AT, -8.0, randf_range(0.9, 1.1))
	if into_glass and _glass != null:
		drink.ice = mini(drink.ice + 1, 3)
	else:
		mixing.ice = mini(mixing.ice + 1, 3)
	_refresh()


func _garnish(id: String) -> void:
	if _glass == null:
		Captions.say(self, "It needs a glass to sit on.")
		return
	if drink.garnish.has(id):
		drink.garnish.erase(id)
	else:
		if drink.garnish.size() >= 2:
			drink.garnish.remove_at(0)
		drink.garnish.append(id)
	sound("click", GLASS_AT, -22.0, 0.8)
	_refresh()


func strain() -> void:
	if _glass == null:
		Captions.say(self, "It needs a glass first.")
		return
	if mixing.volume() < 0.05:
		return
	mixing.pour_into(drink)
	var full: float = HotelDrink.data().glasses[drink.glass].ounces
	var spilled := drink.volume() / full
	if spilled > 1.0: # The rest stays behind.
		for part: String in drink.parts:
			drink.parts[part] /= spilled
	into_glass = true
	sound("ice_drop", GLASS_AT, -16.0, 0.7)
	_pouring.play()
	var tween := create_tween()
	var color := drink.color()
	tween.tween_method(func(amount: float) -> void:
		if _glass != null:
			_glass.fill(amount, color, 0.0), _glass.level, drink.volume() / full, 0.9)
	tween.tween_callback(func() -> void:
		_pouring.stop()
		_refresh())
	_show_mixing()


func _take() -> void:
	var player := _station.player
	var served := HotelDrink.new()
	for part: String in drink.parts:
		served.parts[part] = drink.parts[part]
	served.method = drink.method
	served.chilled = drink.chilled
	served.glass = drink.glass
	served.ice = drink.ice
	served.garnish = drink.garnish.duplicate()
	drink.clear()
	drink.glass = ""
	_glass.queue_free()
	_glass = null
	into_glass = false
	_write()
	_station.leave()
	HotelGlass.serve(player, served)


func _process(delta: float) -> void:
	if _busy == null:
		return
	var held := _mouse_down or _station.is_held()
	_reach = move_toward(_reach, 1.0 if held else 0.0, delta * 5.0)
	match _busy.kind:
		"bottle":
			_pour(delta, held)
		"soda":
			_squirt(delta, held)
		"tin":
			_shake(delta, held)
		"spoon":
			_stir(delta, held)
	if not held and _reach <= 0.0:
		_put_back()


func _put_back() -> void:
	if _busy != null:
		_busy.node.transform = _busy.home
	_busy = null
	_reach = 0.0
	_stream.hide()
	for speaker: AudioStreamPlayer3D in [_pouring, _shaking, _fizzing]:
		speaker.stop()
	_mixing_glass.position = MIXING_AT
	_refresh()


func _mouth_of_target() -> Vector3:
	return (GLASS_AT if _target() == drink else MIXING_AT) + Vector3(0, (_glass if _target() == drink else _mixing_glass).height(), 0)


func _pour(delta: float, held: bool) -> void:
	var tall: float = _busy.node.get_meta(&"mouth")
	var over := _mouth_of_target() + Vector3(0.004, 0.05, 0)
	var tilt := Basis(Vector3.BACK, deg_to_rad(112.0))
	var there := Transform3D(tilt, over - tilt.y * tall)
	var smooth := smoothstep(0.0, 1.0, _reach)
	var between := _busy.home.interpolate_with(there, smooth)
	between.origin.z += sin(smooth * PI) * 0.12 # Out and around the others.
	_busy.node.transform = between
	_flow(_busy.id, delta, held and _reach >= 1.0, over)


func _squirt(delta: float, held: bool) -> void:
	var over := _mouth_of_target() + Vector3(0, 0.03, 0)
	var there := Transform3D(Basis(Vector3.BACK, -0.5), over - Basis(Vector3.BACK, -0.5) * Vector3(0.09, 0.22, 0))
	_busy.node.transform = _busy.home.interpolate_with(there, smoothstep(0.0, 1.0, _reach))
	_flow("soda", delta, held and _reach >= 1.0, over)


func _flow(id: String, delta: float, runs: bool, from: Vector3) -> void:
	var into := _target()
	var full: float = MIXING_FULL if into == mixing else float(HotelDrink.data().glasses[drink.glass].ounces)
	var glass := _mixing_glass if into == mixing else _glass
	var facts := HotelDrink.liquid(id)
	var speaker := _fizzing if id == "soda" else _pouring
	runs = runs and into.volume() < full
	if runs != speaker.playing:
		if runs:
			speaker.play()
		else:
			speaker.stop()
	_stream.visible = runs
	if not runs:
		return
	if facts.kind == "dash": # Bitters come out in drops.
		_worked += delta
		_stream.visible = fmod(_worked, 0.45) < 0.1
		if int(_worked / 0.45) + 1 > _ticked:
			_ticked += 1
			into.add(id, HotelDrink.DASH)
			sound("click", from, -20.0, 1.8)
	else:
		var ounces := minf(delta * POUR * (1.6 if id in ["soda", "brut"] else 1.0), full - into.volume())
		into.add(id, ounces)
		_worked += ounces
		if int(_worked * 2.0) > _ticked: # A tick for each half ounce, like a jigger.
			_ticked = int(_worked * 2.0)
			sound("hotel_clink", from, -24.0, 1.5)
	glass.fill(into.volume() / full, into.color(), 0.005 if into.has_fizz() else 0.0)
	var bottom := glass.position.y + glass.surface
	_stream.position = Vector3(from.x - 0.004, (from.y + bottom) / 2.0, from.z)
	_stream.scale = Vector3(1, from.y - bottom, 1)
	_stream.material_override = Blocks.material(String(facts.color) + " r0.1 g0.3")
	_write()


func _shake(delta: float, held: bool) -> void:
	# The tin goes over the mixing glass and both are shaken together.
	var clock := Time.get_ticks_msec() / 1000.0
	var jolt := Vector3(sin(clock * 11.0) * 0.012, absf(sin(clock * 22.0)) * 0.075, sin(clock * 22.0) * 0.03) if _reach >= 1.0 else Vector3.ZERO
	var lift := Vector3(0, 0.1, 0.04) * _reach + jolt
	_mixing_glass.position = MIXING_AT + lift
	var over := MIXING_AT + lift + Vector3(0, 0.125, 0)
	_busy.node.position = _busy.home.origin.lerp(over, smoothstep(0.0, 1.0, _reach)) + Vector3(0, sin(_reach * PI) * 0.12, 0)
	var going := held and _reach >= 1.0
	if going != _shaking.playing:
		if going:
			_shaking.play()
		else:
			_shaking.stop()
	if not going:
		return
	_worked += delta
	if _worked > SHAKE_SECONDS and _ticked == 0:
		_ticked = 1
		mixing.method = "shaken"
		_chill(mixing)
		_show_mixing()
		_write()


func _stir(delta: float, held: bool) -> void:
	var into := _target()
	var home := GLASS_AT if into == drink else MIXING_AT
	var clock := Time.get_ticks_msec() / 1000.0 * 7.0
	var there := Transform3D(Basis.from_euler(Vector3(cos(clock) * 0.12, 0, sin(clock) * 0.12)), home + Vector3(sin(clock) * 0.014, 0.02, cos(clock) * 0.014))
	_busy.node.transform = _busy.home.interpolate_with(there, smoothstep(0.0, 1.0, _reach))
	if not held or _reach < 1.0:
		return
	_worked += delta
	if int(_worked * 2.2) > _ticked:
		_ticked = int(_worked * 2.2)
		sound("hotel_clink", home, -22.0, randf_range(1.1, 1.3))
	if _worked > SHAKE_SECONDS and into.method != "stirred" and into.method != "shaken":
		into.method = "stirred"
		_chill(into)
		_write()


func _chill(what: HotelDrink) -> void:
	what.chilled = what.ice > 0
	if what.ice == 0:
		Captions.say(self, "It would have liked some ice.")


func _refresh() -> void:
	_show_mixing()
	if _glass != null:
		var full: float = HotelDrink.data().glasses[drink.glass].ounces
		_glass.set_ice(drink.ice)
		_glass.fill(drink.volume() / full, drink.color(), 0.004 if drink.has_fizz() else 0.0)
		_glass.set_garnish(drink.garnish)
	_write()
	_label()


func _show_mixing() -> void:
	_mixing_glass.set_ice(mixing.ice)
	_mixing_glass.fill(mixing.volume() / MIXING_FULL, mixing.color())


## Lists on the slate what has gone in so far.
func _write() -> void:
	var lines := PackedStringArray()
	for each: Array in [["Mixing glass", mixing], ["In the glass", drink]]:
		var what: HotelDrink = each[1]
		if what.volume() < 0.02 and what.ice == 0 and what.garnish.is_empty():
			continue
		lines.append(String(each[0]) + (", " + what.method if not what.method.is_empty() else "") + ":")
		for id: String in what.parts:
			lines.append("  %s %s" % [HotelDrink.measure(id, what.parts[id]), String(HotelDrink.liquid(id).name)])
		if what.ice > 0:
			lines.append("  ice")
		for id: String in what.garnish:
			lines.append("  " + String(HotelDrink.data().garnishes[id]).to_lower())
	_slate.text = "\n".join(lines) if not lines.is_empty() else "Tonight:\nwhatever you like"
