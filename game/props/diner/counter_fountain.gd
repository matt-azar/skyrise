class_name DinerCounterFountain
extends Prop
## The soda fountain. Pick a glass, pump syrup, draw soda, dip ice cream, spin a shake.
##
## The bar's top is at y 0, and whoever works here stands at +Z. Everything on it is a
## "thing" with an id, chosen by pointing or with the keys. DinerCounterRecipes says what comes out.

const WORK := Vector3(0, 0.02, 0.22)
const CAN_REST := Vector3(-0.17, 0.014, 0.27)
const NOZZLE := 0.302 # How high soda leaves the arm.
const SPINDLE := Vector3(0.47, 0.044, -0.36)
const RIGHT := 0.012 # How far off its middle a can may sit on the mixer.
const SODA := 0.3 # Shares of a glass in a second.
const MILK := 0.28
const PUMPS: Array[String] = ["cola", "cherry", "root_beer", "chocolate", "strawberry", "vanilla"]
const GLASSES: Dictionary[String, String] = {"bell": "Bell glass", "tall": "Tall glass", "tulip": "Sundae dish", "boat": "Banana boat", "can": "Mixing can"}
const HINT := "Point and click, hold to pour     Q  Pour it out     Click the glass to take it"

var station_view: PropStation
## What went into the glass on the work mat, or empty if there is no glass.
var contents: Dictionary = {}

var _things: Array[Dictionary] = [] # id, title, node, home, tall
var _chosen := 0
var _glass: DinerCounterGlass
var _can: DinerCounterGlass # Standing aside, full of a shake, until a glass is picked.
var _can_log: Dictionary = {}
var _busy := false
var _pouring := ""
var _mouse := false
var _ring: MeshInstance3D
var _tag: Label3D
var _stream: MeshInstance3D
var _flow: AudioStreamPlayer3D
var _motor: AudioStreamPlayer3D
var _lever: Node3D
var _card: Node3D
var _card_words: Label3D
var _page := 0
var _mixing := "" # "", "aim" while the can is being set on its spindle, or "spin".
var _clock := 0.0
var _said := false


func _ready() -> void:
	_lay_out()
	_ring = part(Shapes.lathe(PackedVector2Array([Vector2(0.056, 0), Vector2(0.05, 0.002), Vector2(0.046, 0)]), Blocks.material("#ffd07a g1.2"), 28), Vector3.ZERO)
	_tag = words("", 0.022, Vector3.ZERO, Color("fff3d6"), "sign")
	_tag.outline_size = 18
	_tag.outline_modulate = Color("17191d")
	_tag.no_depth_test = true
	_tag.render_priority = 10
	_tag.outline_render_priority = 9
	_stream = cylinder(0.005, 1.0, Vector3.ZERO, "#dfeceb r0.05")
	_flow = loop("loop_diner_counter_soda", WORK, -8.0, 9.0)
	_motor = loop("loop_diner_counter_mixer", SPINDLE, -9.0, 14.0)
	station_view = station("Work the soda fountain", HINT, Vector3(2.0, 0.42, 0.7), Vector3(0, 0.2, 0.0), Vector3(0.02, 0.72, 1.02), Vector3(0.02, 0.12, -0.03))
	station_view.wants_mouse = true
	station_view.field_of_view = 57.0
	station_view.began.connect(_start)
	station_view.finished.connect(_stop)
	station_view.pressed.connect(_on_pressed)
	for node: Node3D in [_ring, _tag, _stream]:
		node.hide()
	set_process(false)
	Blocks.light_from_probes(self)


