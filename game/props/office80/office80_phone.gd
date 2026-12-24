extends Prop
## A desk telephone. Lift the handset, dial, and somebody answers. The numbers
## are in data/office80/phones.json. Now and then a phone rings by itself.

const TILT := -1.2275 # The face leans back 19.7 degrees from flat.
const FACE := Vector3(0, 0.0737, 0.036)
const PITCH := Vector2(0.0205, 0.0185)
const PAD := Vector2(0.034, 0.006)
const REST := Vector3(0, 0.112, -0.078)
const LINES_Y := -0.058
const EAR := Vector3(-0.168, -0.035, -0.25)
const JACK := Vector3(-0.1, 0.022, -0.035)
const MAYBE_RING := 5.0
const RINGS_APART := 420.0
const QUIET_START := 150.0
const NEAR := 5.5

static var _last_ring := -INF

## This phone's own number.
@export var extension := "118"
## Whether it may ring by itself while the player is near.
@export var can_ring := true

var is_lifted := false
var is_ringing := false
var digits := ""

var _station: PropStation
var _buttons: Office80Buttons
var _handset: Node3D
var _cord: Office80Cord
var _keys: MultiMeshInstance3D
var _lamps: Dictionary[String, MeshInstance3D] = {}
var _ear: AudioStreamPlayer3D
var _pip: AudioStreamPlayer3D
var _bell: AudioStreamPlayer3D
var _cue: Office80Cue
var _line := "1"
var _held := false
var _menu := 0 # Which visit to the menu, from 1. 0 means nobody is asking.
var _until_dialed := 0.0
var _from: Transform3D
var _to: Transform3D
var _moved := 1.0
var _since := 0.0


func _ready() -> void:
	Office80Calls.listen()
	_handset = pivot(REST)
	_handset.add_child(_make_handset())
	await FloorManager.breathe(self)
	_cord = Office80Cord.add_to(self, "cfc4a8")
	await FloorManager.breathe(self)
	var face := pivot(FACE)
	face.rotation.x = TILT
	_make_face(face)
	await FloorManager.breathe(self)
	_station = station("Use the phone", "", Vector3(0.25, 0.15, 0.25), Vector3(0, 0.075, 0),
			Vector3(0.0, 0.37, 0.25), Vector3(-0.01, 0.058, 0.02))
	_station.field_of_view = 41.0
	_station.wants_mouse = true
	_station.hint = "[0]-[9]  Dial     [Q]  Hang up"
	_buttons = Office80Buttons.add_to(self, FACE, TILT, _station)
	await FloorManager.breathe(self)
	for i: int in 12:
		_buttons.add(Office80Tones.PAD[i], _key_at(i) + Vector3(0, 0, 0.004), Vector2(0.0165, 0.0135))
	for i: int in 6:
		_buttons.add("hold" if i == 0 else "line%d" % i, Vector3(-0.0675 + i * 0.027, LINES_Y, 0.008), Vector2(0.022, 0.018))
	_buttons.chosen.connect(_on_button)
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_lift)
	_station.finished.connect(_put_back, CONNECT_DEFERRED)
	_ear = _speaker(-9.0, _handset)
	_pip = _speaker(-8.0, _handset)
	_bell = _speaker(0.0, self)
	_cue = Office80Cue.add_to(self, Voice.add_to(_handset, Vector3.ZERO, -3.0))
	_cue.voice.earshot = 2.0
	_pose(Transform3D(Basis.IDENTITY, REST))
	set_process(false)
	var clock := Timer.new()
	clock.wait_time = MAYBE_RING
	clock.autostart = true
	clock.timeout.connect(_maybe_ring)
	add_child(clock)


func _speaker(volume_db: float, parent: Node3D) -> AudioStreamPlayer3D:
	var speaker := AudioStreamPlayer3D.new()
	speaker.bus = Sounds.ROOM_BUS
	speaker.volume_db = volume_db
	speaker.unit_size = 4.0 if parent == self else 0.5
	speaker.max_distance = 26.0 if parent == self else 4.0
	parent.add_child(speaker)
	return speaker


