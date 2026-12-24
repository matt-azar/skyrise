extends Prop
## A portable radio. Turn the needle to find four stations among the static, or
## play the cassette somebody left in it. Stations are in data/office80/radio.json.

const DATA := "res://data/office80/radio.json"
const DIAL := Vector3(-0.007, 0.1657, 0.0556)
const DIAL_LONG := 0.186
const REACH := 0.026 # How far along the dial a station can still be heard.
const TUNE_SPEED := 0.16
const SOURCES: Array[String] = ["FM", "AM", "TAPE"]
const LIT := "#ffb450 g0.75"
const UNLIT := "#6a5636 r0.4"

@export var on := false
## FM, AM or TAPE.
@export var source := "FM"
## Where the needle stands, from 0 to 1.
@export var dial := 0.185
@export var volume := 0.7

static var _radio: Dictionary = {}

var _station: PropStation
var _buttons: Office80Buttons
var _music: AudioStreamPlayer3D
var _static: AudioStreamPlayer3D
var _cue: Office80Cue
var _heard: Dictionary = {}
var _needle: MeshInstance3D
var _window: MeshInstance3D
var _lamp: MeshInstance3D
var _trace: MeshInstance3D
var _scales: Dictionary[String, MeshInstance3D] = {}
var _tuner: Node3D
var _louder: Node3D
var _slide: MeshInstance3D
var _reels: Array[Node3D] = []


func _ready() -> void:
	remember()
	_build()
	_music = loop("loop_office80_pop", Vector3(0, 0.1, 0.05), 0.0, 22.0)
	_static = loop("loop_office80_static", Vector3(0, 0.1, 0.05), 0.0, 14.0)
	_cue = Office80Cue.add_to(self, Voice.add_to(self, Vector3(0, 0.1, 0.05)))
	_cue.voice.max_distance = 16.0
	_station = station("Use the radio", "[A] [D]  Tune     [W] [S]  Volume     [Space]  On, off     [Q]  FM, AM, tape",
			Vector3(0.53, 0.27, 0.16), Vector3(0, 0.13, 0), Vector3(0, 0.24, 0.52), Vector3(0, 0.115, 0))
	_station.field_of_view = 45.0
	_station.wants_mouse = true
	_station.pressed.connect(_on_pressed)
	_station.began.connect(set_process.bind(true))
	_buttons = Office80Buttons.add_to(self, Vector3.ZERO, 0.0, _station)
	_buttons.steers = false
	for i: int in 31:
		_buttons.add("at:%d" % i, DIAL + Vector3((i / 30.0 - 0.5) * DIAL_LONG, 0, 0.0025), Vector2(0.0062, 0.018))
	_buttons.add("volume", Vector3(0.0617, 0.1359, 0.0615), Vector2(0.021, 0.021))
	_buttons.add("band", Vector3(-0.09, 0.1359, 0.057), Vector2(0.05, 0.014))
	for i: int in 6:
		_buttons.add("key%d" % i, Vector3(0.0227 + i * 0.0155, 0.0205, 0.0637), Vector2(0.0135, 0.022))
	_buttons.chosen.connect(_on_button)
	_show()
	tune()


static func data() -> Dictionary:
	if _radio.is_empty():
		_radio = Building.read_json(DATA)
	return _radio


func capture() -> Variant:
	return {"on": on, "source": source, "dial": dial, "volume": volume}


func restore(state: Variant) -> void:
	on = state.on
	source = state.source
	dial = state.dial
	volume = state.volume
	_show()
	tune()


## What the needle is on: the station and how clearly it comes in, from 0 to 1.
static func receive(band: String, needle: float) -> Dictionary:
	var ends: Array = (data().bands as Dictionary).get(band, [0, 1])
	for station_data: Dictionary in data().stations:
		if station_data.band != band:
			continue
		var place: float = (float(station_data.at) - ends[0]) / (float(ends[1]) - ends[0])
		var clear := clampf(1.3 - 1.3 * absf(needle - place) / REACH, 0.0, 1.0)
		if clear > 0.0:
			return {"station": station_data, "clear": clear}
	return {}


