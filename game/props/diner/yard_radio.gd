class_name DinerYardRadio
extends Prop
## A short-wave receiver. The dial runs from 14 to 22 megacycles. Stations come up
## through the hiss with a whistle that falls as they get near, and fade in and out.
## Whatever is heard for a while can be written on the log card beside it.
##
## At 20.005, right beside the time station, is something that beeps. It is loud
## only while DinerMoonwatch has it in the sky.

const LOW := 14.0
const HIGH := 22.0
const COARSE := 0.55 # Megacycles a second at full speed.
const FINE := 0.006
const FACE := Vector3(0, 0.215, 0.152)
const SCALE_WIDE := 0.4
const STATIONS: Array[Dictionary] = [
	{"id": "ham", "at": 14.12, "wide": 0.02, "sound": "loop_diner_yard_morse", "db": -13.0, "card": "Morse. W8OVN says LOOK UP"},
	{"id": "time_15", "at": 15.0, "wide": 0.02, "sound": "loop_diner_yard_time", "db": -7.0, "card": "Time signals, one a second"},
	{"id": "band", "at": 15.42, "wide": 0.03, "sound": "loop_diner_yard_band", "db": -12.0, "card": "Dance band, very far off"},
	{"id": "voice", "at": 17.79, "wide": 0.03, "sound": "", "db": -9.0, "card": "A man calling all ships"},
	{"id": "time_20", "at": 20.0, "wide": 0.0022, "sound": "loop_diner_yard_time", "db": -8.0, "card": "Time signals again"},
	{"id": "beep", "at": 20.005, "wide": 0.0022, "sound": "loop_diner_yard_beep", "db": -13.0, "card": "beep  beep  beep  beep"},
	{"id": "home", "at": 21.36, "wide": 0.03, "sound": "", "db": -9.0, "card": "Somebody reading a menu"},
]
const LINES: Dictionary[String, Array] = {"voice": ["ships_1", "ships_2", "ships_3", "ships_4"], "home": ["menu_1", "menu_2", "menu_3"]}
const HINT := "[A] [D]  Tune      [W] [S]  Fine tuning      [E]  Write it down      [Esc]  Leave it on      [Q]  Off"

var megacycles := 15.2
var is_on := false
var logged: Array = [] # Ids of STATIONS.

var _station: PropStation
var _speakers: Dictionary[String, AudioStreamPlayer3D] = {}
var _hiss: AudioStreamPlayer3D
var _whistle: AudioStreamPlayer3D
var _voice: Voice
var _next_line: Dictionary[String, int] = {}
var _knob: Node3D
var _small: Node3D
var _needle: Node3D
var _meter: Node3D
var _read_out: Label3D
var _glow: StandardMaterial3D
var _card: ManagerSheet
var _drift := 0.0
var _held := 0.0
var _click := 0.0


func _ready() -> void:
	remember()
	_build()
	_hiss = loop("loop_diner_yard_static", FACE, -20.0, 9.0)
	_whistle = loop("loop_diner_yard_whistle", FACE, -60.0, 7.0)
	_voice = Voice.add_to(self, FACE, -9.0)
	_voice.earshot = 5.0
	for one: Dictionary in STATIONS:
		if not String(one.sound).is_empty():
			_speakers[one.id] = loop(one.sound, FACE, -60.0, 9.0)
	_station = station("Tune the short-wave radio", HINT, Vector3(0.62, 0.38, 0.12), FACE + Vector3(0, -0.01, 0.02), FACE + Vector3(0, 0.1, 0.62), FACE + Vector3(0, -0.02, 0))
	_station.field_of_view = 55.0
	_station.began.connect(_switch.bind(true))
	_station.pressed.connect(_on_pressed)
	_card = DinerYard.page(self, Vector2i(560, 760), Vector2(0.14, 0.19), Vector3(0.45, 0.004, 0.2), Vector3(-90, -8, 0), _paint_card, 0.2)
	var card := station("Read the log card", "[Esc]  Put it down", Vector3(0.17, 0.05, 0.22), Vector3(0.45, 0.03, 0.2), Vector3(0.45, 0.32, 0.24), Vector3(0.45, 0, 0.2))
	card.name = "Card"
	card.view.rotation = Vector3(-deg_to_rad(82), deg_to_rad(-8), 0)
	card.field_of_view = 45.0
	_tune(0.0)
	_show_power()
	set_process(false)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return {"at": megacycles, "on": is_on, "logged": logged}


func restore(state: Variant) -> void:
	megacycles = clampf(float(state.get("at", megacycles)), LOW, HIGH)
	logged = (state.get("logged", []) as Array).duplicate()
	_switch(bool(state.get("on", false)))
	_tune(0.0)
	_card.redraw()


