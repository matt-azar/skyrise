class_name RestBarAbsinthe
extends Prop
## The absinthe fountain. Pour a dose up to the line, lay the spoon and the sugar across
## the glass, then open the tap. Ice water melts the sugar, and the drink clouds from the
## bottom up. A slow drip makes an opal, a hurried one only a murk. Nothing goes wrong:
## it is a drink either way.

const GLASS_AT := Vector3(0, 0.004, 0.032)
const BOTTLE_AT := Vector3(-0.23, 0, 0.0)
const SPOON_AT := Vector3(0.17, 0.012, 0.11)
const SUGAR_AT := Vector3(0.27, 0, 0.02)
const TAP_AT := Vector3(0, 0.262, -0.005)
const SPOUT := Vector3(0, 0.232, 0.032)
const POUR := 0.55 # Doses a second.
## How much of the water comes in a second with the tap at each notch, and how much of
## that is haste.
const RATE: Array[float] = [0.0, 0.045, 0.11, 0.3]
const RUSH: Array[float] = [0.0, 0.0, 0.55, 1.0]
const NOTCH: Array[String] = ["shut", "a drip", "a trickle", "a stream"]
const ORDER: Array[String] = ["bottle", "glass", "tap", "spoon", "sugar"] # From left to right.
const NAMES: Dictionary[String, String] = {"bottle": "Absinthe", "glass": "Glass", "tap": "Tap", "spoon": "Slotted spoon", "sugar": "Sugar"}

var spoon := false
var sugar := 0.0 ## What is left of the cube on the spoon.
var melted := 0.0
var notch := 0
var glass: RestBarGlass

var _station: PropStation
var _at := "bottle"
var _mouse_down := false
var _bottle: Node3D
var _spoon: Node3D
var _cube: Node3D
var _tap: Node3D
var _stream: MeshInstance3D
var _drop: MeshInstance3D
var _ring: MeshInstance3D # Marks what is chosen.
var _tag: Label3D
var _trickle: AudioStreamPlayer3D
var _globe: MeshInstance3D
var _reach := 0.0
var _until_drop := 0.0
var _places: Dictionary[String, Vector3] = {}
var _spoken := ""


func _ready() -> void:
	remember()
	glass = RestBarGlass.new()
	glass.position = GLASS_AT
	add_child(glass)
	_build()
	await FloorManager.breathe(self)
	_station = station("Prepare an absinthe", "", Vector3(0.78, 0.5, 0.34), Vector3(0, 0.25, 0.0), Vector3(0.02, 0.34, 0.66), Vector3(0.02, 0.17, 0.0))
	_station.wants_mouse = true
	_station.field_of_view = 48.0
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	_places = {"bottle": BOTTLE_AT + Vector3(0, 0.14, 0), "glass": GLASS_AT + Vector3(0, 0.12, 0), "tap": TAP_AT, "spoon": SPOON_AT + Vector3(0, 0.01, 0), "sugar": SUGAR_AT + Vector3(0, 0.05, 0)}
	set_process(false)
	_show()
	Blocks.light_from_probes(self)