## Lifting, dialing and hanging up

func _lift() -> void:
	is_lifted = true
	digits = ""
	Sounds.set_up()
	sound("office80_hook", REST, -8.0)
	_move(_at_ear())
	if is_ringing:
		_answer()
		return
	_line = "1"
	_light("line1", true)
	_cue.add([0.35, _dial_tone])


func _put_back() -> void:
	if not is_inside_tree(): # The whole floor went away.
		return
	_reset()
	is_lifted = false
	sound("office80_hook", REST, -6.0, 0.92)
	_move(Transform3D(Basis.IDENTITY, REST))
	for id: String in _lamps:
		_light(id, false)


## Everything on the line goes quiet.
func _reset() -> void:
	_cue.stop()
	_ear.stop()
	_ear.stream_paused = false
	_bell.stop()
	digits = ""
	_menu = 0
	_held = false
	_until_dialed = 0.0


func hang_up() -> void:
	_reset()
	sound("office80_hook", REST, -8.0, 0.92)
	_cue.add([0.45, _dial_tone])


func _dial_tone() -> void:
	_hear("loop_office80_dial_tone")


func _hear(id: String) -> void:
	_ear.stream = Sounds.stream(id)
	_ear.play()


func dial(digit: String) -> void:
	_pip.stream = Office80Tones.key(digit)
	_pip.play()
	_dip(digit)
	if _menu > 0:
		_choose(digit)
		return
	if _cue.is_running() or _held or _line != "1":
		return # Somebody is on the line, and hears a beep.
	if _ear.playing:
		_ear.stop()
	digits += digit
	_until_dialed = 1.3 if (Office80Calls.book().extensions as Dictionary).has(digits) else 3.2
	set_process(true)
	_follow(false)


func _follow(done: bool) -> void:
	var where := Office80Calls.route(digits, extension, done)
	if where.is_empty():
		return
	_until_dialed = 0.0
	connect_to(where)


## Rings somebody. `where` is what Office80Calls.route found.
func connect_to(where: String) -> void:
	digits = ""
	_ear.stop()
	var book := Office80Calls.book()
	var steps: Array = [0.5]
	match where:
		"wrong":
			steps += [_ring_out, 2.6, _click, book.wrong, _click, 0.6, _wrong_tone]
		"outside":
			var said := Office80Calls.next_call("outside", book.outside)
			steps += [_click, 0.5, _ring_out, 3.4] + _talk(said)
		"own":
			var turn := Office80Calls._count("own") % 3
			steps += [_ring_out, 2.6, _click, 0.4]
			steps += ["own_1"] if turn == 2 else [_listen_to_room, 6.6]
			steps += [_click, 0.8, _wrong_tone]
		"9":
			steps += [_click, 0.3]
			for line: String in ["time_1", "time_2", "time_3", "time_2", "time_2"]:
				steps += [line, _beep, 3.5]
			steps += [_click, _wrong_tone]
		"226":
			var seat := _station.player.seat if _station.player != null else null
			steps += [_ring_out, 1.2, _click, 0.4] + Office80Calls.ivy(seat != null) + [0.5, _click, 0.8, _wrong_tone]
		_:
			var calls: Array = book.extensions[where].calls
			var rings := 5 if calls.is_empty() else (where.to_int() % 2 + 1)
			var said: Array = [book.wrong] if calls.is_empty() else Office80Calls.next_call(where, calls)
			if said.is_empty():
				steps += [0.4, _busy_tone, 8.0, _wrong_tone]
			else:
				for i: int in rings:
					steps += [_ring_out, 3.6 if i < rings - 1 else 2.0]
				if String(said[0]).begins_with("services_menu"):
					steps += [_click, 0.3, said[0], _ask.bind(2 if said[0] == "services_menu2" else 1), 9.0, said[0], 9.0, _ask.bind(0), _click, _wrong_tone]
				else:
					steps += _talk(said)
			if where != "0":
				Office80Calls.called()
	Facts.put("office80.phoned", where, ["office80"])
	_cue.add(steps)


