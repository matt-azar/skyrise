class_name LullCellarPress
extends Prop
## The hand press. Type a name, choose a picture and an ink, lock it up and pull the lever.
## The label goes on whatever bottle was brought, and the bottle is ready for the bar.

enum Step {SET, LOCKED, PULLING, PRINTED}

const NAME_LENGTH := 18
## Name and color of each ink.
const INKS: Array[Array] = [["Midnight", "#18203f"], ["Coral", "#b8432c"], ["Copper", "#96502c"], ["Bottle green", "#23523a"], ["Violet", "#54316b"], ["Lampblack", "#1c1a1a"]]
const PICTURES: Array[String] = ["The moon", "A cat", "A top hat", "A trumpet", "A key", "A sprig", "A telephone", "An elevator"]
const NAMES: Array[String] = ["Plain Thread", "Old Forty-Four", "Back in Ten", "Nobody’s Own", "The Last Number"]
const PRESS := Vector3(-0.42, 0.86, 0.0)
const BED := Vector3(-0.42, 1.075, 0.04)
const CARD := Vector3(0.18, 1.12, -0.06)
const OPEN := 1.28 # How far the jaw falls open.
const PLACE := Vector3(0.62, 0.86, 0.12)
const HINT := "Type a name      [↑] [↓]  Picture: %s      [←] [→]  Ink: %s      [Enter]  Lock it up"

var step := Step.SET
var title := ""
var picture := 0
var ink := 0
var bottle: Dictionary = {} ## The bottle on the bench, or empty.

var _station: PropStation
var _card: Node3D
var _cursor: Label3D
var _jaw: Node3D
var _lever: Node3D
var _rollers: Node3D
var _disc: MeshInstance3D
var _printed: Node3D
var _standing: Node3D
var _take: Interactable


func _ready() -> void:
	remember()
	_make_press()
	_station = station("Print a label", "", Vector3(0.95, 0.62, 0.5), Vector3(-0.2, 1.15, 0.0), Vector3(-0.1, 1.42, 0.86), Vector3(-0.1, 1.1, 0.0))
	_station.field_of_view = 48.0
	_station.pressed.connect(_press)
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_take = handle("Set a bottle here", Vector3(0.24, 0.34, 0.26), PLACE + Vector3(0, 0.16, 0), _use_place)
	_show()


func _begin() -> void:
	var item := Hands.of(_station.player).item
	if bottle.is_empty() and item != null and item.id == LullCellarBottle.ID:
		_put(item.data)
		Hands.of(_station.player).discard()
	if step == Step.PULLING or step == Step.PRINTED:
		step = Step.SET
	_show()
	_tell()


func _end() -> void:
	if step == Step.PULLING:
		step = Step.SET
	_show()
	if not bottle.is_empty() and not String(bottle.get("name", "")).is_empty():
		_give.call_deferred()


func _put(about: Dictionary) -> void:
	bottle = about.duplicate(true)
	sound("hotel_clink", PLACE, -10.0)


func _give() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
	if player == null or bottle.is_empty():
		return
	Hands.of(player).take(LullCellarBottle.held(bottle))
	bottle = {}
	_show()


func _use_place(player: Player) -> void:
	var item := Hands.of(player).item
	if not bottle.is_empty():
		_give()
	elif item != null and item.id == LullCellarBottle.ID:
		_put(item.data)
		Hands.of(player).discard()
		_show()
	else:
		Captions.say(self, "A clean square of bench, a bottle wide.")


func _press(event: InputEvent) -> void:
	var key := event as InputEventKey
	match step:
		Step.SET:
			if key != null and key.pressed and _typed(key):
				return
			if event.is_echo():
				return
			var arrow := key == null or key.physical_keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
			if arrow and event.is_action_pressed(&"forward"):
				_choose(-1, 0)
			elif arrow and event.is_action_pressed(&"back"):
				_choose(1, 0)
			elif arrow and event.is_action_pressed(&"left"):
				_choose(0, -1)
			elif arrow and event.is_action_pressed(&"right"):
				_choose(0, 1)
			elif key == null and event.is_action_pressed(&"fire"):
				lock_up()
		Step.LOCKED:
			if event.is_echo():
				return
			if event.is_action_pressed(&"fire"):
				pull()
			elif key != null and key.pressed and key.physical_keycode == KEY_BACKSPACE:
				step = Step.SET
				_show()
				_tell()
		Step.PRINTED:
			if not event.is_echo() and event.is_action_pressed(&"fire"):
				if not bottle.is_empty() and String(bottle.get("name", "")).is_empty():
					stick()
				else:
					step = Step.SET
					_show()
					_tell()


## True if the key was one for the name.
func _typed(key: InputEventKey) -> bool:
	if key.physical_keycode == KEY_BACKSPACE:
		title = title.left(-1)
	elif key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if not key.echo:
			lock_up()
		return true
	elif not key.echo and key.unicode >= 32 and key.unicode != 127 and title.length() < NAME_LENGTH:
		title += String.chr(key.unicode)
	else:
		return false
	sound("jazz_cellar_type", CARD, -12.0, randf_range(0.9, 1.15))
	_show()
	return true