func _lay_out() -> void:
	for i: int in PUMPS.size():
		var pump := pivot(Vector3(-0.6 + (i - 2.5) * 0.125, 0.15, -0.02))
		var color := "#%s r0.25" % Color(String(DinerCounterRecipes.SYRUPS[PUMPS[i]].color)).lightened(0.12).to_html(false)
		part(DinerCounterMesh.once("pump " + color, func(mesh: DinerCounterMesh) -> void:
			mesh.lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.004), Vector2(0.032, 0.01), Vector2(0.012, 0.016), Vector2(0.0055, 0.018), Vector2(0.0055, 0.06), Vector2(0, 0.06)], Vector3.ZERO, "chrome", Vector3.ZERO, 20)
			mesh.lathe([Vector2(0, 0), Vector2(0.016, 0.0), Vector2(0.02, 0.006), Vector2(0.018, 0.015), Vector2(0, 0.019)], Vector3(0, 0.058, 0), color, Vector3.ZERO, 18)
			mesh.tube([Vector3(0, 0.05, 0), Vector3(0, 0.052, 0.03), Vector3(0, 0.046, 0.055), Vector3(0, 0.03, 0.06)], 0.0045, "chrome", 7)), Vector3.ZERO, pump)
		var plate := words(String(DinerCounterRecipes.SYRUPS[PUMPS[i]].title).to_upper(), 0.0145, pump.position + Vector3(0, -0.072, 0.0865), Color("17191d"), "round")
		plate.visibility_range_end = 5.0
		_add_thing(PUMPS[i], String(DinerCounterRecipes.SYRUPS[PUMPS[i]].title) + " syrup", pump, 0.08)
	var at := 0
	for kind: String in GLASSES:
		var glass := DinerCounterGlass.make({"glass": kind})
		glass.position = Vector3(-0.6 + (at - 2) * 0.158, 0.217, -0.22)
		add_child(glass)
		at += 1
		_add_thing(kind, GLASSES[kind], glass, DinerCounterGlass.height_of(kind))
	_lever = pivot(Vector3(0, 0.468, -0.03))
	part(DinerCounterMesh.once("draft lever", func(mesh: DinerCounterMesh) -> void:
		mesh.tube([Vector3.ZERO, Vector3(0, 0.05, 0.02), Vector3(0, 0.075, 0.05)], 0.006, "chrome", 8)
		mesh.ball(Vector3(0.036, 0.036, 0.036), Vector3(0, 0.085, 0.06), "#c4202b r0.2", Vector3.ZERO, 16)), Vector3.ZERO, _lever)
	_add_thing("soda", "Soda", _lever, 0.09)
	_add_thing("milk", "Milk", _made("milk", Vector3(-0.42, 0.012, 0.2), _build_milk), 0.21)
	_add_thing("ice", "Ice", _made("ice", Vector3(-0.58, 0.012, 0.19), _build_ice), 0.1)
	_add_thing("straw", "Straw", _made("straw jar small", Vector3(-0.73, 0.012, 0.19), _build_straws), 0.19)
	_card = _made("recipe card", Vector3(-0.92, 0.012, 0.16), _build_card)
	_card_words = words("", 0.0165, Vector3(0, 0.125, 0.005), Color("2a2320"), "sign", _card)
	_card.rotation = Vector3(-0.2, 0.42, 0)
	_add_thing("card", "Next recipe", _card, 0.19)
	for i: int in 3:
		var flavor: String = DinerCounterGlass.FLAVORS.keys()[i]
		var well := pivot(Vector3(0.31 + 0.18 * i, 0.108, -0.09))
		_add_thing("dip_" + flavor, flavor.capitalize() + " ice cream", well, 0.02)
	_add_thing("mixer", "Mixer", pivot(Vector3(0.62, 0.36, -0.3)), 0.14)
	_add_thing("cream", "Whipped cream", _made("cream siphon", Vector3(0.3, 0.012, 0.2), _build_siphon), 0.2)
	_add_thing("cherries", "Cherry", _made("cherry jar", Vector3(0.44, 0.012, 0.2), _build_cherries), 0.08)
	_add_thing("nuts", "Nuts", _made("nut dish", Vector3(0.57, 0.012, 0.2), _build_nuts), 0.05)
	_add_thing("fudge", "Hot fudge", _made("fudge pot", Vector3(0.72, 0.012, 0.19), _build_fudge), 0.12)
	_add_thing("banana", "Banana", _made("banana bowl", Vector3(0.89, 0.012, 0.17), _build_bananas), 0.09)
	_turn_card(0)


func _made(id: String, at: Vector3, build: Callable) -> Node3D:
	var node := pivot(at)
	part(DinerCounterMesh.once(id, build), Vector3.ZERO, node)
	return node


func _add_thing(id: String, title: String, node: Node3D, tall: float) -> void:
	_things.append({"id": id, "title": title, "node": node, "home": node.transform, "tall": tall})


# What stands on the bar ------------------------------------------------------

static func _build_milk(mesh: DinerCounterMesh) -> void:
	mesh.lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.038, 0.003), Vector2(0.038, 0.105), Vector2(0.03, 0.135), Vector2(0.019, 0.155), Vector2(0.018, 0.185), Vector2(0.021, 0.188), Vector2(0.021, 0.198), Vector2(0, 0.199)], Vector3.ZERO, "#fbf7ec r0.12", Vector3.ZERO, 22)
	mesh.lathe([Vector2(0.0383, 0.055), Vector2(0.0385, 0.058), Vector2(0.0385, 0.085), Vector2(0.0383, 0.088)], Vector3.ZERO, "#2f9c95 r0.3", Vector3.ZERO, 22)
	mesh.lathe([Vector2(0.0215, 0.19), Vector2(0.0222, 0.2), Vector2(0, 0.2025)], Vector3.ZERO, "#c4202b r0.4", Vector3.ZERO, 18)