func _build() -> void:
	_globe = lathe([Vector2(0, 0.268), Vector2(0.026, 0.268), Vector2(0.071, 0.296), Vector2(0.0945, 0.352), Vector2(0.092, 0.39), Vector2(0, 0.39)], Vector3(0, 0, -0.1), "#d3e8ea r0.03 a0.3")
	for i: int in 5:
		var ice := rounded(Vector3.ONE * 0.034, 0.006, Vector3(cos(i * 2.4) * 0.045, 0.376 + 0.004 * (i % 2), -0.1 + sin(i * 2.4) * 0.045), "#eef8fa r0.05 a0.55")
		ice.rotation = Vector3(i * 0.4, i, 0.2)
	_bottle = pivot(BOTTLE_AT)
	lathe([Vector2(0, 0), Vector2(0.035, 0), Vector2(0.037, 0.008), Vector2(0.037, 0.17), Vector2(0.03, 0.195), Vector2(0.0135, 0.215), Vector2(0.0125, 0.28), Vector2(0.015, 0.282), Vector2(0.015, 0.292), Vector2(0, 0.293)], Vector3.ZERO, "#3f6b2a r0.06 g0.12", _bottle)
	lathe([Vector2(0.0376, 0.045), Vector2(0.0376, 0.145)], Vector3.ZERO, "#e6dcb8 r0.85", _bottle)
	words("ABSINTHE", 0.0095, Vector3(0, 0.122, 0.0392), Color("14565c"), "deco", _bottle)
	words("La Dame\nqui Attend", 0.0115, Vector3(0, 0.092, 0.0392), Color("5a2a1a"), "script", _bottle)
	words("68°", 0.012, Vector3(0, 0.061, 0.0392), Color("5a2a1a"), "serif", _bottle)
	_spoon = pivot(SPOON_AT)
	# A leaf with slots, and a stem.
	var leaf: Array[Vector2] = []
	for i: int in 17:
		var turn := TAU * i / 16.0
		leaf.append(Vector2(cos(turn) * 0.05, sin(turn) * 0.021 * (1.0 - 0.25 * cos(turn))))
	leaf.resize(16)
	var blade := part(Shapes.prism(PackedVector2Array(leaf), 0.0016, Blocks.material(_silver())), Vector3.ZERO, _spoon)
	blade.rotation.x = -PI / 2.0
	for i: int in 5:
		box(Vector3(0.004, 0.0004, 0.022 - absf(i - 2.0) * 0.004), Vector3(-0.024 + i * 0.012, 0.0011, 0), "#15110f r0.9", _spoon)
	tube([Vector3(0.045, 0, 0), Vector3(0.09, 0.003, 0), Vector3(0.125, 0.001, 0)], 0.0028, _silver(), _spoon)
	ball(0.0055, Vector3(0.127, 0.001, 0), _silver(), _spoon)
	var plate := pivot(Vector3(SPOON_AT.x + 0.03, 0, SPOON_AT.z))
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.075, 0.008), Vector2(0.076, 0.011), Vector2(0.05, 0.005), Vector2(0, 0.004)], Vector3.ZERO, RestDish.PLATE, plate)
	var bowl := pivot(SUGAR_AT)
	lathe([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.014, 0.012), Vector2(0.03, 0.03), Vector2(0.048, 0.058), Vector2(0.045, 0.059), Vector2(0.026, 0.034), Vector2(0, 0.03)], Vector3.ZERO, _silver(), bowl)
	for i: int in 9:
		var lump := rounded(Vector3(0.019, 0.013, 0.013), 0.0015, Vector3(cos(i * 2.4) * 0.009 * (i % 4), 0.044 + 0.0055 * (i / 3), sin(i * 2.4) * 0.009 * (i % 4)), "#fbf8ef r0.9", bowl)
		lump.rotation = Vector3(0.2 * (i % 3), i * 1.3, 0.15 * (i % 2))
	_cube = pivot(Vector3.ZERO)
	rounded(Vector3(0.024, 0.015, 0.016), 0.0018, Vector3(0, 0.0075, 0), "#fbf8ef r0.85", _cube)
	_tap = pivot(TAP_AT)
	ball(0.0075, Vector3.ZERO, _silver(), _tap)
	rounded(Vector3(0.036, 0.005, 0.009), 0.002, Vector3(0, 0.012, 0), _silver(), _tap)
	_stream = cylinder(0.0016, 1.0, Vector3.ZERO, "#e2f0f2 r0.05 a0.6 g0.1")
	_drop = ball(0.0028, Vector3.ZERO, "#e2f0f2 r0.05 a0.75 g0.15")
	_ring = lathe([Vector2(0.9, 0), Vector2(1.0, 0.0), Vector2(1.0, 0.02), Vector2(0.9, 0.02)], Vector3.ZERO, "#ffcf7a r0.5 g0.8")
	_ring.scale = Vector3(0.045, 0.06, 0.045)
	_tag = words("", 0.0145, Vector3.ZERO, Color("fff0cc"), "serif_bold")
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.outline_size = 18
	_tag.outline_modulate = Color(0.05, 0.03, 0.02, 0.9)
	_tag.render_priority = 10
	_tag.outline_render_priority = 9
	for node: Node3D in [_stream, _drop, _ring, _tag]:
		node.hide()
	_trickle = loop("loop_restaurant_bar_trickle", GLASS_AT + Vector3.UP * 0.1, -14.0, 7.0)