## Makes what is heard match the knobs.
func tune() -> void:
	set_process(on or _station.in_use())
	if not on:
		_silence()
		_static.stop()
		return
	var found := receive(source, dial)
	if source == "TAPE":
		found = {"station": {"sound": data().tape}, "clear": 1.0}
	var clear: float = found.get("clear", 0.0)
	var loud := volume * volume
	_static.volume_db = linear_to_db(maxf(loud * (1.0 - clear) * 0.5, 0.0001))
	if clear >= 1.0:
		_static.stop()
	elif not _static.playing:
		Sounds.set_up()
		_static.play()
	var station_data: Dictionary = found.get("station", {})
	if station_data != _heard:
		_silence()
		_heard = station_data
		if station_data.has("sound"):
			_music.stream = Sounds.stream(station_data.sound)
			Sounds.set_up()
			# A station plays on whether or not anybody listens.
			_music.play(fmod(Time.get_ticks_msec() / 1000.0, _music.stream.get_length()))
		elif station_data.has("lines"):
			_music.stream = Sounds.stream("office80_chimes")
			_go_on_air()
	_music.volume_db = linear_to_db(maxf(loud * clear, 0.0001)) + (-5.0 if _heard.has("sound") else -10.0)
	_cue.voice.volume_db = linear_to_db(maxf(loud * clear, 0.0001)) + 2.0
	_cue.voice.earshot = 0.0 if clear < 0.6 or volume < 0.1 else 4.0


func _go_on_air() -> void:
	var steps: Array = [0.4]
	for step: Variant in _heard.lines:
		if step is String and step == "chimes":
			steps += [_music.play, 5.2]
		else:
			steps.append(step)
	_cue.add(steps + [_go_on_air])


func _silence() -> void:
	_heard = {}
	_cue.stop()
	_music.stop()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		_choose(SOURCES[(SOURCES.find(source) + 1) % SOURCES.size()])
	elif event.is_action_pressed(&"fire"):
		_power()
	elif event is InputEventMouseButton and event.is_pressed():
		var wheel := (event as InputEventMouseButton).button_index
		if wheel == MOUSE_BUTTON_WHEEL_UP or wheel == MOUSE_BUTTON_WHEEL_DOWN:
			_turn_needle(0.006 if wheel == MOUSE_BUTTON_WHEEL_UP else -0.006)


func _on_button(id: String) -> void:
	if id.begins_with("at:"):
		var goal := id.get_slice(":", 1).to_int() / 30.0
		# Settle on a station that is close by, as fingers do.
		for step: int in 13:
			var near := goal + (step - 6) * 0.003
			if receive(source, near).get("clear", 0.0) >= 1.0:
				goal = near
				break
		var from := dial
		create_tween().tween_method(func(to: float) -> void: _turn_needle(to - dial), from, goal, 0.25 + absf(goal - from))
	elif id == "volume":
		volume = 0.25 if volume >= 0.99 else minf(volume + 0.25, 1.0)
		_show()
		tune()
	elif id == "band":
		_choose("AM" if source == "FM" else "FM")
	else:
		sound("office80_tape_key", Vector3(0.06, 0.02, 0.06), -8.0)
		match id: # Record, play, rewind, forward, stop, pause.
			"key0", "key5":
				Captions.say(self, "It will not record over this one." if id == "key0" else "The key is worn smooth. It does nothing now.")
			"key1":
				_choose("TAPE")
				if not on:
					_power()
			"key2", "key3":
				if source == "TAPE" and on:
					sound("office80_tape_stop", Vector3(0.06, 0.02, 0.06), -10.0)
					_music.play(fmod(_music.get_playback_position() + (12.0 if id == "key3" else _music.stream.get_length() - 12.0), _music.stream.get_length()))
			"key4":
				_choose("FM")


func _power() -> void:
	on = not on
	sound("office80_line_key", Vector3(0.1, 0.136, 0.06), -8.0)
	_show()
	tune()


func _choose(new_source: String) -> void:
	if source == new_source:
		return
	source = new_source
	sound("office80_tape_key" if source == "TAPE" else "office80_line_key", Vector3(-0.1, 0.136, 0.06), -10.0)
	_show()
	tune()


func _turn_needle(amount: float) -> void:
	dial = clampf(dial + amount, 0.0, 1.0)
	_show()
	tune()


func _process(delta: float) -> void:
	var stick := _station.stick()
	if stick.x != 0.0 and source != "TAPE":
		# Slower across a station, so it is easy to stop there.
		_turn_needle(stick.x * TUNE_SPEED * delta * (0.35 if receive(source, dial).get("clear", 0.0) > 0.5 else 1.0))
	if stick.y != 0.0:
		volume = clampf(volume - stick.y * delta * 0.6, 0.0, 1.0)
		_show()
		tune()
	if not on:
		if not _station.in_use():
			set_process(false)
		return
	var busy := _music.playing or _cue.voice.is_speaking()
	var level := (0.3 + 0.7 * absf(sin(Time.get_ticks_msec() * 0.011) * sin(Time.get_ticks_msec() * 0.0047))) if busy else 0.08
	_trace.scale.y = lerpf(_trace.scale.y, level * volume + 0.03, 1.0 - exp(-18.0 * delta))
	if source == "TAPE":
		for reel: Node3D in _reels:
			reel.rotate_z(-2.2 * delta)


