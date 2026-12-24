class_name ManagerSafe
extends Prop
## The manager's safe, behind a picture. Its dial has sixty marks, and it wants
## three of them: left to the row, right to the seat, and left to the minute of
## the last show. Each gives a soft clunk once the dial rests on it.

const MARKS := 60
const NUMBERS: Array[int] = [6, 9, 40]
const WAYS: Array[int] = [1, -1, 1] # Left is up.
const SLIP := 5 # Marks the dial may stray the wrong way.
const REST := 0.35 # Seconds.
const DOOR := Vector3(0, 1.35, 0.47)
const KEY := &"master_key"
const PROGRAM := &"program_can"

var number := 23
var stage := 0
var is_open := false

var _travel := 0
var _still := 0.0
var _held := 0.0
var _next := 0.0
var _quiet := 0.0
var _shown := 0.0

var _station: PropStation
var _door: Node3D
var _dial: Node3D
var _wheel: Node3D
var _picture: Node3D
var _picture_open := false
var _frame: Interactable
var _pull: Interactable
var _light: OmniLight3D
var _reel: Interactable
var _key: Interactable
var _letter: Document
var _paper: StandardMaterial3D


func _ready() -> void:
	remember()
	_build_inside()
	_build_door()
	_build_picture()
	_station = station("Turn the dial", "[A] [D]  Turn the dial      [E]  Try the handle", Vector3(0.48, 0.48, 0.08),
			DOOR + Vector3(0, 0, 0.05), DOOR + Vector3(0, 0.1, 0.62), DOOR + Vector3(0, 0.01, 0))
	_station.field_of_view = 48.0
	_station.pressed.connect(_on_pressed)
	_apply()
	Blocks.light_from_probes(self)


func _build_door() -> void:
	const PAINT := "#23312b r0.35 m0.4"
	_door = pivot(DOOR + Vector3(-0.24, 0, 0))
	var slab := pivot(Vector3(0.24, 0, 0), _door)
	rounded(Vector3(0.475, 0.475, 0.06), 0.012, Vector3.ZERO, PAINT, slab)
	rounded(Vector3(0.42, 0.42, 0.012), 0.005, Vector3(0, 0, 0.03), PAINT, slab)
	for side: float in [-1.0, 1.0]: # A gold line, as painted on old safes.
		box(Vector3(0.38, 0.003, 0.002), Vector3(0, side * 0.19, 0.0365), "brass", slab)
		box(Vector3(0.003, 0.38, 0.002), Vector3(side * 0.19, 0, 0.0365), "brass", slab)
		box(Vector3(0.05, 0.003, 0.002), Vector3(side * 0.165, 0.165, 0.0365), "brass", slab).rotation.z = side * -PI / 4.0
		box(Vector3(0.05, 0.003, 0.002), Vector3(side * 0.165, -0.165, 0.0365), "brass", slab).rotation.z = side * PI / 4.0
		cylinder(0.014, 0.07, Vector3(-0.245, side * 0.15, 0.03), "brass", slab)
		cylinder(0.016, 0.05, Vector3(0.245, side * 0.13, -0.01), "chrome", slab).rotation.z = PI / 2.0
	lathe([Vector2(0.1, 0), Vector2(0.104, 0.006), Vector2(0.098, 0.014), Vector2(0.092, 0.014), Vector2(0.09, 0.004)], Vector3(0, 0.06, 0.036), "brass", slab).rotation.x = PI / 2.0
	_arrow(slab)
	ManagerParts.merge(slab)
	var maker := words("VIGIL SAFE & LOCK WORKS", 0.0145, Vector3(0, -0.171, 0.0368), Color(0.87, 0.66, 0.34), "deco", slab)
	maker.visibility_range_end = 4.0
	# The dial.
	_dial = pivot(Vector3(0, 0.06, 0.042), slab)
	var sheet := ManagerSheet.new(Vector2i(512, 512), _paint_dial)
	add_child(sheet)
	var face := ManagerParts.disc(0.088, sheet.material(0.3, 0.08))
	var disc := pivot(Vector3.ZERO, _dial)
	cylinder(0.09, 0.012, Vector3.ZERO, "#0c0b0c r0.22", disc).rotation.x = PI / 2.0
	lathe([Vector2(0.036, 0), Vector2(0.034, 0.024), Vector2(0.03, 0.03), Vector2(0, 0.031)], Vector3(0, 0, 0.007), "brass", disc).rotation.x = PI / 2.0
	for i: int in 16: # Knurling.
		var ridge := box(Vector3(0.003, 0.004, 0.022), Vector3(sin(TAU * i / 16) * 0.036, cos(TAU * i / 16) * 0.036, 0.019), "brass", disc)
		ridge.rotation.z = -TAU * i / 16
	ManagerParts.merge(disc)
	part(face, Vector3(0, 0, 0.0068), _dial)
	# The handle.
	_wheel = pivot(Vector3(0, -0.105, 0.05), slab)
	for i: int in 3:
		var spoke := cylinder(0.006, 0.062, Vector3(sin(TAU * i / 3), cos(TAU * i / 3), 0) * 0.031, "brass", _wheel)
		spoke.rotation.z = -TAU * i / 3
		ball(0.01, Vector3(sin(TAU * i / 3), cos(TAU * i / 3), 0) * 0.063, "brass", _wheel)
	cylinder(0.016, 0.03, Vector3.ZERO, "brass", _wheel).rotation.x = PI / 2.0
	ManagerParts.merge(_wheel)
	_pull = handle("Open the safe", Vector3(0.48, 0.48, 0.09), Vector3.ZERO, func(_by: Player) -> void: _swing(not is_open), slab)