func _choose(pictures: int, inks: int) -> void:
	picture = posmod(picture + pictures, PICTURES.size())
	ink = posmod(ink + inks, INKS.size())
	sound("jazz_cellar_type", CARD, -8.0, 0.7)
	_show()
	_tell()


func lock_up() -> void:
	title = title.strip_edges()
	if title.is_empty():
		title = NAMES[picture % NAMES.size()]
	step = Step.LOCKED
	sound("jazz_cellar_lock", PRESS, -7.0)
	_show()
	_tell()


## Rolls ink over the type, closes the jaw and opens it again.
func pull() -> void:
	step = Step.PULLING
	_station.say_hint("")
	sound("jazz_cellar_roll", BED, -6.0)
	var tween := create_tween()
	tween.tween_property(_rollers, ^"rotation:x", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_rollers, ^"rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(sound.bind("jazz_cellar_press", BED, -4.0))
	tween.tween_property(_lever, ^"rotation:x", 1.25, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_jaw, ^"rotation:x", 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_interval(0.2)
	tween.tween_property(_lever, ^"rotation:x", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_jaw, ^"rotation:x", OPEN, 0.4).set_trans(Tween.TRANS_SINE)
	await tween.finished
	if step != Step.PULLING:
		return
	step = Step.PRINTED
	_show()
	_tell()


## Puts the printed label on the bottle, and tells the bar about it.
func stick() -> void:
	bottle.merge({"name": title, "color": INKS[ink][1], "picture": LullCellarBottle.PICTURES[picture]}, true)
	sound("jazz_cellar_stick", PLACE, -7.0)
	Lull.mark(self, "gin")
	var club := Lull.of(self)
	if club != null:
		(club.memory.get_or_add("cellar", {}) as Dictionary)["bottle"] = bottle.duplicate(true)
		club.tell(&"bottle", bottle.duplicate(true))
	step = Step.SET
	_show()
	_station.say_hint("%s. The bar has a place for it.      [Esc]  Take the bottle" % title)


func _tell() -> void:
	match step:
		Step.SET:
			_station.say_hint(HINT % [PICTURES[picture], INKS[ink][0]])
		Step.LOCKED:
			_station.say_hint("[Space]  Pull the lever      [Backspace]  Change it")
		Step.PRINTED:
			_station.say_hint("[Space]  Stick it on the bottle" if not bottle.is_empty() and String(bottle.get("name", "")).is_empty()
					else "A fine label, and no bare bottle to put it on.      [Space]  Set another      [Esc]  Step back")


## What the label says now.
func about() -> Dictionary:
	return {"name": title, "color": INKS[ink][1], "picture": LullCellarBottle.PICTURES[picture], "proof": bottle.get("proof", LullCellarGin.GIN_PROOF)}


func _show() -> void:
	for old: Node3D in [_card, _printed, _standing]:
		if old != null:
			old.queue_free()
	_printed = null
	_standing = null
	_card = pivot(CARD)
	_card.rotation.x = -0.22
	_card.scale = Vector3.ONE * 2.7
	_card.add_child(LullCellarBottle.label(about()))
	if step == Step.PRINTED:
		_printed = LullCellarBottle.label(about())
		_printed.transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.085, -0.0125))
		_jaw.add_child(_printed)
	if not bottle.is_empty():
		_standing = LullCellarBottle.make(bottle)
		_standing.position = PLACE
		add_child(_standing)
	_take.prompt = "Take the bottle" if not bottle.is_empty() else "Set a bottle here"
	(_disc.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(String(INKS[ink][1]))
	Blocks.light_from_probes(self)


func _make_press() -> void:
	var iron := "#26262a r0.42 m0.55"
	var steel := "#b9bcc0 r0.28 m0.95"
	var brass := "#b8924e r0.32 m0.9"
	var body := BowlingAssembly.new()
	body.rounded(Vector3(0.34, 0.035, 0.36), 0.012, PRESS + Vector3(0, 0.02, 0.02), iron)
	for side: float in [-1.0, 1.0]: # Cheeks, with a line of gold on them.
		body.prism(PackedVector2Array([Vector2(-0.15, 0), Vector2(0.15, 0), Vector2(0.1, 0.09), Vector2(0.03, 0.14), Vector2(-0.03, 0.3), Vector2(-0.075, 0.42), Vector2(-0.11, 0.42), Vector2(-0.1, 0.24), Vector2(-0.12, 0.1)]), 0.02, PRESS + Vector3(side * 0.13, 0.035, 0.02), iron, Vector3(0, -90, 0))
		body.tube([PRESS + Vector3(side * 0.1415, 0.06, 0.13), PRESS + Vector3(side * 0.1415, 0.13, 0.09), PRESS + Vector3(side * 0.1415, 0.19, 0.03)], 0.0018, brass, 5)
	body.box(Vector3(0.24, 0.17, 0.022), PRESS + Vector3(0, 0.21, -0.035), iron) # The bed the type stands on.
	body.rounded(Vector3(0.16, 0.18, 0.014), 0.003, PRESS + Vector3(0, 0.215, -0.018), "#4a4c50 r0.4 m0.8")
	for i: int in 9: # The type, back to front.
		body.box(Vector3(0.07 - absf(i - 4) * 0.005, 0.007, 0.004), PRESS + Vector3(0, 0.27 - i * 0.0135, -0.009), "#8e9094 r0.35 m0.7")
	body.tube([PRESS + Vector3(-0.17, 0.085, 0.09), PRESS + Vector3(0.21, 0.085, 0.09)], 0.011, steel)
	for i: int in 4:
		body.cylinder(0.011, 0.012, PRESS + Vector3(-0.14 + (i % 2) * 0.28, 0.042, -0.12 + (i / 2) * 0.28), steel, Vector3.ZERO, 6)
	body.text("LITTLE GIANT", 0.02, PRESS + Vector3(0, 0.034, 0.2015), brass, "deco")
	part(body.build(), Vector3.ZERO)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.115
	disc.bottom_radius = 0.115
	disc.height = 0.016
	disc.radial_segments = 32
	disc.material = Blocks.paint("#18203f r0.12").duplicate() as Material
	_disc = part(disc, PRESS + Vector3(0, 0.435, -0.085))
	_disc.rotation.x = 1.1
	_jaw = pivot(PRESS + Vector3(0, 0.12, 0.07))
	var jaw := BowlingAssembly.new()
	jaw.rounded(Vector3(0.21, 0.17, 0.016), 0.004, Vector3(0, 0.085, 0.0), iron)
	jaw.rounded(Vector3(0.16, 0.15, 0.004), 0.002, Vector3(0, 0.085, -0.009), "#e0d6bc r0.9")
	jaw.box(Vector3(0.1, 0.006, 0.005), Vector3(0, 0.012, -0.013), steel)
	part(jaw.build(), Vector3.ZERO, _jaw)
	_jaw.rotation.x = OPEN
	_rollers = pivot(PRESS + Vector3(0, 0.12, -0.01))
	var rolls := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		rolls.box(Vector3(0.007, 0.28, 0.016), Vector3(side * 0.112, 0.14, 0), steel)
	for y: float in [0.245, 0.275]:
		rolls.cylinder(0.013, 0.21, Vector3(0, y, 0.012), "#6a3426 r0.3", Vector3(0, 0, 90), 16)
	part(rolls.build(), Vector3.ZERO, _rollers)
	_rollers.rotation.x = 0.0
	_lever = pivot(PRESS + Vector3(0.2, 0.085, 0.09))
	var lever := BowlingAssembly.new()
	lever.tube([Vector3.ZERO, Vector3(0, 0.16, -0.03), Vector3(0, 0.33, -0.02)], 0.0085, steel)
	lever.lathe([Vector2(0, 0), Vector2(0.013, 0.005), Vector2(0.018, 0.05), Vector2(0.014, 0.09), Vector2(0, 0.1)], Vector3(0, 0.32, -0.02), "#7a2a1e r0.35", Vector3.ZERO, 14)
	part(lever.build(), Vector3.ZERO, _lever)
	# The easel with the layout on it.
	var easel := BowlingAssembly.new()
	easel.box(Vector3(0.24, 0.012, 0.05), CARD + Vector3(0, -0.165, 0.045), "jazz_wood_loose")
	easel.box(Vector3(0.24, 0.33, 0.008), CARD + Vector3(0, -0.004, -0.006), "jazz_wood_loose", Vector3(-12.6, 0, 0))
	easel.box(Vector3(0.03, 0.26, 0.01), CARD + Vector3(0, -0.13, -0.09), "jazz_wood_loose", Vector3(20, 0, 0))
	for i: int in INKS.size(): # Tins of ink along the back.
		var at := Vector3(0.42 + (i % 3) * 0.085, PRESS.y + 0.0, -0.22 + (i / 3) * 0.085)
		easel.cylinder(0.035, 0.04, at + Vector3(0, 0.02, 0), "#a9a79c r0.4 m0.7", Vector3.ZERO, 18)
		easel.cylinder(0.031, 0.002, at + Vector3(0, 0.0405, 0), String(INKS[i][1]) + " r0.12", Vector3.ZERO, 18)
	part(easel.build(), Vector3.ZERO)


func capture() -> Variant:
	return {"title": title, "picture": picture, "ink": ink, "bottle": bottle, "locked": step == Step.LOCKED}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	title = String(saved.get("title", ""))
	picture = posmod(int(saved.get("picture", 0)), PICTURES.size())
	ink = posmod(int(saved.get("ink", 0)), INKS.size())
	bottle = saved.get("bottle", {})
	step = Step.LOCKED if bool(saved.get("locked", false)) else Step.SET
	_show()