static func _build_ice(mesh: DinerCounterMesh) -> void:
	mesh.lathe([Vector2(0, 0), Vector2(0.052, 0), Vector2(0.056, 0.006), Vector2(0.066, 0.078), Vector2(0.069, 0.082), Vector2(0.066, 0.086), Vector2(0.06, 0.076), Vector2(0, 0.05)], Vector3.ZERO, "chrome", Vector3.ZERO, 26)
	for i: int in 16:
		var out := 0.046 * sqrt((i + 0.5) / 16.0)
		mesh.box(Vector3.ONE * 0.021, Vector3(sin(i * 2.4) * out, 0.074 + 0.01 * (i % 2), cos(i * 2.4) * out), "#dcecf0 r0.08", Vector3(i * 37, i * 61, i * 23))
	mesh.tube([Vector3(0.0, 0.085, 0.0), Vector3(0.04, 0.115, 0.03), Vector3(0.075, 0.14, 0.055)], 0.006, "chrome", 8)


static func _build_straws(mesh: DinerCounterMesh) -> void:
	mesh.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.032, 0.003), Vector2(0.034, 0.09), Vector2(0.0325, 0.09), Vector2(0.03, 0.006), Vector2(0, 0.005)], Vector3.ZERO, "glass", Vector3.ZERO, 18)
	for i: int in 9:
		var angle := i * 2.4
		var lean := Vector3(sin(angle), 0, cos(angle))
		mesh.straw(lean * 0.013 + Vector3(0, 0.006, 0), lean * (0.024 + 0.002 * (i % 3)) + Vector3(0, 0.185, 0), Color("c4202b") if i % 2 else Color("2f9c95"), 16)


static func _build_card(mesh: DinerCounterMesh) -> void:
	mesh.rounded(Vector3(0.17, 0.02, 0.06), 0.006, Vector3(0, 0.01, -0.005), "chrome")
	mesh.rounded(Vector3(0.155, 0.17, 0.005), 0.002, Vector3(0, 0.1, 0), "#f3ead3 r0.7")
	mesh.box(Vector3(0.14, 0.003, 0.0006), Vector3(0, 0.146, 0.003), "#c4202b r0.6")


static func _build_siphon(mesh: DinerCounterMesh) -> void:
	mesh.lathe([Vector2(0, 0), Vector2(0.033, 0), Vector2(0.035, 0.004), Vector2(0.035, 0.11), Vector2(0.028, 0.135), Vector2(0.016, 0.145), Vector2(0.016, 0.165), Vector2(0, 0.166)], Vector3.ZERO, "chrome", Vector3.ZERO, 24)
	mesh.lathe([Vector2(0.0352, 0.05), Vector2(0.0357, 0.052), Vector2(0.0357, 0.085), Vector2(0.0352, 0.087)], Vector3.ZERO, "#c4202b r0.3", Vector3.ZERO, 24)
	mesh.tube([Vector3(0, 0.158, 0), Vector3(-0.02, 0.17, 0), Vector3(-0.045, 0.168, 0), Vector3(-0.052, 0.15, 0)], 0.0055, "chrome", 8)
	mesh.tube([Vector3(0.0, 0.172, 0), Vector3(0.03, 0.178, 0), Vector3(0.05, 0.155, 0)], 0.004, "chrome", 6)


static func _build_cherries(mesh: DinerCounterMesh) -> void:
	mesh.lathe([Vector2(0, 0.002), Vector2(0.034, 0.002), Vector2(0.0345, 0.045), Vector2(0, 0.046)], Vector3.ZERO, "#7d0a16 r0.1", Vector3.ZERO, 20)
	mesh.lathe([Vector2(0.036, 0), Vector2(0.038, 0.003), Vector2(0.038, 0.062), Vector2(0.04, 0.066)], Vector3.ZERO, "glass", Vector3.ZERO, 20)
	for i: int in 9:
		var out := 0.025 * sqrt((i + 0.3) / 9.0)
		mesh.cherry(Vector3(sin(i * 2.4) * out, 0.047 + 0.004 * (i % 2), cos(i * 2.4) * out), 0.009, i % 2 == 0)


static func _build_nuts(mesh: DinerCounterMesh) -> void:
	mesh.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.034, 0.004), Vector2(0.048, 0.03), Vector2(0.05, 0.036), Vector2(0.047, 0.036), Vector2(0.032, 0.01), Vector2(0, 0.009)], Vector3.ZERO, "#2f9c95 r0.15", Vector3.ZERO, 24)
	mesh.ball(Vector3(0.082, 0.024, 0.082), Vector3(0, 0.025, 0), "#94602c r0.9", Vector3.ZERO, 14)
	for i: int in 44:
		var out := 0.038 * sqrt((i + 0.5) / 44.0)
		mesh.box(Vector3(0.007, 0.0035, 0.005), Vector3(sin(i * 2.4) * out, 0.0375 - out * out * 5.5, cos(i * 2.4) * out), "#b98046 r0.8" if i % 3 else "#c99a5e r0.8", Vector3(i * 41, i * 67, i * 23))