## The little arrow over the dial.
func _arrow(slab: Node3D) -> void:
	var arrow := Shapes.prism(PackedVector2Array([Vector2(-0.008, 0.012), Vector2(0.008, 0.012), Vector2(0, -0.004)]), 0.004, Blocks.material("brass"))
	part(arrow, Vector3(0, 0.172, 0.039), slab)


func _paint_dial(on: Control) -> void:
	var middle := on.size / 2.0
	var ink := Color(0.95, 0.88, 0.7)
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color(0.045, 0.04, 0.042))
	for i: int in MARKS:
		var way := Vector2.UP.rotated(TAU * i / MARKS)
		var long := 40.0 if i % 5 == 0 else 24.0
		on.draw_line(middle + way * 250.0, middle + way * (250.0 - long), ink, 5.0 if i % 5 == 0 else 3.0, true)
		if i % 5 == 0:
			on.draw_set_transform(middle, TAU * i / MARKS)
			ManagerSheet.text(on, str(i), Vector2(0, -164), "sign", 44, ink, HORIZONTAL_ALIGNMENT_CENTER, 90.0)
			on.draw_set_transform(Vector2.ZERO)


func _build_picture() -> void:
	const PAPER := Vector2(0.5, 0.75)
	_picture = pivot(Vector3(-0.31, 1.35, 0.525))
	var frame := pivot(Vector3(0.31, 0, 0.022), _picture)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.05, 0.86, 0.035), 0.008, Vector3(side * 0.28, 0, 0), "walnut", frame)
		rounded(Vector3(0.61, 0.05, 0.035), 0.008, Vector3(0, side * 0.405, 0), "walnut", frame)
		box(Vector3(0.008, 0.77, 0.008), Vector3(side * 0.253, 0, 0.016), "brass", frame)
		box(Vector3(0.514, 0.008, 0.008), Vector3(0, side * 0.379, 0.016), "brass", frame)
	box(Vector3(0.54, 0.8, 0.008), Vector3(0, 0, -0.012), "walnut", frame)
	ManagerParts.merge(frame)
	_paper = StandardMaterial3D.new()
	_paper.albedo_color = Color(0.3, 0.06, 0.06)
	_paper.roughness = 0.4
	var quad := QuadMesh.new()
	quad.size = PAPER
	quad.material = _paper
	part(quad, Vector3(0, 0, 0.002), frame)
	_frame = handle("Look behind the picture", Vector3(0.6, 0.86, 0.04), Vector3.ZERO, func(_by: Player) -> void: _move_picture(not _picture_open), frame)
	PosterArt.picture("row_f", self, func(picture: Texture2D) -> void:
		_paper.albedo_color = Color(0.92, 0.88, 0.8)
		_paper.albedo_texture = picture)