func _silver() -> String:
	return "#c9c8c2 r0.22 m0.95"


# --- Using it


func _start() -> void:
	set_process(true)
	_choose(_next())


func _stop() -> void:
	_mouse_down = false
	_reach = 0.0
	notch = 0 # Nobody leaves a tap running.
	_ring.hide()
	_tag.hide()
	set_process(false)
	_show()


## What the ritual asks for now.
func _next() -> String:
	if glass.dose < 0.8 and glass.water < 0.05:
		return "bottle"
	if not spoon and glass.water < 0.05:
		return "spoon"
	if spoon and sugar <= 0.0 and melted <= 0.0 and glass.water < 0.05:
		return "sugar"
	return "tap" if glass.water < 0.9 else "glass"


func _guide() -> void:
	var what: String = {"bottle": "Hold to pour, up to the neck of the well", "spoon": "Lay the spoon across the glass", "sugar": "One lump, on the spoon", "tap": "Open the tap. [W] [S]  More, less. Slowly", "glass": "Take the glass"}[_next()]
	_station.say_hint("[A] [D]  Choose     [Space]  Use     %s     [Q]  Step back" % what)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if not _mouse_down:
			_point((event as InputEventMouseMotion).position)
		return
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				_point(button.position)
				_mouse_down = true
				press(_at)
			else:
				_mouse_down = false
		elif button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			turn_tap(1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
		return
	if event.is_action_pressed(&"extra"):
		_station.leave()
	elif event.is_echo():
		return
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		_choose(ORDER[posmod(ORDER.find(_at) + (1 if event.is_action_pressed(&"right") else -1), ORDER.size())])
	elif event.is_action_pressed(&"forward"):
		turn_tap(1)
	elif event.is_action_pressed(&"back"):
		turn_tap(-1)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		press(_at)


func _point(at: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var nearest := 110.0 * get_viewport().get_visible_rect().size.y / 1080.0
	var best := ""
	for id: String in ORDER:
		var off := camera.unproject_position(to_global(_places[id])).distance_to(at)
		if off < nearest:
			nearest = off
			best = id
	if not best.is_empty() and best != _at:
		_choose(best)


func _choose(id: String) -> void:
	_at = id
	_ring.show()
	_tag.show()
	var foot: Vector3 = {"bottle": BOTTLE_AT, "glass": GLASS_AT, "tap": TAP_AT + Vector3(0, 0.022, 0), "spoon": Vector3(SPOON_AT.x + 0.03, 0, SPOON_AT.z), "sugar": SUGAR_AT}[id]
	_ring.position = foot + Vector3(0, 0.001, 0)
	_ring.scale = Vector3(0.05, 0.06, 0.05) * (1.7 if id == "spoon" else 0.45 if id == "tap" else 1.0)
	_label()
	_guide()


func _label() -> void:
	var more := ""
	match _at:
		"tap":
			more = NOTCH[notch]
		"glass":
			more = "Take it" if glass.dose > 0.05 else "Empty"
		"bottle":
			more = "Hold to pour"
		"spoon":
			more = "Take it off" if spoon else "Lay it across"
	_tag.text = NAMES[_at] + ("\n" + more if not more.is_empty() else "")
	var over: Dictionary = {"bottle": 0.34, "glass": 0.045, "tap": 0.325, "spoon": 0.075, "sugar": 0.11}
	_tag.position = Vector3(_places[_at].x + (0.085 if _at == "glass" else 0.0), over[_at], _places[_at].z + 0.03)


## Does what a click on something does. The bottle pours for as long as it is held.
func press(id: String) -> void:
	match id:
		"spoon":
			spoon = not spoon
			sound("hotel_silver", GLASS_AT, -20.0, 1.5)
			if not spoon:
				sugar = 0.0
		"sugar":
			if not spoon:
				_say("It would fall straight in. The spoon goes first.")
			elif sugar > 0.05:
				_say("One lump. The bottle is firm about it.")
			else:
				sugar = 1.0
				sound("hotel_clink", GLASS_AT, -24.0, 0.7)
		"tap":
			turn_tap(1 if notch < 3 else -3)
			return
		"glass":
			if glass.dose < 0.05:
				_say("An empty glass. Everyone starts there.")
			else:
				take(_station.player)
				return
		"bottle":
			if glass.dose >= 1.0:
				_say("That is the dose. There is a line for a reason.")
	_show()
	if _station.in_use():
		_label()
		_guide()


func turn_tap(by: int) -> void:
	var before := notch
	notch = clampi(notch + by, 0, 3)
	if notch != before:
		sound("click", TAP_AT, -20.0, 1.2 + notch * 0.1)
	_show()
	if _station.in_use():
		if _at != "tap":
			_choose("tap")
		_label()


func take(player: Player) -> void:
	var state := glass.state()
	state["sweet"] = melted > 0.5
	glass.empty()
	spoon = false
	sugar = 0.0
	melted = 0.0
	notch = 0
	if _station.in_use():
		_station.leave()
	_show()
	give(player, state)


## The finished drink, to carry, drink or set down for somebody.
static func give(player: Player, state: Dictionary) -> Held:
	var held := Held.new(&"absinthe", "Absinthe", Vector3(0.08, RestBarGlass.TALL, 0.08))
	var made := RestBarGlass.new()
	made.set_state(state)
	held.add_child(made)
	held.data = state.duplicate()
	held.pose = Transform3D(Basis.from_euler(Vector3(0.05, 0.4, 0)), Vector3(0.17, -0.27, -0.44))
	held.verb = "Drink"
	held.on_use = func(by: Player) -> void:
		if made.is_empty():
			return
		var first := made.left > 0.99
		made.left = maxf(made.left - 0.34, 0.0)
		made.draw()
		held.data["left"] = made.left
		Sounds.play(by.camera, "slurp", Vector3(0, -0.1, -0.3), -16.0, 0.8)
		if first:
			Captions.say(by, remark(held.data))
			RestBarTab.add(by, "1 absinthe")
		if made.is_empty():
			held.id = &"empty_glass"
			held.title = "Empty glass"
			held.verb = ""
			RestBarGreen.begin(by, made.water)
		Hands.of(by).describe()
	Hands.of(player).take(held)
	return held


## How well it was made, from 0 to 1.
static func quality(state: Dictionary) -> float:
	var water := float(state.get("water", 0.0))
	return clampf(minf(water / 0.8, 1.0) * (1.0 - 0.7 * float(state.get("haste", 0.0))) * (1.0 if bool(state.get("sweet", false)) else 0.8), 0.0, 1.0)


static func remark(state: Dictionary) -> String:
	if float(state.get("water", 0.0)) < 0.15:
		return "Straight. Your ears are warm."
	if float(state.get("haste", 0.0)) > 0.5:
		return "Murky, like a pond in a hurry. It still tastes of licorice."
	if not bool(state.get("sweet", false)):
		return "Bitter, green and honest. Sugar would have lied a little."
	return "Anise, fennel, cold meadows. An opal, all the way up." if quality(state) > 0.85 else "Soft and green. A slower drip would make it sing."


func _process(delta: float) -> void:
	# The bottle comes over, pours, and goes home.
	var held := _at == "bottle" and (_mouse_down or _station.is_held()) and glass.dose < 1.0 and glass.water < 0.05
	_reach = move_toward(_reach, 1.0 if held else 0.0, delta * 4.0)
	var pouring := held and _reach >= 1.0
	if pouring:
		glass.dose = minf(glass.dose + POUR * delta, 1.0)
		glass.draw()
		if glass.dose >= 1.0:
			_label()
			_guide()
	_run_tap(delta)
	_place_bottle(pouring)
	if (pouring or notch > 1) != _trickle.playing:
		if _trickle.playing:
			_trickle.stop()
		else:
			_trickle.play()


func _run_tap(delta: float) -> void:
	if notch == 0:
		_drop.hide()
		return
	var amount := RATE[notch] * delta
	var before := glass.water
	glass.haste = clampf(glass.haste + amount * RUSH[notch], 0.0, 1.0)
	glass.water = minf(glass.water + amount, 1.25)
	if sugar > 0.0: # The cube is gone when the drink is three parts done.
		var gone := minf(amount / 0.7, sugar)
		sugar -= gone
		melted += gone
	glass.draw()
	_cube.scale = Vector3(0.6 + 0.4 * sugar, maxf(sugar, 0.05), 0.6 + 0.4 * sugar)
	_cube.visible = sugar > 0.02
	if notch == 1:
		_until_drop -= delta
		if _until_drop <= 0.0:
			_until_drop = 0.62
			sound("restaurant_bar_drip", GLASS_AT + Vector3(0, 0.1, 0), -20.0, randf_range(0.92, 1.08))
		var fall := 1.0 - _until_drop / 0.62
		_drop.visible = fall < 0.45
		_drop.position = SPOUT.lerp(Vector3(SPOUT.x, _landing(), SPOUT.z), pow(fall / 0.45, 2.0))
	if before < 0.4 and glass.water >= 0.4:
		_say("There. The green turns to opal." if glass.haste < 0.12 else "It clouds all at once, and not evenly.")
	if before < 0.95 and glass.water >= 0.95:
		_say("Enough water. Shut the tap.")
	if glass.water >= 1.25:
		_say("The glass is full. The tap has manners, and shuts.")
		turn_tap(-3)
	if before < 0.9 and glass.water >= 0.9:
		_guide()


## Where water lands: the sugar, the spoon or the drink.
func _landing() -> float:
	return GLASS_AT.y + (RestBarGlass.TALL + 0.002 + 0.015 * sugar if spoon else glass.surface())


func _place_bottle(pouring: bool) -> void:
	var tilt := Basis(Vector3.FORWARD, deg_to_rad(108.0) * smoothstep(0.2, 1.0, _reach))
	var over := GLASS_AT + Vector3(-0.012, RestBarGlass.TALL + 0.035, 0.0) - tilt.y * 0.29
	_bottle.transform = Transform3D(tilt, BOTTLE_AT.lerp(over, smoothstep(0.0, 1.0, _reach)) + Vector3(0, 0, sin(_reach * PI) * 0.06))
	if pouring:
		_draw_stream(GLASS_AT + Vector3(-0.004, RestBarGlass.TALL + 0.03, 0), GLASS_AT.y + glass.surface(), Blocks.material("#7da82a r0.1 g0.2"))
	elif notch > 1:
		_draw_stream(SPOUT, _landing(), null)
		_stream.scale.x = 0.7 if notch == 2 else 1.5
		_stream.scale.z = _stream.scale.x
	else:
		_stream.hide()


func _draw_stream(from: Vector3, bottom: float, paint: Material) -> void:
	_stream.show()
	_stream.position = Vector3(from.x, (from.y + bottom) / 2.0, from.z)
	_stream.scale = Vector3(1, maxf(from.y - bottom, 0.001), 1)
	_stream.material_override = paint


func _show() -> void:
	glass.draw()
	var rim := GLASS_AT + Vector3(0, RestBarGlass.TALL + 0.0015, 0)
	_spoon.position = rim if spoon else SPOON_AT
	_cube.position = rim + Vector3(0, 0.001, 0)
	_cube.visible = spoon and sugar > 0.02
	_cube.scale = Vector3(0.6 + 0.4 * sugar, maxf(sugar, 0.05), 0.6 + 0.4 * sugar)
	_tap.rotation.y = notch * PI / 6.0
	if not is_processing():
		_place_bottle(false)
		_stream.hide()
		_drop.hide()
		_trickle.stop()


func _say(line: String) -> void:
	if line != _spoken or Captions.showing(self).is_empty():
		_spoken = line
		Captions.say(self, line)


## For pictures: a drink already this far along.
func pose_at(water: float, haste: float) -> void:
	glass.dose = 1.0
	glass.water = water
	glass.haste = haste
	spoon = true
	sugar = maxf(1.0 - water / 0.7, 0.0)
	notch = 1
	_choose("tap")
	_show()


func capture() -> Variant:
	return {"glass": glass.state(), "spoon": spoon, "sugar": sugar, "melted": melted}


func restore(state: Variant) -> void:
	var from := state as Dictionary
	glass.set_state(from.get("glass", {}))
	spoon = bool(from.get("spoon", false))
	sugar = float(from.get("sugar", 0.0))
	melted = float(from.get("melted", 0.0))
	_show()