func _talk(lines: Array) -> Array:
	if lines.is_empty():
		return [_busy_tone, 8.0, _wrong_tone]
	return [_click, 0.35] + lines + [0.5, _click, 0.9, _wrong_tone]


func _ask(visit: int) -> void:
	_menu = visit


func _choose(digit: String) -> void:
	var menu: Dictionary = Office80Calls.book().menu
	var answers: Array = menu.get(digit, menu.other)
	var line: String = answers[_menu - 1]
	_cue.stop()
	if menu.has(digit):
		_menu = 0
		_cue.add([0.6, line, 0.4, _click, 0.8, _wrong_tone])
	else:
		_cue.add([0.4, line, 9.0, _ask.bind(0), _click, _wrong_tone])


func _ring_out() -> void:
	_hear("office80_ringback")


func _click() -> void:
	_hear("office80_connect")


func _beep() -> void:
	_hear("office80_beep")


func _busy_tone() -> void:
	_hear("office80_busy")


func _wrong_tone() -> void:
	_hear("office80_reorder")


func _listen_to_room() -> void:
	_hear("office80_someone")
	Captions.say(self, "(A room like this one. Somebody is standing in it.)", 5.0)


## Ringing by itself

func _maybe_ring() -> void:
	_since += MAYBE_RING
	if not can_ring or is_ringing or is_lifted or _since < QUIET_START:
		return
	if Time.get_ticks_msec() / 1000.0 - _last_ring < RINGS_APART or randf() > 0.06:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.station == null and player.global_position.distance_to(global_position) < NEAR:
		ring()


func ring() -> void:
	_last_ring = Time.get_ticks_msec() / 1000.0
	is_ringing = true
	_station.prompt = "Answer the phone"
	var steps: Array = []
	for i: int in 7:
		steps += [_ring_once, 0.5, _light.bind("line1", false), 0.4, _light.bind("line1", true), 0.5, _light.bind("line1", false), 0.4,
				_light.bind("line1", true), 0.5, _light.bind("line1", false), 1.8]
	steps.append(_stop_ringing)
	_cue.add(steps)


func _ring_once() -> void:
	Sounds.set_up()
	_bell.stream = Sounds.stream("office80_phone_ring")
	_bell.play()
	_light("line1", true)


func _stop_ringing() -> void:
	is_ringing = false
	_station.prompt = "Use the phone"


func _answer() -> void:
	_stop_ringing()
	_reset()
	_light("line1", true)
	var rings: Array = Office80Calls.book().rings
	var lines: Array = rings[Office80Calls._count("in") % rings.size()]
	var steps: Array = [0.7, _click]
	steps += [_listen_to_room, 6.8] if lines.is_empty() else lines
	_cue.add(steps + [0.5, _click, 0.9, _wrong_tone])


## Keys and line buttons

func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		hang_up()
		return
	var digit := Office80Buttons.digit_of(event)
	if not digit.is_empty():
		dial(digit)


func _on_button(id: String) -> void:
	if id.length() == 1:
		dial(id)
		return
	sound("office80_line_key", FACE, -10.0)
	if id == "hold":
		_hold(not _held)
	elif _held and id == "line1":
		_hold(false)
	else:
		_reset()
		_light("hold", false)
		_light("line" + _line, false)
		_line = id.right(1)
		_light(id, true)
		match _line: # Two of the other lines are in use.
			"3":
				_cue.add([0.3, _click, 0.4, "party_1", 0.6, _click, 0.6, _wrong_tone])
			"4":
				_cue.add([0.3, _hear.bind("loop_office80_strings"), 5.0, _ear.stop, 0.3, "holding_1", 0.4, _hear.bind("loop_office80_strings")])
			_:
				_line = "1" # A free line dials out like any other.
				_cue.add([0.35, _dial_tone])