func _build_inside() -> void:
	_light = lamp(DOOR + Vector3(0, 0.16, 0.0), Color(1.0, 0.8, 0.52), 0.5, 0.9)
	_reel = handle("Take the film can", Vector3(0.36, 0.1, 0.34), Vector3(0, 1.165, 0.24), func(player: Player) -> void:
		Hands.of(player).take(program())
		sound("film_can", DOOR, -10.0)
		_show(_reel, false))
	var can := can_model()
	can.position.y = -0.04
	can.scale = Vector3.ONE * 0.9
	_reel.add_child(can)
	_key = handle("Take the brass key", Vector3(0.16, 0.07, 0.12), Vector3(0.12, 1.42, 0.22), func(player: Player) -> void:
		Hands.of(player).take(master_key())
		sound("button", DOOR, -12.0, 1.5)
		fact("master_key")
		_show(_key, false))
	var brass := key_model()
	brass.position = Vector3(0, -0.024, 0)
	brass.rotation.y = 0.5
	_key.add_child(brass)
	_letter = Document.new()
	_letter.name = "Letter"
	_letter.text = "theater/safe_letter"
	_letter.position = Vector3(-0.1, 1.393, 0.18)
	_letter.scale = Vector3.ONE
	_letter.rotation.y = 0.12
	add_child(_letter)


func _show(thing: Interactable, here: bool) -> void:
	thing.visible = here
	_allow(thing, here)


## A thing that is off must also not stand in the way of what is behind it.
func _allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0


## Turns the dial by one mark: 1 for left, -1 for right.
func tick(way: int) -> void:
	number = posmod(number + way, MARKS)
	_travel += way
	_still = 0.0
	if stage == NUMBERS.size(): # Off the last number, but only just.
		stage -= 1
		_travel = 1 + way
	elif stage > 0 and _travel * WAYS[stage] < -SLIP:
		stage = 0
		_travel = 0
	if _quiet <= 0.0:
		_quiet = 0.05
		sound("click", DOOR, -20.0, randf_range(1.5, 1.65))


## The dial has stopped somewhere. True if that was the next number.
func rest() -> bool:
	if stage >= NUMBERS.size() or number != NUMBERS[stage]:
		return false
	if stage > 0 and _travel * WAYS[stage] <= 0:
		return false
	stage += 1
	_travel = 0
	sound("switch", DOOR, -13.0, 0.55)
	return true


func try_handle() -> bool:
	rest()
	var turn := create_tween()
	if stage < NUMBERS.size():
		sound("switch", DOOR, -12.0, 0.8)
		turn.tween_property(_wheel, "rotation:z", -0.16, 0.07)
		turn.tween_property(_wheel, "rotation:z", 0.0, 0.16).set_trans(Tween.TRANS_BACK)
		return false
	fact("safe_open")
	sound("foley_ratchet", DOOR, -12.0, 0.8)
	turn.tween_property(_wheel, "rotation:z", -TAU * 0.6, 0.6).set_trans(Tween.TRANS_CUBIC)
	turn.tween_callback(func() -> void:
		_station.leave()
		_swing(true))
	return true


func _swing(open: bool) -> void:
	is_open = open
	sound("breaker" if open else "foley_door", DOOR, -10.0, 0.6 if open else 1.2)
	if not open: # The bolts stay drawn until the dial is spun.
		sound("creak", DOOR, -16.0, 0.7)
	_apply(0.9)


func _move_picture(open: bool) -> void:
	_picture_open = open
	sound("creak", _picture.position, -18.0, 1.3)
	_apply(0.8)


func _apply(seconds := 0.0) -> void:
	_light.visible = is_open
	_allow(_station, _picture_open and stage < NUMBERS.size() and not is_open)
	_allow(_pull, _picture_open and (is_open or stage == NUMBERS.size()))
	_pull.prompt = "Close the safe" if is_open else "Open the safe"
	_frame.prompt = "Close the picture" if _picture_open else "Look behind the picture"
	_allow(_frame, not is_open)
	_allow(_letter, is_open)
	var door := deg_to_rad(-118) if is_open else 0.0
	var frame := deg_to_rad(-150) if _picture_open else 0.0
	if seconds == 0.0:
		_door.rotation.y = door
		_picture.rotation.y = frame
		return
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_door, "rotation:y", door, seconds)
	tween.tween_property(_picture, "rotation:y", frame, seconds)


func _on_pressed(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"left"):
		tick(1)
	elif event.is_action_pressed(&"right"):
		tick(-1)
	elif event.is_action_pressed(&"interact"):
		try_handle()
	elif event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP:
				tick(1)
			MOUSE_BUTTON_WHEEL_DOWN:
				tick(-1)