## How strongly a station comes in here and now, from 0 to 1.
func strength(id: String) -> float:
	for i: int in STATIONS.size():
		var one := STATIONS[i]
		if one.id == id:
			var away := (megacycles - float(one.at)) / float(one.wide)
			var fading := 0.7 + 0.3 * sin(_drift * (0.31 + 0.07 * i) + i * 2.0)
			if id == "beep":
				var watch := DinerMoonwatch.of(self)
				fading = 0.04 + 0.96 * (watch.loudness() if watch != null else 0.0)
			return exp(-away * away) * fading
	return 0.0


## The station that is tuned in, or "".
func hearing() -> String:
	var best := ""
	var most := 0.02
	for one: Dictionary in STATIONS:
		var near := absf(megacycles - float(one.at)) / float(one.wide)
		if near < 1.0 and 1.0 - near > most:
			most = 1.0 - near
			best = one.id
	return best


func tune_to(where: float) -> void:
	megacycles = clampf(where, LOW, HIGH)
	_tune(0.0)


## Writes the station down, if there is one.
func write_down() -> void:
	var id := hearing()
	if id.is_empty():
		Captions.say(self, "Nothing here to write down but weather.")
		return
	if id == "beep" and strength("beep") < 0.12:
		Captions.say(self, "Something very faint. Try when it's overhead.")
		return
	if id in logged:
		Captions.say(self, "That one is on the card already.")
		return
	logged.append(id)
	sound("diner_yard_pencil", Vector3(0.45, 0.02, 0.2), -10.0)
	_card.redraw()
	Captions.say(self, "Written down: %.3f megacycles." % _station_of(id).at)
	fact("diner_radio_" + id)


func _station_of(id: String) -> Dictionary:
	for one: Dictionary in STATIONS:
		if one.id == id:
			return one
	return {}


func _on_pressed(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"extra"):
		_switch(false)
		_station.leave()
	elif event.is_action_pressed(&"interact"):
		write_down()
	elif event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_tune(0.001)
			MOUSE_BUTTON_WHEEL_DOWN:
				_tune(-0.001)


func _switch(on: bool) -> void:
	if on == is_on:
		return
	is_on = on
	sound("switch", Vector3(-0.24, 0.1, 0.16), -10.0, 0.9)
	for speaker: AudioStreamPlayer3D in [_hiss, _whistle] + _speakers.values():
		if on:
			speaker.play(randf() * speaker.stream.get_length())
		else:
			speaker.stop()
	if not on:
		_voice.quiet()
	_show_power()
	set_process(on)


func _show_power() -> void:
	_glow.emission_energy_multiplier = 1.5 if is_on else 0.0


func _tune(by: float) -> void:
	megacycles = clampf(megacycles + by, LOW, HIGH)
	var share := (megacycles - LOW) / (HIGH - LOW)
	_needle.position.x = (share - 0.5) * SCALE_WIDE
	_knob.rotation.z = -megacycles * 9.0
	_small.rotation.z = -fposmod(megacycles * 40.0, TAU)
	_read_out.text = "%.3f" % megacycles


func _process(delta: float) -> void:
	_drift += delta
	_click -= delta
	if _station.in_use():
		var stick := _station.stick()
		if absf(stick.x) > 0.2:
			_held += delta
			_tune(signf(stick.x) * COARSE * clampf(_held * 0.8, 0.05, 1.0) * delta)
		elif absf(stick.y) > 0.2:
			_tune(-signf(stick.y) * FINE * delta)
		else:
			_held = 0.0
		if stick != Vector2.ZERO and _click <= 0.0:
			_click = 0.12
			sound("diner_yard_knob", FACE, -26.0, 1.4)
	var most := 0.0
	var tone := 0.0
	for one: Dictionary in STATIONS:
		var heard := strength(one.id)
		most = maxf(most, heard)
		if _speakers.has(one.id):
			_speakers[one.id].volume_db = linear_to_db(heard * heard + 0.0001) + float(one.db)
		elif heard > 0.3 and not _voice.is_speaking():
			var lines: Array = LINES[one.id]
			var turn: int = _next_line.get(one.id, 0)
			_next_line[one.id] = turn + 1
			_voice.speak("diner_yard/" + String(lines[turn % lines.size()]))
		elif heard <= 0.1 and _voice.line.trim_prefix("diner_yard/") in LINES[one.id]:
			_voice.quiet()
		# Beside a station its carrier whistles, lower and lower toward the middle.
		var away := absf(megacycles - float(one.at)) / float(one.wide)
		if away > 0.25 and away < 3.2 and (one.id != "beep" or heard > 0.02):
			tone = away
	if _voice.is_speaking():
		_voice.volume_db = -9.0 + linear_to_db(maxf(maxf(strength("voice"), strength("home")), 0.02))
	_whistle.volume_db = -60.0 if tone == 0.0 else -31.0 - 5.0 * tone
	_whistle.pitch_scale = maxf(tone * 1.05, 0.12)
	_hiss.volume_db = -17.0 - 13.0 * most + 2.0 * sin(_drift * 0.8)
	_meter.rotation.z = lerpf(_meter.rotation.z, 0.75 - 1.5 * clampf(most + 0.05 * sin(_drift * 7.0), 0.0, 1.0), 1.0 - exp(-6.0 * delta))