static func _build_fudge(mesh: DinerCounterMesh) -> void:
	mesh.lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.063, 0.004), Vector2(0.063, 0.02), Vector2(0.052, 0.024), Vector2(0.054, 0.08), Vector2(0.057, 0.084), Vector2(0.052, 0.086), Vector2(0.049, 0.07), Vector2(0, 0.07)], Vector3.ZERO, "chrome", Vector3.ZERO, 26)
	mesh.lathe([Vector2(0.049, 0.0705), Vector2(0.03, 0.073), Vector2(0, 0.0735)], Vector3.ZERO, "#2a1006 r0.1", Vector3.ZERO, 22)
	mesh.tube([Vector3(0.01, 0.07, 0), Vector3(0.03, 0.11, -0.01), Vector3(0.05, 0.15, -0.02), Vector3(0.062, 0.15, -0.025)], 0.0045, "chrome", 7)
	mesh.ball(Vector3(0.012, 0.012, 0.008), Vector3(0, 0.012, 0.064), "#ff7a30 r0.4 g2", Vector3.ZERO, 8)


static func _build_bananas(mesh: DinerCounterMesh) -> void:
	mesh.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.05, 0.005), Vector2(0.085, 0.04), Vector2(0.088, 0.047), Vector2(0.084, 0.047), Vector2(0.046, 0.012), Vector2(0, 0.01)], Vector3.ZERO, "#f4eddb r0.15", Vector3.ZERO, 28)
	for i: int in 4:
		var turn := Basis(Vector3.UP, 0.2 + i * 0.09)
		mesh.skin(8, 12, func(u: float, v: float) -> Vector3:
			var bend := (v - 0.5) * 1.9
			var fat := 0.016 * pow(maxf(1.0 - pow(absf(v - 0.48) * 2.0, 5.0), 0.0), 0.5) + (0.004 if v > 0.9 else 0.0015)
			var center := Vector3(sin(bend) * 0.08, 0.03 + (1.0 - cos(bend)) * 0.08, -0.036 + i * 0.024)
			var up := Vector3(-sin(bend), cos(bend), 0)
			return center + up * cos(u * TAU) * fat + Vector3(0, 0, sin(u * TAU) * fat),
			func(u: float, v: float) -> Color: return Color("5f4a20") if v > 0.95 or v < 0.03 else Color("eec22e").darkened(0.1 * absf(cos(u * TAU * 2.5))) if sin(v * 40.0 + i) * sin(u * 30.0) < 0.9 else Color("8a6424"),
			"r0.45", Transform3D(turn, Vector3.ZERO))


# Playing ----------------------------------------------------------------------

func _start() -> void:
	_mouse = false
	set_process(true)
	_ring.show()
	_tag.show()
	station_view.say_hint(HINT + _wanted())
	choose("bell")


func _wanted() -> String:
	var diner := Diner.of(self)
	if diner == null:
		return ""
	var ids: Array[String] = []
	for order: Dictionary in diner.orders():
		for id: String in order.items:
			if String(Diner.item(id).get("from", "")) == "fountain" and not id in ids:
				ids.append(id)
	if ids.is_empty():
		return ""
	return "\nWanted: " + ", ".join(ids.map(func(id: String) -> String: return String(Diner.item(id).title)))


func _stop() -> void:
	set_process(false)
	for node: Node3D in [_ring, _tag, _stream]:
		node.hide()
	_flow.stop()
	_motor.stop()
	_pouring = ""
	_mixing = ""
	_busy = false
	_lever.rotation.x = 0.0


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point_at((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_mouse = event.is_pressed()
		if _mouse:
			_point_at((event as InputEventMouseButton).position)
			act()
	elif event.is_action_pressed(&"fire"):
		act()
	elif event.is_action_pressed(&"extra"):
		if not _busy and _mixing.is_empty() and _glass != null:
			sound("diner_counter_dump", WORK, -8.0)
			_clear()
	else:
		var way := Vector2(int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left")), int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward")))
		if way != Vector2.ZERO and _mixing.is_empty() and not _busy:
			_step(way)


## Goes to the nearest thing that way, as it looks from above.
func _step(way: Vector2) -> void:
	var from := _spot(_chosen)
	var best := -1
	var nearest := INF
	for i: int in _things.size() + 1:
		if i == _chosen or (i == _things.size() and _glass == null):
			continue
		var there := _spot(i) - from
		var ahead := there.dot(way)
		if ahead < 0.03:
			continue
		var cost := ahead + absf(there.dot(way.orthogonal())) * 2.5
		if cost < nearest:
			nearest = cost
			best = i
	if best >= 0:
		_choose(best)


func _spot(i: int) -> Vector2:
	var at := WORK if i == _things.size() else (_things[i].home as Transform3D).origin
	return Vector2(at.x, at.z * 1.6 - at.y * 0.8)


