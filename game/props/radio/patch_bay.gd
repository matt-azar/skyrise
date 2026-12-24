extends Prop
## Sixteen jacks and five cords. Pick one jack, then another. Most routes do
## little things to the station. One was penciled in by hand.

const FRONT := 0.26
const PANEL := Vector3(0, 1.36, FRONT)
const GAP := 0.118
const ROW := 0.13
const SOURCES: Array[String] = ["DECK A", "DECK B", "CART", "MIC", "PHONES", "NEWS", "LIBRARY", "52"]
const PLACES: Array[String] = ["ON AIR", "MONITOR", "LOBBY", "DRAMA", "LINE 4", "SPARE", "GROUND", "?"]
const COLORS: Array[String] = ["#c8582c r0.5", "#1f6a6c r0.5", "#e0b050 r0.5", "#e8dcc0 r0.5", "#7a2a22 r0.5"]
const FAR := {"LOBBY": Vector3(-7.5, 2.4, 6.6), "DRAMA": Vector3(4, 2.4, -5.4)}
const HOLDING := "[A] [D] [W] [S]  Choose a jack     [Space]  Plug in     [Q]  Let go"
const IDLE := "[A] [D] [W] [S]  Choose a jack     [Space]  Take a cord     [Q]  Pull them all"

## Pairs of jacks, counted along the top row and then the bottom one.
var cords: Array = []
var cursor := 0
## The jack at the first end of the cord in hand, or -1.
var held := -1

var _station: PropStation
var _ring: MeshInstance3D
var _strung: Node3D
var _loose: Node3D
var _speaker: RadioCopy
var _voice: Voice
var _lamp: StandardMaterial3D
var _monitored := ""
var _next := 0.0
var _visits := 0


func _ready() -> void:
	remember()
	BackRoomArt.add(self, Vector2i(1200, 420), Vector2(1.0, 0.35), PANEL + Vector3(0, 0, 0.002), _paint_panel, 0.12)
	_strung = pivot(Vector3.ZERO)
	_loose = pivot(Vector3.ZERO)
	_ring = part(Shapes.lathe(PackedVector2Array([Vector2(0.018, 0), Vector2(0.024, 0), Vector2(0.024, 0.004), Vector2(0.018, 0.004), Vector2(0.018, 0)]),
			Blocks.material("#ffb04a g2.2")), Vector3.ZERO)
	_ring.rotation.x = PI / 2.0
	_ring.hide()
	_speaker = RadioCopy.new()
	Sounds.set_up()
	_speaker.bus = Sounds.ROOM_BUS
	_speaker.unit_size = 2.0
	_speaker.max_distance = 9.0
	_speaker.volume_db = -4.0
	_speaker.position = Vector3(-0.32, 1.72, FRONT)
	add_child(_speaker)
	_voice = Voice.add_to(self, _speaker.position, -4.0)
	_lamp = Blocks.paint("#4a2010 r0.3").duplicate() as StandardMaterial3D
	_lamp.emission_enabled = true
	_lamp.emission = Color("ffb04a")
	_lamp.emission_energy_multiplier = 0.0
	var bulb := ball(0.012, Vector3(0.46, 1.72, FRONT + 0.002), "#4a2010 r0.3")
	(bulb.mesh as ArrayMesh).surface_set_material(0, _lamp)
	_station = station("Use the patch bay", IDLE, Vector3(1.02, 0.4, 0.14), PANEL + Vector3(0, 0, 0.05), PANEL + Vector3(0, 0.1, 0.78), PANEL + Vector3(0, -0.03, 0))
	_station.began.connect(func() -> void:
		_ring.show()
		_move(0, 0))
	_station.finished.connect(func() -> void:
		_ring.hide()
		_let_go())
	_station.pressed.connect(_on_pressed)


func capture() -> Variant:
	return cords


func restore(state: Variant) -> void:
	cords.clear()
	for pair: Array in state:
		cords.append([int(pair[0]), int(pair[1])])
	_string_cords()
	_listen_in()


static func label(jack: int) -> String:
	return SOURCES[jack] if jack < 8 else PLACES[jack - 8]


## Which cord is in a jack, or -1.
func cord_in(jack: int) -> int:
	for i: int in cords.size():
		if jack in cords[i]:
			return i
	return -1