func _hold(on: bool) -> void:
	_held = on
	_light("hold", on)
	if on:
		if _cue.is_running():
			_cue.hold(true)
		_hear("loop_office80_strings")
	else:
		_ear.stop()
		if _cue.is_running():
			_cue.hold(false)
		else:
			_dial_tone()


func _light(id: String, on: bool) -> void:
	if not _lamps.has(id):
		if not on:
			return
		var x := -0.0675 + (0 if id == "hold" else id.right(1).to_int()) * 0.027
		_lamps[id] = box(Vector3(0.0165, 0.0125, 0.001), Vector3(x, LINES_Y, 0.0088), "#ff5a3a g1.6" if id == "hold" else "#ffe2a0 g1.5", _buttons)
	_lamps[id].visible = on


func _key_at(i: int) -> Vector3:
	return Vector3(PAD.x + (i % 3 - 1) * PITCH.x, PAD.y + (1.5 - i / 3) * PITCH.y, 0.0045)


func _dip(digit: String) -> void:
	var i := Office80Tones.PAD.find(digit)
	var push := func(depth: float) -> void:
		_keys.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _key_at(i) - Vector3(0, 0, depth)))
	push.call(0.003)
	create_tween().tween_method(push, 0.003, 0.0, 0.1).set_delay(0.09)


## Moving the handset

func _process(delta: float) -> void:
	if _moved < 1.0:
		_moved = minf(_moved + delta / 0.42, 1.0)
		var way := smoothstep(0.0, 1.0, _moved)
		var at := _from.interpolate_with(_to, way)
		at.origin.y += sin(way * PI) * 0.03
		_pose(at)
	if _until_dialed > 0.0:
		_until_dialed -= delta
		if _until_dialed <= 0.0:
			_follow(true)
	if _moved >= 1.0 and _until_dialed <= 0.0:
		set_process(false)


func _at_ear() -> Transform3D:
	var view := global_transform.affine_inverse() * _station.view.global_transform
	return view * Transform3D(Basis.from_euler(Vector3(0.25, 0.35, PI / 2.0 - 0.12)), EAR)


func _move(to: Transform3D) -> void:
	_from = _handset.transform
	_to = to
	_moved = 0.0
	set_process(true)


## Puts the handset somewhere and lets the cord follow.
func _pose(at: Transform3D) -> void:
	_handset.transform = at
	var tail := at * Vector3(-0.112, -0.012, 0)
	var away := (at.basis * Vector3(-1, -0.4, 0.1)).normalized()
	var lift := clampf((tail.y - 0.1) * 0.6, 0.0, 0.2)
	var low := Vector3(tail.x - 0.02, 0.011, tail.z + 0.05).lerp(tail + away * 0.1, clampf(lift * 8.0, 0.0, 1.0))
	if lift < 0.01:
		low = Vector3(-0.2, -0.012, -0.085)
	_cord.bend(JACK, JACK + Vector3(-0.075, -0.025, 0.07 - lift * 0.3), low, tail)


static var _handset_mesh: ArrayMesh