func _point_at(at: Vector2) -> void:
	if _busy or not _pouring.is_empty() or not _mixing.is_empty():
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var best := -1
	var nearest := get_viewport().get_visible_rect().size.y * 0.1
	for i: int in _things.size() + (1 if _glass != null else 0):
		var foot := to_global(WORK if i == _things.size() else (_things[i].home as Transform3D).origin)
		var tall := DinerCounterGlass.height_of(String(contents.glass)) if i == _things.size() else float(_things[i].tall)
		var away := at.distance_to(Geometry2D.get_closest_point_to_segment(at, camera.unproject_position(foot), camera.unproject_position(foot + global_basis.y * tall)))
		if away < nearest:
			nearest = away
			best = i
	if best >= 0 and best != _chosen:
		_choose(best)


## Chooses a thing by its id, as the mouse or the keys would. "glass" is the one being filled.
func choose(id: String) -> void:
	if id == "glass" and _glass != null:
		_choose(_things.size())
	for i: int in _things.size():
		if _things[i].id == id:
			_choose(i)


func _choose(i: int) -> void:
	if i != _chosen:
		sound("diner_counter_click", Vector3.ZERO, -26.0, 1.6)
	_chosen = i
	_describe()


func _describe() -> void:
	var on_glass := _chosen >= _things.size()
	if on_glass and _glass == null:
		_chosen = 0
		on_glass = false
	var at := WORK if on_glass else (_things[_chosen].home as Transform3D).origin
	var tall := DinerCounterGlass.height_of(String(contents.glass)) if on_glass else float(_things[_chosen].tall)
	_ring.position = at + Vector3(0, 0.002, 0)
	_tag.position = at + Vector3(0, tall + 0.035, 0.03)
	_tag.text = "Take it" if on_glass else String(_things[_chosen].title)


## Does what the chosen thing is for.
func act() -> void:
	if _mixing == "aim":
		_seat_can()
		return
	if _mixing == "spin":
		_stop_mixer()
		return
	if _busy:
		return
	if _chosen >= _things.size():
		_finish_glass()
		return
	var id := String(_things[_chosen].id)
	if id == "card":
		_turn_card(_page + 1)
		return
	if GLASSES.has(id):
		_set_out(id)
		return
	if _glass == null:
		Captions.say(self, "Pick a glass first.", 2.0)
		return
	if id in PUMPS:
		_pump(id)
	elif id == "soda" or id == "milk":
		_pouring = id
		if id == "soda":
			create_tween().tween_property(_lever, "rotation:x", 0.5, 0.1)
	elif id.begins_with("dip_"):
		_dip(id.trim_prefix("dip_"))
	elif id == "mixer":
		_to_mixer()
	else:
		_garnish(id)


func _set_out(kind: String) -> void:
	if _glass != null and not DinerCounterRecipes.is_empty(contents):
		Captions.say(self, "Take that one first, or pour it out with Q.", 3.0)
		return
	_clear()
	contents = DinerCounterRecipes.empty_log(kind)
	_glass = DinerCounterGlass.make(DinerCounterRecipes.look(contents))
	_glass.position = WORK
	add_child(_glass)
	Blocks.light_from_probes(_glass)
	sound("diner_counter_set", WORK, -10.0, 1.2)
	if _can != null and kind != "can":
		_pour_can()
	_describe()


func _clear() -> void:
	if _glass != null:
		_glass.queue_free()
		_glass = null
	contents = {}
	_describe()


func _refresh() -> void:
	_glass.made = DinerCounterRecipes.look(contents)
	_glass.refresh()


func _room_left() -> float:
	return 1.0 - DinerCounterRecipes.filled(contents) - float(contents.foam)


func _is_dish() -> bool:
	return contents.glass in ["tulip", "boat"]


func _pump(id: String) -> void:
	if not _is_dish() and _room_left() < DinerCounterRecipes.PUMP:
		Captions.say(self, "It is full.", 2.0)
		return
	_busy = true
	var pump := _thing(id)
	var home: Vector3 = (pump.home as Transform3D).origin
	var under := Vector3(home.x, 0.016, home.z + 0.13)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_glass, "position", under, 0.18)
	tween.tween_callback(sound.bind("diner_counter_pump", home, -8.0, randf_range(0.94, 1.06)))
	tween.tween_property(pump.node, "position:y", home.y - 0.034, 0.14)
	tween.tween_callback(func() -> void:
		if _is_dish():
			var before := String(contents.sauce)
			contents.sauce = id if before.is_empty() or before == id else "all"
			if not DinerCounterGlass.SAUCES.has(id):
				contents.sauce = "chocolate" if before.is_empty() else before
			if contents.glass == "tulip" and contents.sauce == "all":
				contents.sauce = id if DinerCounterGlass.SAUCES.has(id) else before
		contents.syrup[id] = int((contents.syrup as Dictionary).get(id, 0)) + (0 if _is_dish() else 1)
		if _is_dish():
			(contents.syrup as Dictionary).erase(id)
		_refresh()
		_show_stream(home.y - 0.004, under, Color(String(DinerCounterRecipes.SYRUPS[id].color)), 0.6))
	tween.tween_property(pump.node, "position:y", home.y, 0.2)
	tween.tween_callback(_stream.hide)
	tween.tween_property(_glass, "position", WORK, 0.18)
	tween.tween_callback(func() -> void: _busy = false)