## What using a jack does: takes a cord out, starts one, or plugs in its end.
func touch(jack: int) -> void:
	var there := cord_in(jack)
	if there >= 0:
		cords.remove_at(there)
		sound("radio_patch_out", _at(jack), -4.0)
		_string_cords()
		_listen_in()
	elif held < 0:
		if cords.size() >= COLORS.size():
			Captions.say(self, "Out of cords.")
			return
		held = jack
		sound("radio_patch_in", _at(jack), -6.0, 1.2)
	elif held != jack:
		var pair: Array = [mini(held, jack), maxi(held, jack)]
		held = -1
		cords.append(pair)
		sound("radio_patch_in", _at(jack), -2.0)
		_string_cords()
		_connect(pair[0], pair[1])
	_show_loose()
	_station.say_hint(HOLDING if held >= 0 else IDLE)


func _on_pressed(event: InputEvent) -> void:
	var step := Vector2i(int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left")),
			int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward")))
	if step != Vector2i.ZERO:
		_move(step.x, step.y)
	elif event.is_action_pressed(&"fire"):
		touch(cursor)
	elif event.is_action_pressed(&"extra"):
		if held >= 0:
			_let_go()
			_station.say_hint(IDLE)
		elif not cords.is_empty():
			cords.clear()
			sound("radio_patch_out", PANEL, -2.0, 0.8)
			_string_cords()
			_listen_in()


func _move(across: int, down: int) -> void:
	cursor = posmod(cursor % 8 + across, 8) + 8 * posmod(cursor / 8 + down, 2)
	_ring.position = _at(cursor) + Vector3(0, 0, 0.004)
	if across != 0 or down != 0:
		sound("click", _ring.position, -22.0, 1.5)
	_show_loose()


func _let_go() -> void:
	held = -1
	_show_loose()


static func _at(jack: int) -> Vector3:
	return PANEL + Vector3((jack % 8 - 3.5) * GAP, ROW / 2.0 if jack < 8 else -ROW / 2.0, 0)


## Small things happen, depending on what was joined to what.
func _connect(from: int, to: int) -> void:
	fact("patch:%s-%s" % [label(from), label(to)])
	if to < 8 or from >= 8: # Two sources, or two places.
		sound("radio_patch_in", _at(to), -8.0, 0.55)
		Captions.say(self, "They have nothing to say to each other.")
		return
	match label(to):
		"ON AIR":
			_drop_out()
		"LOBBY", "DRAMA":
			_pop_far(FAR[label(to)])
		"LINE 4":
			_call_line_4()
		"GROUND":
			sound("radio_plate_on", _at(to), -16.0, 1.6)
		"SPARE":
			sound("radio_patch_in", _at(to), -8.0, 1.5)
	_listen_in()


## The station loses a fraction of a second.
func _drop_out() -> void:
	var bus := AudioServer.get_bus_index(RadioAir.AIR_BUS)
	if bus < 0:
		return
	var tween := create_tween()
	for quiet: float in [-40.0, 0.0, -40.0, 0.0]:
		tween.tween_callback(func() -> void: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(RadioAir.AIR_BUS), quiet))
		tween.tween_interval(0.11)


func _exit_tree() -> void:
	var bus := AudioServer.get_bus_index(RadioAir.AIR_BUS)
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, 0.0)


func _pop_far(at: Vector3) -> void:
	var floors := FloorManager.containing(self)
	if floors != null:
		await get_tree().create_timer(0.3, false).timeout
		Sounds.play(floors.floor_root, "radio_patch_in", at, 6.0, 0.7)


func _call_line_4() -> void:
	sound("radio_far_phone", _speaker.position, -10.0)
	await get_tree().create_timer(5.0, false).timeout
	if _joined("LINE 4") != "":
		_voice.speak("radio_waves/line_4")


## What is patched to a place in the bottom row, or "".
func _joined(place: String) -> String:
	var there := cord_in(8 + PLACES.find(place))
	return label(cords[there][0]) if there >= 0 and cords[there][0] < 8 else ""


## Works out what the rack's own speaker should be playing.
func _listen_in() -> void:
	var wanted := _joined("MONITOR")
	if _joined("?") == "52":
		wanted = "?"
	if wanted == _monitored:
		return
	_monitored = wanted
	_speaker.stop()
	_speaker.stream = null
	_speaker.pitch_scale = 1.0
	_next = 0.0
	_visits = 0
	_lamp.emission_energy_multiplier = 0.0 if wanted.is_empty() else 2.5