func _make_handset() -> MeshInstance3D:
	if _handset_mesh == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var beige := Blocks.material("#cfc4a8 r0.5")
		var spine := PackedVector3Array()
		for i: int in 13:
			var x := (i - 6) / 6.0 * 0.083
			spine.append(Vector3(x, 0.012 - pow(absf(x) / 0.083, 3.0) * 0.007, 0))
		tool.append_from(Shapes.loose(Shapes.tube(spine, 0.0135, beige, 14)), 0, Transform3D(Basis.from_scale(Vector3(1, 0.92, 1.12)), Vector3.ZERO))
		for side: float in [-1.0, 1.0]:
			var cup := Shapes.lathe(PackedVector2Array([Vector2(0, -0.022), Vector2(0.019, -0.022), Vector2(0.021, -0.019), Vector2(0.0295, -0.019),
					Vector2(0.031, -0.016), Vector2(0.029, 0.0), Vector2(0.024, 0.011), Vector2(0.014, 0.0175), Vector2(0, 0.0185)]), beige, 28)
			tool.append_from(Shapes.loose(cup), 0, Transform3D(Basis(Vector3.BACK, side * 0.12), Vector3(side * 0.083, 0, 0)))
		tool.set_material(beige)
		_handset_mesh = tool.commit()
		var holes := SurfaceTool.new()
		holes.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side: float in [-1.0, 1.0]:
			for i: int in 7:
				var out := Vector3(cos(i * TAU / 6), 0, sin(i * TAU / 6)) * (0.0 if i == 6 else 0.009)
				var dot := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0017, 0), Vector2(0.0017, 0.002)]), null, 8)
				holes.append_from(Shapes.loose(dot), 0, Transform3D(Basis(Vector3.BACK, side * 0.12), Vector3(side * 0.083, 0, 0)) * Transform3D(Basis.IDENTITY, out + Vector3(0, -0.0228, 0)))
		holes.set_material(Blocks.material("#2a2522 r0.6"))
		holes.commit(_handset_mesh)
	var node := MeshInstance3D.new()
	node.mesh = _handset_mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


func _make_face(face: Node3D) -> void:
	_keys = MultiMeshInstance3D.new()
	_keys.multimesh = MultiMesh.new()
	_keys.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_keys.multimesh.mesh = _key_mesh()
	_keys.multimesh.instance_count = 12
	for i: int in 12:
		_keys.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _key_at(i)))
	_keys.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_keys.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_keys.visibility_range_end = 9.0
	face.add_child(_keys)
	const LETTERS: Array[String] = ["", "ABC", "DEF", "GHI", "JKL", "MNO", "PRS", "TUV", "WXY", "", "OPER", ""]
	var digits_words: Array = []
	for i: int in 12:
		var at := _key_at(i)
		digits_words.append([Office80Tones.PAD[i], 0.0092, at.x, at.y + (0.0008 if LETTERS[i].is_empty() else -0.0016)])
		if not LETTERS[i].is_empty():
			digits_words.append([LETTERS[i], 0.0036, at.x, at.y + 0.0042])
	Office80Print.add(face, Vector3(0, 0, 0.0078), digits_words, "#2a2522 r0.8", "bold", 4.0)
	var card: Array = [["VESPER MUTUAL", 0.0042, -0.0605, 0.0475]]
	var y := 0.0385
	var book: Dictionary = Office80Calls.book().extensions
	for number: String in book:
		if not String(book[number].name).is_empty():
			card.append([number, 0.0046, -0.0905, y, "left"])
			card.append([String(book[number].name).get_slice(",", 0), 0.0046, -0.0795, y, "left"])
			y -= 0.0061
	Office80Print.add(face, Vector3(0, 0, 0.0061), card, "#2a2522 r0.9", "sign", 2.5)
	Office80Print.add(face, Vector3(0, 0, 0.0061), [["EXT  " + extension, 0.006, PAD.x, 0.0565]], "#2a2522 r0.9", "sign", 3.0)
	var labels: Array = [["HOLD", 0.0036, -0.0675, LINES_Y + 0.0145]]
	for i: int in 5:
		labels.append(["26-%d" % (40 + i), 0.0036, -0.0405 + i * 0.027, LINES_Y + 0.0145])
	Office80Print.add(face, Vector3(0, 0, 0.0056), labels, "#3a2c22 r0.8", "bold", 3.0)


static var _key_shape: ArrayMesh


static func _key_mesh() -> ArrayMesh:
	if _key_shape == null:
		_key_shape = Blocks.rounded_mesh(Vector3(0.0155, 0.0125, 0.006), 0.0018, "#ece6d4 r0.45")
	return _key_shape