func _show_stream(from: float, over: Vector3, color: Color, thick := 1.0) -> void:
	var low := over.y + _glass.level()
	_stream.visible = from > low + 0.004
	_stream.position = Vector3(over.x, (from + low) / 2.0, over.z)
	_stream.scale = Vector3(thick, maxf(from - low, 0.001), thick)
	_stream.material_override = Blocks.material("#%s r0.1" % color.to_html(false))


func _dip(flavor: String) -> void:
	if _is_dish() and (contents.scoops as Array).size() >= 3 or not _is_dish() and (contents.scoops as Array).size() >= (3 if contents.glass == "can" else 2):
		Captions.say(self, "No room for another.", 2.0)
		return
	var ball_mesh := DinerCounterMesh.once("flying " + flavor, func(mesh: DinerCounterMesh) -> void:
		mesh.scoop(0.027, Vector3(0, -0.02, 0), Color(DinerCounterGlass.FLAVORS[flavor]))
		mesh.lathe([Vector2(0, -0.026), Vector2(0.02, -0.018), Vector2(0.029, 0.0)], Vector3.ZERO, "chrome", Vector3.ZERO, 16)
		mesh.tube([Vector3(0.026, -0.004, 0), Vector3(0.07, 0.02, 0.01), Vector3(0.14, 0.06, 0.03)], 0.006, "chrome", 7))
	sound("diner_counter_dip", _thing("dip_" + flavor).home.origin, -8.0)
	_fly(ball_mesh, (_thing("dip_" + flavor).home as Transform3D).origin + Vector3(0, 0.02, 0), func() -> void:
		(contents.scoops as Array).append(flavor)
		if contents.soda > 0.2 and contents.glass != "can": # Ice cream makes a soda climb.
			contents.foam = minf(float(contents.foam) + 0.1, 1.02 - DinerCounterRecipes.filled(contents))
		sound("diner_counter_plop", WORK, -10.0))


## Carries something from where it stands to the glass, then does `then`.
func _fly(mesh: Mesh, from: Vector3, then: Callable) -> void:
	_busy = true
	var flying := part(mesh, from)
	var to := WORK + Vector3(0, DinerCounterGlass.height_of(String(contents.glass)) + 0.03, 0)
	var tween := create_tween()
	tween.tween_method(func(share: float) -> void: flying.position = from.lerp(to, share) + Vector3(0, sin(share * PI) * 0.09, 0), 0.0, 1.0, 0.36).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		flying.queue_free()
		then.call()
		_refresh()
		_busy = false)


func _garnish(id: String) -> void:
	if contents.glass == "can" and id not in ["ice"]:
		Captions.say(self, "That goes on last, in the glass.", 2.5)
		return
	var from := (_thing(id).home as Transform3D).origin + Vector3(0, 0.05, 0)
	match id:
		"ice":
			if int(contents.ice) >= 4 or _room_left() < 0.05 or _is_dish():
				Captions.say(self, "That is plenty of ice." if not _is_dish() else "It is cold enough.", 2.0)
				return
			_fly(DinerCounterMesh.once("flying ice", func(mesh: DinerCounterMesh) -> void: mesh.rounded(Vector3.ONE * 0.022, 0.004, Vector3.ZERO, "#dcecf0 r0.08", Vector3(20, 30, 10))), from, func() -> void:
				contents.ice = int(contents.ice) + 1
				sound("diner_counter_ice", WORK, -8.0, randf_range(0.92, 1.1)))
		"cherries":
			if int(contents.cherry) >= 3:
				Captions.say(self, "Three is a crowd.", 2.0)
				return
			_fly(DinerCounterMesh.once("flying cherry", func(mesh: DinerCounterMesh) -> void: mesh.cherry(Vector3.ZERO)), from, func() -> void:
				contents.cherry = int(contents.cherry) + 1
				sound("diner_counter_plop", WORK, -16.0, 1.6))
		"straw":
			_fly(DinerCounterMesh.once("flying straw", func(mesh: DinerCounterMesh) -> void: mesh.straw(Vector3.ZERO, Vector3(0.01, 0.18, 0))), from, func() -> void:
				contents.straw = not _is_dish()
				sound("diner_counter_click", WORK, -16.0, 1.4))
		"banana":
			if contents.glass != "boat":
				Captions.say(self, "It wants a boat.", 2.0)
				return
			_fly(DinerCounterMesh.once("flying banana", func(mesh: DinerCounterMesh) -> void: mesh.tube([Vector3(-0.08, 0.03, 0), Vector3(-0.045, 0.008, 0), Vector3(0, 0, 0), Vector3(0.045, 0.008, 0), Vector3(0.08, 0.03, 0)], 0.013, "#f3e2ae r0.5", 10)), from, func() -> void:
				contents.banana = true
				sound("diner_counter_plop", WORK, -14.0, 0.9))
		"fudge":
			_fly(DinerCounterMesh.once("flying fudge", func(mesh: DinerCounterMesh) -> void:
				mesh.ball(Vector3(0.036, 0.02, 0.036), Vector3.ZERO, "#2a1006 r0.1", Vector3.ZERO, 12)
				mesh.tube([Vector3(0.016, 0, 0), Vector3(0.05, 0.03, 0), Vector3(0.09, 0.08, 0)], 0.0045, "chrome", 6)), from, func() -> void:
				if _is_dish():
					contents.sauce = "chocolate" if String(contents.sauce) in ["", "chocolate"] or contents.glass == "tulip" else "all"
				else:
					contents.syrup["chocolate"] = int((contents.syrup as Dictionary).get("chocolate", 0)) + 1
				sound("diner_counter_plop", WORK, -10.0, 0.75))
		"nuts":
			sound("diner_counter_shake", WORK, -10.0, 0.8)
			contents.nuts = true
			_refresh()
		"cream":
			_busy = true
			var siphon := _thing("cream").node as Node3D
			var home: Transform3D = _thing("cream").home
			var over := Transform3D(Basis(Vector3.BACK, 0.5), WORK + Vector3(0.115, DinerCounterGlass.height_of(String(contents.glass)) - 0.08, 0))
			var tween := create_tween().set_trans(Tween.TRANS_SINE)
			tween.tween_property(siphon, "transform", over, 0.25)
			tween.tween_callback(sound.bind("diner_counter_cream", WORK, -7.0))
			tween.tween_interval(0.4)
			tween.tween_callback(func() -> void:
				contents.cream = true
				contents.foam = minf(float(contents.foam), 0.04)
				_refresh())
			tween.tween_interval(0.15)
			tween.tween_property(siphon, "transform", home, 0.25)
			tween.tween_callback(func() -> void: _busy = false)