func _process(delta: float) -> void:
	if _monitored.is_empty():
		return
	if SOURCES.find(_monitored) in range(0, 5):
		var channel: int = {"DECK A": RadioAir.Channel.DECK_A, "DECK B": RadioAir.Channel.DECK_B, "CART": RadioAir.Channel.CART,
				"MIC": RadioAir.Channel.MIC, "PHONES": RadioAir.Channel.PHONE}[_monitored]
		_speaker.follow(RadioAir.on(self), 0.0, false, channel)
		return
	_next -= delta
	if _next > 0.0:
		return
	match _monitored:
		"NEWS":
			sound("printer", _speaker.position, -16.0, 1.2)
			_next = randf_range(5.0, 9.0)
		"LIBRARY":
			sound("page", _speaker.position, -10.0, randf_range(0.8, 1.0))
			_next = randf_range(3.0, 8.0)
		"52":
			sound("step_hard_%d" % randi_range(0, 7), _speaker.position, -12.0, 0.8)
			_next = randf_range(0.6, 0.8)
		"?":
			_visits += 1
			if _visits % 3 == 0:
				_voice.speak("radio_waves/room_52")
				_next = 14.0
				return
			_speaker.stream = Sounds.stream("radio_other_room")
			_speaker.play()
			if _station.in_use() or _visits == 1:
				Captions.say(self, "A door. Someone crosses a hard floor and sits down.", 7.0)
			_next = _speaker.stream.get_length() + 5.0


func _string_cords() -> void:
	for old: Node in _strung.get_children():
		old.queue_free()
	for i: int in cords.size():
		_hang(_at(cords[i][0]), _at(cords[i][1]), COLORS[(int(cords[i][0]) + int(cords[i][1])) % COLORS.size()], 0.09 + 0.035 * i, _strung)


func _show_loose() -> void:
	for old: Node in _loose.get_children():
		old.queue_free()
	if held >= 0:
		_hang(_at(held), _at(cursor) + Vector3(0.0, -0.01, 0.05), COLORS[cords.size() % COLORS.size()], 0.12, _loose)


func _hang(from: Vector3, to: Vector3, material: String, sag: float, parent: Node3D) -> void:
	for end: Vector3 in [from, to]:
		cylinder(0.0085, 0.045, end + Vector3(0, 0, 0.022), material, parent).rotation.x = PI / 2.0
	var path: Array[Vector3] = [from + Vector3(0, 0, 0.04)]
	for i: int in 13:
		var along := i / 12.0
		var drop := 4.0 * along * (1.0 - along)
		path.append(from.lerp(to, along) + Vector3(0, -sag * drop, 0.055 + 0.03 * drop))
	path.append(to + Vector3(0, 0, 0.04))
	tube(path, 0.0045, material, parent)


func _paint_panel(canvas: Control) -> void:
	canvas.draw_rect(Rect2(0, 0, 1200, 420), Color("23201d"))
	var center := Vector2(600, 210)
	for jack: int in 16:
		var at := center + Vector2((jack % 8 - 3.5) * GAP, -ROW / 2.0 if jack < 8 else ROW / 2.0) * 1200.0
		canvas.draw_circle(at, 21, Color("a8a294"))
		canvas.draw_circle(at, 14, Color("5e5a52"))
		canvas.draw_circle(at, 8, Color("080706"))
		var tag := at + Vector2(0, -56 if jack < 8 else 56)
		var penciled := label(jack) in ["52", "?"]
		canvas.draw_rect(Rect2(tag - Vector2(62, 19), Vector2(124, 38)), Color("efe6cc") if penciled else Color("d9cba6"))
		BackRoomArt.write(canvas, label(jack), tag, 44 if penciled else 23, Color("55524c") if penciled else Color("2a201a"), "hand" if penciled else "sign")
	BackRoomArt.write(canvas, "SOURCES", Vector2(600, 30), 22, Color("d08a4a"), "round")
	BackRoomArt.write(canvas, "PLACES", Vector2(600, 392), 22, Color("d08a4a"), "round")
