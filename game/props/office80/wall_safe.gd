extends Prop
## A panel with a painting on hinges, and behind it the safe. What is inside was
## left for whoever is present.

const MIDDLE := Vector3(0, 1.5, 0.34)
const DOOR := 0.42
const DIAL := Vector3(0, 0.055, 0.045)
const PICTURE_TURN := -2.15
const DOOR_TURN := 1.85

var picture_open := false
var unlocked := false
var door_open := false
var lock := Office80Lock.new()

var _picture: Node3D
var _picture_handle: Interactable
var _door: Node3D
var _door_handle: Interactable
var _dial: Node3D
var _lever: Node3D
var _bolts: Node3D
var _station: PropStation
var _tape: Node3D
var _envelope: Node3D
var _punched := ""
var _shown := 0.0
var _held_for := 0.0
var _still := 0.0
var _resting := true


func _ready() -> void:
	remember()
	_make_door()
	_make_inside()
	_make_picture()
	_station = station("Turn the dial", "[A] [D] or wheel  Turn the dial     [Space]  Try the handle", Vector3(0.42, 0.42, 0.08), MIDDLE + Vector3(0, 0, 0.03),
			MIDDLE + Vector3(0, 0.05, 0.4), MIDDLE + Vector3(0, 0.012, 0))
	_station.field_of_view = 48.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: set_process(true))
	set_process(false)
	_pose(true)


func capture() -> Variant:
	return {"picture": picture_open, "unlocked": unlocked, "door": door_open, "punched": _punched}


func restore(state: Variant) -> void:
	picture_open = bool(state.get("picture", false))
	unlocked = bool(state.get("unlocked", false))
	door_open = bool(state.get("door", false)) and unlocked
	_punched = String(state.get("punched", ""))
	_pose(true)


func _make_picture() -> void:
	_picture = pivot(MIDDLE + Vector3(-0.375, 0, 0.012))
	var size := Vector2(0.62, 0.49)
	var canvas := QuadMesh.new()
	canvas.size = size
	canvas.material = Office80Brandt.canvas("golf")
	part(canvas, Vector3(0.375, 0, 0.024), _picture)
	box(Vector3(size.x + 0.05, size.y + 0.05, 0.012), Vector3(0.375, 0, 0.009), "#4a3a28 r0.9", _picture)
	# A gilded frame: the same molding cut four times.
	var molding := PackedVector2Array([Vector2(0, 0), Vector2(0.062, 0), Vector2(0.062, 0.018), Vector2(0.05, 0.034), Vector2(0.036, 0.03), Vector2(0.024, 0.04), Vector2(0.012, 0.028), Vector2(0, 0.026)])
	for side: int in 4:
		var long := (size.x if side % 2 == 0 else size.y) + (0.124 if side % 2 == 0 else 0.0)
		var bar := part(Shapes.prism(molding, long, Blocks.material("#a8843c r0.42 m0.8")), Vector3(0.375, 0, 0), _picture)
		var out := Vector3(0, 1, 0).rotated(Vector3.BACK, side * PI / 2.0)
		bar.basis = Basis(out, Vector3.BACK, out.cross(Vector3.BACK))
		bar.position += out * ((size.y if side % 2 == 0 else size.x) / 2.0)
	for y: float in [-0.18, 0.18]:
		cylinder(0.006, 0.05, Vector3(0.0, y, 0.004), Office80Brandt.BRASS, _picture)
	box(Vector3(0.12, 0.018, 0.002), Vector3(0.375, -0.277, 0.034), Office80Brandt.PLAQUE, _picture)
	words("SEVENTH HOLE", 0.011, Vector3(0.375, -0.277, 0.0356), Office80Brandt.ENGRAVED, "serif_bold", _picture)
	_picture_handle = handle("", Vector3(0.74, 0.61, 0.05), Vector3(0.375, 0, 0.02), func(_player: Player) -> void: _swing_picture(), _picture)