func _thing(id: String) -> Dictionary:
	for thing: Dictionary in _things:
		if thing.id == id:
			return thing
	return {}


func _process(delta: float) -> void:
	if not _pouring.is_empty():
		if _glass != null and (_mouse or station_view.is_held()):
			pour(_pouring, delta)
		else:
			_end_pour()
	elif _glass != null and float(contents.foam) > 0.05 and not _busy:
		contents.foam = maxf(float(contents.foam) - 0.035 * delta, 0.05)
		_refresh()
	if _mixing == "aim":
		_clock += delta
		_can_place(_offset())
	elif _mixing == "spin":
		contents.mixed = float(contents.mixed) + delta
		_glass.position = SPINDLE + Vector3(randf_range(-0.001, 0.001), 0, randf_range(-0.001, 0.001))
		if float(contents.mixed) > 5.0 and not _said:
			_said = true
			Captions.say(self, "It is coming off the sides. That will do.", 3.0)


## Runs soda or milk into the glass for a moment.
func pour(what: String, seconds: float) -> void:
	if not _flow.playing:
		_flow.pitch_scale = 1.0 if what == "soda" else 0.75
		_flow.play()
	var room := _room_left()
	var amount := minf((SODA if what == "soda" else MILK) * seconds, maxf(0.99 - DinerCounterRecipes.filled(contents), 0.0))
	contents[what] = float(contents[what]) + amount
	if what == "soda":
		contents.foam = float(contents.foam) + amount * (0.75 if DinerCounterRecipes._pumps(contents) > 0 else 0.4)
		if not (contents.scoops as Array).is_empty():
			contents.foam = float(contents.foam) + amount * 0.3
	if room <= 0.0 or amount <= 0.0:
		contents.foam = maxf(1.0 - DinerCounterRecipes.filled(contents), 0.0)
		if not contents.spilled:
			contents.spilled = true
			sound("diner_counter_dump", WORK, -12.0, 1.3)
			Captions.say(self, "Over the side it goes. Give the foam time.", 3.0)
	_refresh()
	if what == "soda":
		_show_stream(NOZZLE, WORK, Color("dfeceb"))
	else:
		var bottle := _thing("milk").node as Node3D
		bottle.transform = Transform3D(Basis(Vector3.BACK, -1.95), WORK + Vector3(-0.2, DinerCounterGlass.height_of(String(contents.glass)) + 0.095, 0))
		_show_stream(WORK.y + DinerCounterGlass.height_of(String(contents.glass)) + 0.025, WORK, Color("fbf7ec"), 1.6)


func _end_pour() -> void:
	if _pouring == "soda":
		create_tween().tween_property(_lever, "rotation:x", 0.0, 0.12)
	else:
		var milk := _thing("milk")
		create_tween().tween_property(milk.node, "transform", milk.home, 0.25).set_trans(Tween.TRANS_SINE)
	_pouring = ""
	_flow.stop()
	_stream.hide()


# The mixer --------------------------------------------------------------------