# --- Shape


## A gray wrinkle-finish cabinet, as serious receivers had. The still parts are the
## prop's boxes. Here is all that moves or glows.
func _build() -> void:
	_glow = StandardMaterial3D.new()
	_glow.albedo_color = Color("d9cf9e")
	_glow.emission_enabled = true
	_glow.emission = Color("ffca70")
	var window := box(Vector3(SCALE_WIDE + 0.05, 0.075, 0.004), FACE + Vector3(0, 0.055, 0.0), "#d9cf9e")
	window.material_override = _glow
	window.visibility_range_end = 0.0
	var marks := BowlingAssembly.new()
	for i: int in 41:
		var is_long := i % 5 == 0
		marks.box(Vector3(0.0012, 0.02 if is_long else 0.01, 0.001), FACE + Vector3((i / 40.0 - 0.5) * SCALE_WIDE, 0.079 - (0.01 if is_long else 0.005), 0.0025), "#2a2418 r0.8")
	for i: int in 9:
		marks.text(str(14 + i), 0.017, FACE + Vector3((i / 8.0 - 0.5) * SCALE_WIDE, 0.051, 0.0025), "#2a2418 r0.8", "sign")
	marks.text("MEGACYCLES", 0.0085, FACE + Vector3(-0.14, 0.03, 0.0025), "#2a2418 r0.8", "sign")
	part(marks.build(), Vector3.ZERO).visibility_range_end = 5.0
	_read_out = words("", 0.017, FACE + Vector3(0.14, 0.031, 0.0035), Color("8a2018"), "typed")
	_needle = pivot(FACE + Vector3(0, 0.055, 0.004))
	box(Vector3(0.0018, 0.07, 0.0015), Vector3.ZERO, "#c02018 r0.5 g0.5", _needle)
	_knob = pivot(FACE + Vector3(0, -0.075, 0.0))
	var big := BowlingAssembly.new()
	big.lathe([Vector2(0.058, 0), Vector2(0.058, 0.006), Vector2(0.044, 0.01), Vector2(0.042, 0.034), Vector2(0.037, 0.039), Vector2(0, 0.039)], Vector3.ZERO, "#16181b r0.35", Vector3(90, 0, 0), 32)
	big.cylinder(0.009, 0.003, Vector3(0.026, 0, 0.039), "#0a0b0c r0.5", Vector3(90, 0, 0), 14) # A dimple for the finger.
	for i: int in 24:
		big.box(Vector3(0.0015, 0.006, 0.001), Vector3(sin(TAU * i / 24.0) * 0.052, cos(TAU * i / 24.0) * 0.052, 0.0078), "#d8d2c0 r0.6", Vector3(0, 0, -360.0 * i / 24.0))
	part(big.build(), Vector3.ZERO, _knob)
	_small = pivot(FACE + Vector3(0.13, -0.085, 0.0))
	var fine := BowlingAssembly.new()
	fine.lathe([Vector2(0.028, 0), Vector2(0.028, 0.004), Vector2(0.02, 0.007), Vector2(0.019, 0.026), Vector2(0, 0.028)], Vector3.ZERO, "#16181b r0.35", Vector3(90, 0, 0), 24)
	fine.box(Vector3(0.002, 0.014, 0.001), Vector3(0, 0.011, 0.0282), "#e8e2d0 r0.6")
	part(fine.build(), Vector3.ZERO, _small)
	_meter = pivot(FACE + Vector3(-0.15, -0.108, 0.006))
	box(Vector3(0.0014, 0.044, 0.001), Vector3(0, 0.026, 0), "#a02018 r0.5", _meter)


func _paint_card(on: Control) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color("e9dfc2"))
	DinerYard.write(on, "SHORT WAVE LOG", Vector2(34, 62), 40, DinerYard.INK, "typed")
	DinerYard.write(on, "MEGACYCLES       WHAT YOU HEARD", Vector2(34, 102), 20, Color("a5332b"), "typed")
	for i: int in STATIONS.size():
		var y := 164.0 + i * 78.0
		on.draw_line(Vector2(30, y + 14), Vector2(530, y + 14), Color(0.3, 0.3, 0.3, 0.4), 1.5)
		if i < logged.size():
			var one := _station_of(logged[i])
			DinerYard.write(on, "%.3f" % float(one.at), Vector2(34, y), 34)
			DinerYard.write(on, one.card, Vector2(150, y), 34 if String(one.card).length() < 27 else 30)
	if logged.size() == STATIONS.size():
		DinerYard.write(on, "That's everybody.", Vector2(280, 726), 38, Color("2f5a3a"))