func _make_door() -> void:
	_door = pivot(MIDDLE + Vector3(DOOR / 2.0, 0, -0.055))
	var middle := Vector3(-DOOR / 2.0, 0, 0)
	var paint := "#6f7a66 r0.45"
	rounded(Vector3(DOOR - 0.006, DOOR - 0.006, 0.05), 0.008, middle + Vector3(0, 0, 0.02), paint, _door)
	rounded(Vector3(DOOR - 0.05, DOOR - 0.05, 0.05), 0.004, middle + Vector3(0, 0, -0.02), "#8c9088 r0.4 m0.7", _door)
	rounded(Vector3(DOOR - 0.06, DOOR - 0.06, 0.012), 0.005, middle + Vector3(0, 0, 0.046), "#667059 r0.42", _door)
	for y: float in [-0.13, 0.13]:
		cylinder(0.014, 0.07, Vector3(0, y, 0.035), "#8c9088 r0.35 m0.8", _door)
	var brass := Office80Brandt.BRASS
	var ring := lathe([Vector2(0, 0), Vector2(0.074, 0), Vector2(0.074, 0.004), Vector2(0.068, 0.009), Vector2(0, 0.009)], middle + DIAL + Vector3(0, 0, 0.004), "#2a2c28 r0.35 m0.6", _door)
	ring.rotation.x = PI / 2.0
	part(Shapes.prism(PackedVector2Array([Vector2(-0.005, 0.071), Vector2(0.005, 0.071), Vector2(0, 0.061)]), 0.003, Blocks.material("#f0ead8 r0.4")), middle + DIAL + Vector3(0, 0, 0.014), _door)
	box(Vector3(0.12, 0.026, 0.002), middle + Vector3(0, 0.162, 0.053), Office80Brandt.PLAQUE, _door)
	words("ALDERMAN SAFE CO.", 0.0105, middle + Vector3(0, 0.166, 0.0545), Office80Brandt.ENGRAVED, "serif_bold", _door)
	words("Fire. Theft. Time.", 0.007, middle + Vector3(0, 0.1555, 0.0545), Office80Brandt.ENGRAVED, "serif", _door)
	Office80Brandt.fuse(_door)

	_dial = pivot(middle + DIAL + Vector3(0, 0, 0.012), _door)
	var face := lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.058, 0.005), Vector2(0.034, 0.011), Vector2(0.031, 0.014), Vector2(0, 0.014)], Vector3.ZERO, "#15161a r0.3 m0.4", _dial)
	face.rotation.x = PI / 2.0
	var knob := lathe([Vector2(0.026, 0), Vector2(0.024, 0.012), Vector2(0.026, 0.026), Vector2(0.022, 0.031), Vector2(0, 0.031)], Vector3(0, 0, 0.012), "#8c9088 r0.3 m0.9", _dial)
	knob.rotation.x = PI / 2.0
	for i: int in 24:
		var rib := box(Vector3(0.0022, 0.0022, 0.022), Vector3(0, 0.0258, 0.026).rotated(Vector3.BACK, TAU * i / 24.0), "#6c7068 r0.35 m0.9", _dial)
		rib.rotation.z = TAU * i / 24.0
	for i: int in 100:
		var long := 0.008 if i % 10 == 0 else (0.006 if i % 5 == 0 else 0.0038)
		var way := Vector3(0, 0.0555 - long / 2.0, 0.0072).rotated(Vector3.BACK, -TAU * i / 100.0)
		way.z += 0.0048 * clampf((0.058 - way.length()) / 0.024, 0.0, 1.0)
		box(Vector3(0.0011 if i % 10 == 0 else 0.0007, long, 0.0012), way, "#f0ead8 r0.5", _dial).rotation.z = -TAU * i / 100.0
	Office80Brandt.fuse(_dial)
	for i: int in 10:
		var figure := words(str(i * 10), 0.0085, Vector3(0, 0.0405, 0.0138).rotated(Vector3.BACK, -TAU * i / 10.0), Color("f0ead8"), "sign", _dial)
		figure.rotation = Vector3(0, 0, -TAU * i / 10.0)
		figure.double_sided = false

	_lever = pivot(middle + Vector3(-0.0, -0.105, 0.052), _door)
	var hub := lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.022, 0.012), Vector2(0.014, 0.02), Vector2(0.012, 0.03), Vector2(0, 0.032)], Vector3.ZERO, brass, _lever)
	hub.rotation.x = PI / 2.0
	for i: int in 3:
		var way := Vector3(0, 1, 0).rotated(Vector3.BACK, TAU * i / 3.0)
		tube([way * 0.008 + Vector3(0, 0, 0.022), way * 0.05 + Vector3(0, 0, 0.026)], 0.0042, brass, _lever)
		ball(0.0085, way * 0.054 + Vector3(0, 0, 0.0265), brass, _lever)
	Office80Brandt.fuse(_lever)
	_bolts = pivot(middle + Vector3(-DOOR / 2.0 + 0.014, 0, -0.018), _door)
	for y: float in [-0.12, 0.0, 0.12]:
		cylinder(0.011, 0.05, Vector3(0, y, 0), "#b8bcb4 r0.2 m1", _bolts).rotation.z = PI / 2.0
	Office80Brandt.fuse(_bolts)
	_door_handle = handle("", Vector3(DOOR, DOOR, 0.1), middle + Vector3(0, 0, 0.03), func(_player: Player) -> void: _swing_door(), _door)