func _to_mixer() -> void:
	if contents.glass != "can":
		Captions.say(self, "The mixer only takes a mixing can.", 2.5)
		return
	if DinerCounterRecipes.filled(contents) < 0.1:
		Captions.say(self, "Put something in the can first.", 2.5)
		return
	_mixing = "aim"
	_clock = 0.0
	_said = false
	_ring.hide()
	_tag.text = "Now!"
	sound("diner_counter_set", SPINDLE, -9.0, 0.8)
	station_view.say_hint("Click when the can is right under its spindle")


func _offset() -> float:
	return sin(_clock * 2.4 + 1.2) * 0.055


func _can_place(off: float) -> void:
	_glass.position = SPINDLE + Vector3(off, -0.02, 0.01)
	_tag.position = SPINDLE + Vector3(off, 0.0, 0.1)
	_tag.modulate = Color("8df0b0") if absf(off) < RIGHT else Color("fff3d6")


func _seat_can() -> void:
	if absf(_offset()) > RIGHT:
		sound("diner_counter_rattle", SPINDLE, -5.0)
		Captions.say(self, "It has to sit right.", 2.0)
		return
	_mixing = "spin"
	_tag.modulate = Color("fff3d6")
	_tag.text = "Click to stop"
	_glass.position = SPINDLE
	sound("diner_counter_set", SPINDLE, -6.0, 1.3)
	_motor.play()
	station_view.say_hint("Five seconds or so makes it thick     Click to stop")


func _stop_mixer() -> void:
	_mixing = ""
	_motor.stop()
	sound("diner_counter_click", SPINDLE, -8.0)
	# The can stands aside until a glass is chosen.
	_can = _glass
	_can_log = contents
	_can.made = DinerCounterRecipes.look(_can_log)
	_can.refresh()
	_glass = null
	contents = {}
	_ring.show()
	create_tween().tween_property(_can, "position", CAN_REST, 0.35).set_trans(Tween.TRANS_SINE)
	station_view.say_hint(HINT + _wanted())
	Captions.say(self, "Lumpy. Now a glass for it." if float(_can_log.mixed) < 3.0 else "Smooth. Now a glass for it." if float(_can_log.mixed) < 10.0 else "Thin as milk. Now a glass for it.", 3.0)
	choose("tall")


func _pour_can() -> void:
	_busy = true
	var can := _can
	var from := _can_log
	_can = null
	var kind := String(contents.glass)
	contents = from
	contents.glass = kind
	contents.foam = 0.05
	var whole := DinerCounterRecipes.look(contents)
	var full := float(whole.layers[0][1])
	whole.layers[0][1] = 0.0
	_glass.made = whole
	var tall := DinerCounterGlass.height_of(kind)
	var over := Transform3D(Basis(Vector3.BACK, -1.9), WORK + Vector3(-0.19, tall + 0.1, 0))
	var home := Transform3D(Basis.IDENTITY, CAN_REST)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(can, "transform", over, 0.35)
	tween.tween_callback(sound.bind("diner_counter_pour", WORK, -7.0, 0.7))
	tween.tween_method(func(share: float) -> void:
		whole.layers[0][1] = full * share
		_glass.refresh()
		can.left = 1.0 - 0.8 * share
		can.refresh()
		_show_stream(WORK.y + tall + 0.03, WORK, Color(String(whole.layers[0][0])), 2.0), 0.0, 1.0, 1.1)
	tween.tween_callback(_stream.hide)
	tween.tween_property(can, "transform", home, 0.3)
	tween.tween_callback(func() -> void:
		can.queue_free()
		_busy = false
		_refresh())


func _finish_glass() -> void:
	if DinerCounterRecipes.is_empty(contents):
		Captions.say(self, "There is nothing in it.", 2.0)
		return
	if contents.glass == "can":
		Captions.say(self, "Spin it first. Nobody drinks from the can. Nobody admits it.", 3.0)
		return
	var found := DinerCounterRecipes.judge(contents)
	var data := {"item": found.item, "quality": found.quality, "made": DinerCounterRecipes.look(contents)}
	if found.item == "house_mix":
		data["title"] = found.title
	_clear()
	var player := station_view.player
	station_view.leave()
	Hands.of(player).take(DinerDish.new(data))
	Captions.say(self, String(found.remark))
	var diner := Diner.of(self)
	if diner != null:
		diner.tell(&"cooked", {"item": found.item, "quality": found.quality})
	fact("diner_fountain")


func _turn_card(to: int) -> void:
	_page = to % DinerCounterRecipes.CARDS.size()
	var lines: Array = DinerCounterRecipes.CARDS[_page]
	_card_words.text = String(lines[0]).to_upper() + "\n" + "\n".join(lines.slice(1))
	_card_words.line_spacing = 4.0
	_card_words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_card_words.position.y = 0.17
	if is_inside_tree():
		sound("diner_counter_paper", _card.position, -14.0, 1.2)