func _show() -> void:
	_window.material_override = Blocks.material(LIT if on and source != "TAPE" else UNLIT)
	_needle.position.x = DIAL.x + (dial - 0.5) * DIAL_LONG
	for band: String in _scales:
		_scales[band].visible = band == source or (source == "TAPE" and band == "FM")
	_lamp.visible = on
	_trace.visible = on
	_tuner.rotation.z = -dial * TAU * 1.5
	_louder.rotation.z = 2.4 - volume * 4.8
	_slide.position.x = -0.107 + SOURCES.find(source) * 0.0165


func _build() -> void:
	_window = box(Vector3(DIAL_LONG + 0.014, 0.0195, 0.0008), DIAL, UNLIT)
	for band: String in ["FM", "AM"]:
		var ends: Array = data().bands[band]
		var print_out: Array = [[band, 0.0062, -DIAL_LONG / 2.0 - 0.0005, -0.0075, "left"]]
		for i: int in 11:
			var x := (i / 10.0 - 0.5) * DIAL_LONG * 0.98
			print_out.append(["|", 0.004 if i % 2 else 0.006, x, 0.0032])
			if i % 2 == 0 and i > 0:
				var figure := lerpf(ends[0], ends[1], i / 10.0)
				print_out.append([str(roundi(figure) if band == "FM" else snappedi(figure, 10)), 0.0062, x - (0.002 if i == 10 else 0.0), -0.0075])
		_scales[band] = Office80Print.add(self, DIAL + Vector3(0, 0, 0.0006), print_out, "#2a1608 r0.8", "bold", 4.0)
	_needle = box(Vector3(0.0014, 0.018, 0.001), DIAL + Vector3(0, 0, 0.0012), "#d02a18 g0.6")
	_lamp = box(Vector3(0.004, 0.004, 0.001), Vector3(-0.057, 0.1115, 0.0551), "#ff3a20 g2")
	_tuner = pivot(Vector3(0.1044, 0.1657, 0.0645))
	box(Vector3(0.0012, 0.005, 0.0008), Vector3(0, 0.0055, 0), "#ece6d4 r0.5", _tuner)
	_louder = pivot(Vector3(0.0617, 0.1359, 0.0607))
	box(Vector3(0.0012, 0.004, 0.0008), Vector3(0, 0.0045, 0), "#ece6d4 r0.5", _louder)
	_slide = rounded(Vector3(0.007, 0.0075, 0.003), 0.001, Vector3(0, 0.1345, 0.0568), "#c79a34 r0.4")
	Office80Print.add(self, Vector3(-0.0905, 0.1435, 0.0558), [["FM", 0.0055, -0.0165, 0], ["AM", 0.0055, 0, 0], ["TAPE", 0.0055, 0.0165, 0]], "#d8d0bc r0.6", "bold", 3.0)
	Office80Print.add(self, Vector3(0.0617, 0.1455, 0.0558), [["VOL", 0.0045, 0, 0]], "#d8d0bc r0.6", "bold", 3.0)
	# A maker's plate over the old one, and a level trace in the little screen.
	box(Vector3(0.062, 0.011, 0.0008), Vector3(-0.0725, 0.1115, 0.0551), "#1a1613 r0.4")
	Office80Print.add(self, Vector3(-0.098, 0.1115, 0.0557), [["SOLUNA", 0.0085, 0, -0.0004, "left"]], "#e0b04a r0.5", "bold", 5.0)
	_trace = box(Vector3(0.044, 0.026, 0.0004), Vector3(-0.065, 0.074, 0.0497), "#62f08a g0.9 a0.55")
	for x: float in [0.0408, 0.0775]:
		var reel := pivot(Vector3(x, 0.083, 0.0546))
		cylinder(0.0052, 0.0006, Vector3.ZERO, "#1a1613 r0.6", reel).rotation.x = PI / 2.0
		for i: int in 3:
			box(Vector3(0.0092, 0.0014, 0.0008), Vector3.ZERO, "#e6dfcc r0.6", reel).rotation.z = i * PI / 3.0
		_reels.append(reel)