func _make_inside() -> void:
	var at := MIDDLE + Vector3(0, 0, -0.2)
	lamp(MIDDLE + Vector3(0, 0.13, -0.09), Color(1, 0.86, 0.62), 0.12, 0.5)
	var policy := Document.new()
	policy.name = "Policy"
	policy.text = "office80_brandt/policy_original"
	policy.lying = false
	add_child(policy)
	policy.position = at + Vector3(0.062, -0.030, -0.035)
	policy.rotation = Vector3(-0.16, 0.0, 0.0)
	_tape = pivot(at + Vector3(-0.115, -0.158, 0.06))
	_tape.rotation.y = 0.3
	_cassette(_tape)
	handle("Take the cassette", Vector3(0.12, 0.06, 0.09), Vector3(0, 0.02, 0), _take_tape, _tape)
	_envelope = pivot(at + Vector3(-0.1, -0.05, -0.02))
	_envelope.rotation = Vector3(-0.2, 0.12, 0.06)
	rounded(Vector3(0.135, 0.095, 0.003), 0.001, Vector3.ZERO, "#e9dfc6 r0.9", _envelope)
	part(Shapes.prism(PackedVector2Array([Vector2(-0.066, 0.047), Vector2(0.066, 0.047), Vector2(0, -0.002)]), 0.0006, Blocks.material("#dcd0b2 r0.9")), Vector3(0, 0, -0.002), _envelope)
	var name_line := words("whoever is\npresent", 0.021, Vector3(0, 0, 0.0022), Office80Brandt.HAND, "hand", _envelope)
	name_line.line_spacing = -18.0
	handle("Open the envelope", Vector3(0.14, 0.1, 0.03), Vector3.ZERO, _open_envelope, _envelope)


static func _cassette(home: Node3D) -> void:
	var maker := Prop.new()
	home.add_child(maker)
	maker.collision_layer = 0
	maker.rounded(Vector3(0.1, 0.012, 0.064), 0.002, Vector3(0, 0.006, 0), "#2a2522 r0.35", maker)
	maker.box(Vector3(0.088, 0.0006, 0.04), Vector3(0, 0.0123, -0.006), "#ece6d4 r0.9", maker)
	maker.box(Vector3(0.088, 0.0007, 0.006), Vector3(0, 0.0123, -0.022), "#b5562a r0.7", maker)
	maker.box(Vector3(0.036, 0.0009, 0.012), Vector3(0, 0.0124, 0.002), "#14110f r0.2", maker)
	for side: float in [-1.0, 1.0]:
		maker.cylinder(0.0055, 0.0012, Vector3(side * 0.021, 0.0126, 0.002), "#d8d2c0 r0.5", maker)
	Office80Brandt.fuse(maker)


func _take_tape(player: Player) -> void:
	var tape := Held.new(&"office80_tape:brandt_6", "Unlabeled cassette", Vector3(0.1, 0.014, 0.064))
	_cassette(tape)
	tape.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.25, 0)), Vector3(0.13, -0.15, -0.36))
	_tape.hide()
	(_tape.find_children("*", "Interactable", true, false)[0] as Interactable).collision_layer = 0
	sound("click", _tape.position, -10.0, 0.8)
	Hands.of(player).take(tape)


func _open_envelope(player: Player) -> void:
	if _punched.is_empty():
		var now := Time.get_datetime_dict_from_system()
		var days: Array[String] = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
		var months: Array[String] = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
		_punched = "%s %s %d|%d:%02d %s" % [days[now.weekday], months[int(now.month) - 1], now.day, (int(now.hour) + 11) % 12 + 1, now.minute, "AM" if int(now.hour) < 12 else "PM"]
		Captions.say(self, "A time card, for today. Somebody already punched you in.")
	sound("page", _envelope.position, -6.0)
	var card := OfficePaper.make(time_card(_punched))
	card.title = "Time card"
	card.data["time_card"] = _punched
	Hands.of(player).take(card)