func _process(delta: float) -> void:
	_quiet -= delta
	_shown = lerpf(_shown, angle_difference(_shown, TAU * number / MARKS) + _shown, 1.0 - exp(-22.0 * delta))
	_dial.rotation.z = _shown
	if not _station.in_use():
		return
	var push := _station.stick().x
	if absf(push) > 0.5: # Held down, it runs faster and faster.
		_held += delta
		if _held > 0.35:
			_next -= delta
			while _next <= 0.0:
				_next += 1.0 / clampf(8.0 + (_held - 0.35) * 14.0, 8.0, 34.0)
				tick(-1 if push > 0.0 else 1)
		return
	_held = 0.0
	_next = 0.0
	_still += delta
	if _still > REST and _still - delta <= REST:
		rest()


## The can from opening night. There is no film in it.
static func program() -> Held:
	var item := Held.new(PROGRAM, "Film can: Opening Night", Vector3(0.36, 0.05, 0.36))
	item.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(38), deg_to_rad(8), 0)), Vector3(0.2, -0.34, -0.55))
	item.mass = 0.8
	item.verb = "Open it"
	item.on_use = func(player: Player) -> void:
		Sounds.play(item, "film_can", Vector3.ZERO, -14.0, 1.2)
		ManagerParts.read(player, "theater/first_program")
	item.add_child(can_model())
	return item


static func can_model() -> Node3D:
	var root := Reels.can(Theater.UNLABELED)
	Blocks.add_mesh(root, "Label", Blocks.box_mesh(Vector3(0.2, 0.001, 0.09), "#c9b98f r0.9"), Vector3(0, 0.0452, 0))
	var label := Label3D.new()
	label.text = "THE HALCYON\nOpening Night"
	label.font = Lettering.font("typed")
	label.font_size = 40
	label.pixel_size = 0.00045
	label.modulate = Color(0.24, 0.08, 0.06)
	label.outline_size = 0
	label.shaded = true
	label.rotation.x = -PI / 2.0
	label.position.y = 0.0464
	root.add_child(label)
	return root


static func master_key() -> Held:
	var item := Held.new(KEY, "Brass master key", Vector3(0.05, 0.012, 0.12))
	item.mass = 0.1
	item.verb = "Read the tag"
	item.on_use = func(player: Player) -> void:
		Captions.say(player, "Every door in the house. The tag says: not the one behind the screen.")
	var model := key_model()
	model.rotation.y = PI / 2.0
	item.add_child(model)
	item.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(40), deg_to_rad(-24), deg_to_rad(20))), Vector3(0.13, -0.11, -0.32))
	return item


## Lying flat, its bow toward -x.
static func key_model() -> Node3D:
	var root := Node3D.new()
	var bow := PackedVector3Array()
	for i: int in 17:
		bow.append(Vector3(-0.045 + cos(TAU * i / 16) * 0.017, 0.004, sin(TAU * i / 16) * 0.013))
	Blocks.add_mesh(root, "Bow", Shapes.tube(bow, 0.0035, Blocks.material("brass")), Vector3.ZERO)
	Blocks.add_mesh(root, "Shank", Shapes.tube(PackedVector3Array([Vector3(-0.028, 0.004, 0), Vector3(0.052, 0.004, 0)]), 0.0038, Blocks.material("brass")), Vector3.ZERO)
	Blocks.add_mesh(root, "Collar", Blocks.box_mesh(Vector3(0.005, 0.011, 0.011), "brass"), Vector3(-0.022, 0.004, 0))
	for tooth: Vector3 in [Vector3(0.034, 0.014, 0.006), Vector3(0.042, 0.018, 0.005), Vector3(0.049, 0.011, 0.004)]:
		Blocks.add_mesh(root, "Tooth", Blocks.box_mesh(Vector3(tooth.z, 0.003, tooth.y), "brass"), Vector3(tooth.x, 0.004, tooth.y / 2.0))
	Blocks.add_mesh(root, "Tag", Blocks.box_mesh(Vector3(0.03, 0.001, 0.05), "#d8c79c r0.9"), Vector3(-0.075, 0.001, 0.018))
	ManagerParts.merge(root)
	return root


func capture() -> Dictionary:
	return {"number": number, "unlocked": stage == NUMBERS.size() or is_open, "open": is_open, "picture": _picture_open}


## What was taken finds its way back, unless it is still being carried.
func restore(state: Dictionary) -> void:
	number = int(state.get("number", number))
	stage = NUMBERS.size() if state.get("unlocked", false) else 0
	is_open = state.get("open", false)
	_picture_open = state.get("picture", false)
	_shown = TAU * number / MARKS
	_show(_reel, not Hands.has(self, PROGRAM))
	_show(_key, not Hands.has(self, KEY))
	_apply()