static func time_card(punched: String) -> Dictionary:
	return {"name": "time card", "style": "typed", "size": [0.1, 0.19], "pages": [[
		{"title": "TIME CARD", "center": true}, {"small": "VESPER MUTUAL ASSURANCE CO.", "center": true}, {"line": true},
		{"text": "Name", "points": 34}, {"hand": "whoever is present", "points": 74}, {"line": true},
		{"text": "Dept.  Records Division", "points": 38}, {"text": "No.  26", "points": 38}, {"gap": 24}, {"line": true},
		{"text": punched.get_slice("|", 0), "points": 60}, {"gap": 10},
		{"text": "IN      " + punched.get_slice("|", 1), "points": 60}, {"gap": 10}, {"text": "OUT", "points": 60}, {"gap": 40}, {"line": true},
		{"small": "Employees who do not punch out are considered present."}, {"gap": 20}, {"hand": "Approved.  I.V.", "points": 64}]]}


func _swing_picture() -> void:
	if picture_open and door_open:
		Captions.say(self, "The safe door is in the way.", 1.5)
		return
	picture_open = not picture_open
	sound("office80_desk_drawer_open" if picture_open else "office80_desk_drawer_close", MIDDLE, -12.0, 1.4)
	_pose()


func _swing_door() -> void:
	door_open = not door_open
	sound("office80_safe_door", MIDDLE, -5.0, 1.0 if door_open else 1.1)
	if not door_open:
		get_tree().create_timer(1.0, false).timeout.connect(func() -> void: sound("office80_safe_locked", MIDDLE, -6.0, 0.7))
	_pose()


func _pose(instant := false) -> void:
	_picture_handle.prompt = "Close the picture" if picture_open else "Swing the picture aside"
	_door_handle.prompt = "Close the safe" if door_open else "Open the safe"
	_allow(_station, picture_open and not unlocked)
	_allow(_door_handle, unlocked)
	_bolts.position.x = -DOOR + 0.014 + (0.034 if unlocked else 0.0)
	var picture_turn := PICTURE_TURN if picture_open else 0.0
	var door_turn := DOOR_TURN if door_open else 0.0
	if instant:
		_picture.rotation.y = picture_turn
		_door.rotation.y = door_turn
		return
	Office80Brandt.ease_in(_picture, ^"rotation:y", picture_turn, 0.9)
	Office80Brandt.ease_in(_door, ^"rotation:y", door_turn, 1.5)


func _allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		_try_handle()
		return
	var way := Office80Brandt.step_of(event)
	if way != 0:
		_held_for = 0.0
		_click(way)


func _click(way: int) -> void:
	var caught := lock.turn(way)
	_still = 0.0
	_resting = false
	sound("office80_dial_catch" if caught else "office80_dial_tick", MIDDLE, -7.0 if caught else -15.0, randf_range(0.95, 1.05))


func _process(delta: float) -> void:
	var push := _station.stick().x
	if absf(push) > 0.5:
		_held_for += delta
		if _held_for > 0.28: # Then it runs, faster and faster.
			var before := _held_for - delta
			var rate := func(t: float) -> float: return 12.0 * (t - 0.28) + 9.0 * pow(t - 0.28, 2.0)
			for i: int in floori(rate.call(_held_for)) - floori(maxf(rate.call(before), 0.0)) if before > 0.28 else 0:
				_click(signi(roundi(push)))
	else:
		_held_for = 0.0
	_still += delta
	if _still > 0.55 and not _resting:
		_resting = true
		if lock.rest():
			sound("office80_dial_catch", MIDDLE, -7.0)
	var goal := lock.number / 100.0 * TAU
	_shown = lerp_angle(_shown, goal, 1.0 - exp(-30.0 * delta))
	_dial.rotation.z = _shown
	if not _station.in_use() and absf(angle_difference(_shown, goal)) < 0.001:
		set_process(false)


func _try_handle() -> void:
	if not lock.opens():
		sound("office80_safe_locked", MIDDLE, -4.0)
		var budge := create_tween()
		budge.tween_property(_lever, "rotation:z", -0.13, 0.07)
		budge.tween_property(_lever, "rotation:z", 0.0, 0.16)
		return
	unlocked = true
	Facts.put("office80.safe_open")
	sound("office80_safe_bolts", MIDDLE, 0.0)
	var turn := create_tween().set_trans(Tween.TRANS_SINE)
	turn.tween_property(_lever, "rotation:z", -TAU / 3.0, 0.45)
	turn.parallel().tween_property(_bolts, "position:x", -DOOR + 0.048, 0.45)
	turn.tween_interval(0.25)
	turn.tween_callback(func() -> void:
		_station.leave()
		_swing_door())
