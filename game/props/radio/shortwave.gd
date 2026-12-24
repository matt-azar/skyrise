class_name ShortwaveRadio
extends Prop
## The receiver on the bench. Signals sit at fixed places on four bands and run
## on their own time, so tuning away and back does not start them again. What it
## hears goes down in the log book beside it. data/radio/shortwave.json has them.

const FRONT := 0.21
const DIAL := Vector3(-0.055, 0.285, FRONT)
const DIAL_SIZE := Vector2(0.56, 0.235)
const DIAL_PIXELS := Vector2i(1120, 470)
const EDGE := 90.0 # Pixels on the dial left and right of the scales.
const SWEEP_SECONDS := 15.0 # From one end of a band to the other.
const FINE := 0.16
const NOTE_SECONDS := 2.5
const GHOST_SECONDS := 20.0
const NEAR := 7.0
const BUS_DUCK := -20.0
const MORSE := {
	"A": ".-", "B": "-...", "C": "-.-.", "D": "-..", "E": ".", "F": "..-.", "G": "--.", "H": "....", "I": "..", "J": ".---",
	"K": "-.-", "L": ".-..", "M": "--", "N": "-.", "O": "---", "P": ".--.", "Q": "--.-", "R": ".-.", "S": "...", "T": "-",
	"U": "..-", "V": "...-", "W": ".--", "X": "-..-", "Y": "-.--", "Z": "--..", "1": ".----", "2": "..---", "3": "...--",
	"4": "....-", "5": ".....", "6": "-....", "7": "--...", "8": "---..", "9": "----.", "0": "-----",
}
const DOT := 0.15

## Where the log book lies, from this prop's origin.
@export var log_at := Vector3(-0.82, 0.004, 0.06)

var band := 1
var tuned: Array[float] = []
var found: Array[String] = []
var on := true
var headphones := false
## The signal nearest the needle, and how clear it is from 0 to 1.
var signal_id := ""
var clarity := 0.0

var _bands: Array = []
var _signals: Array = []
var _station: PropStation
var _static: AudioStreamPlayer3D
var _whistle: AudioStreamPlayer3D
var _voice: RadioCopy
var _playing := ""
var _said := -1
var _programs: Dictionary[String, Array] = {}
var _needle: MeshInstance3D
var _face: BackRoomArt
var _digits: Label3D
var _eye: ShaderMaterial
var _knob: Node3D
var _band_knob: Node3D
var _phones: Node3D
var _light: OmniLight3D
var _power: Interactable
var _log: Document
var _held_for := 0.0
var _off_since := -1000.0
var _air: RadioAir


func _ready() -> void:
	remember()
	var data := RadioAir.data("shortwave")
	_bands = data.bands
	_signals = data.signals
	for one: Dictionary in _bands:
		tuned.append(lerpf(one.low, one.high, 0.5))
	tuned[1] = 9.505 # Near enough to the piano to hear that something is there.
	_make_front()
	_static = loop("loop_radio_static", DIAL, -60.0, NEAR)
	_whistle = loop("loop_radio_whistle", DIAL, -60.0, NEAR)
	_voice = RadioCopy.new()
	_voice.name = "Signal"
	_voice.bus = Sounds.ROOM_BUS
	_voice.unit_size = 2.0
	_voice.max_distance = NEAR
	_voice.position = DIAL
	add_child(_voice)
	_station = station("Tune the receiver", "[A] [D]  Tune     [Shift]  Slowly     [W] [S]  Band     [Q]  Headphones",
			Vector3(0.84, 0.4, 0.1), Vector3(-0.02, 0.25, FRONT + 0.02), Vector3(0.0, 0.36, 0.78), Vector3(0.0, 0.225, FRONT))
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(func() -> void: _wear(false))
	_power = handle("Switch off the receiver", Vector3(0.06, 0.08, 0.06), Vector3(-0.41, 0.07, FRONT + 0.05), func(_player: Player) -> void:
		on = not on
		sound("radio_small_switch", _power.position, -8.0)
		_show())
	_log = Document.new()
	_log.name = "Log"
	_log.text = "radio_transmitter/listening_log"
	_log.position = log_at
	_log.rotation.y = 0.12
	add_child(_log)
	_log.data = _log.data.duplicate(true)
	_write_log()
	_show()
	FloorManager.when_complete(_find_air)


func capture() -> Variant:
	return {"band": band, "tuned": tuned, "found": found, "on": on}


func restore(state: Variant) -> void:
	band = int(state.band)
	tuned.assign(state.tuned)
	found.assign(state.found)
	on = bool(state.on)
	_write_log()
	_show()


func _exit_tree() -> void:
	_wear(false)


func frequency() -> float:
	return tuned[band]


## Puts the needle somewhere at once.
func tune_to(new_band: String, at: float) -> void:
	for i: int in _bands.size():
		if _bands[i].id == new_band:
			band = i
	tuned[band] = clampf(at, _bands[band].low, _bands[band].high)
	_show()


func note_down(id: String) -> void:
	if id in found:
		return
	found.append(id)
	_write_log()
	sound("page", log_at, -10.0, 1.2)
	fact("shortwave:" + id)


func _find_air() -> void:
	_air = RadioAir.on(self)
	if _air != null:
		_air.carrier_changed.connect(func(now: bool) -> void:
			_off_since = _now() if not now else -1000.0)


func _on_pressed(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward"))
	if step != 0:
		band = posmod(band + step, _bands.size())
		sound("click", _band_knob.position, -8.0, 0.8)
		_show()
	elif event.is_action_pressed(&"extra"):
		_wear(not headphones)


## Headphones put the set right at the ears and the rest of the floor far away.
func _wear(now: bool) -> void:
	if headphones == now:
		return
	headphones = now
	if is_inside_tree():
		_phones.visible = not now
		sound("radio_card", _phones.position, -8.0, 0.6)
	var bus := AudioServer.get_bus_index(RadioAir.AIR_BUS)
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, BUS_DUCK if now else 0.0)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var awake := on and player != null and player.global_position.distance_to(global_position) < NEAR
	if _static.playing != awake:
		_static.playing = awake
	if not awake:
		if _whistle.playing:
			_whistle.stop()
		if _voice.playing:
			_voice.stop()
		_playing = ""
		clarity = 0.0
		return
	if _station.in_use():
		_turn(delta)
	_listen(delta)


func _turn(delta: float) -> void:
	var turn := _station.stick().x
	if is_zero_approx(turn):
		return
	var here: Dictionary = _bands[band]
	var speed := (float(here.high) - float(here.low)) / SWEEP_SECONDS
	if Input.is_action_pressed(&"sprint"):
		speed *= FINE
	tuned[band] = clampf(tuned[band] + turn * speed * delta, here.low, here.high)
	_place_needle()


func _listen(delta: float) -> void:
	var nearest := {}
	var ratio := INF
	for one: Dictionary in _signals:
		if one.band != _bands[band].id:
			continue
		var away := absf(tuned[band] - float(one.at)) / float(one.width)
		if away < ratio:
			ratio = away
			nearest = one
	signal_id = nearest.id if ratio < 1.6 else ""
	var time := _now()
	var there := ratio < 1.0 and _run(nearest)
	var fade := 0.86 + 0.14 * sin(time * 0.7) * sin(time * 0.31)
	var goal := smoothstep(1.0, 0.2, ratio) * fade if there else 0.0
	clarity = lerpf(clarity, goal, 1.0 - exp(-14.0 * delta))
	if not there and clarity < 0.02:
		if _voice.playing:
			_voice.stop()
		_playing = ""
	var loud := 0.0 if _station.in_use() else -11.0
	if headphones:
		loud += 5.0
	_voice.volume_db = linear_to_db(maxf(clarity, 0.0001)) + loud + 1.0
	_static.volume_db = linear_to_db(0.02 + (0.5 + 0.12 * sin(time * 0.45)) * (1.0 - 0.94 * clarity)) + loud - 5.0
	_static.pitch_scale = 1.0 + 0.08 * sin(time * 0.23)
	# Two waves a little apart make a third, which falls as they meet.
	var whistling: bool = ratio < 2.4 and ratio > 0.1 and _bands[band].id != "vhf"
	if _whistle.playing != whistling:
		_whistle.playing = whistling
	if whistling:
		_whistle.pitch_scale = clampf(ratio * 2.6, 0.08, 7.0)
		_whistle.volume_db = linear_to_db(0.16 * smoothstep(0.1, 0.5, ratio) * smoothstep(2.4, 1.2, ratio) + 0.0001) + loud
	_eye.set_shader_parameter(&"strength", clampf(clarity * 0.96 + 0.04 * sin(time * 9.0) * (1.0 - clarity), 0.0, 1.0))
	_note(nearest, delta)


## Notes a signal in the log once it has been held for a moment.
func _note(nearest: Dictionary, delta: float) -> void:
	if clarity < 0.7 or not _station.in_use():
		_held_for = 0.0
		return
	_held_for += delta
	if _held_for > NOTE_SECONDS and not nearest.id in found:
		note_down(nearest.id)


## Keeps the signal's program going. Returns false while it has nothing to say.
func _run(one: Dictionary) -> bool:
	if one.has("follow"):
		var off := _air != null and not _air.carrier
		if off and _now() - _off_since < GHOST_SECONDS:
			return false
		if _voice.follow(_air, one.follow, false):
			_playing = one.id
			_said = -1
			return true
		if not off or not one.has("items"):
			return false
	_voice.pitch_scale = 1.0
	var program := _program(one)
	var total := 0.0
	for item: Dictionary in program:
		total += item.length
	var at := fposmod(_now() + absf(float(String(one.id).hash() % 97)), total)
	for i: int in program.size():
		var item := program[i]
		if at >= item.length:
			at -= item.length
			continue
		if _playing != one.id or _said != i:
			_playing = one.id
			_said = i
			item["told"] = -1
			_voice.stop()
			_voice.stream = item.stream
			if item.stream != null:
				_voice.play(at)
		_caption(item, at)
		return true
	return true


func _caption(item: Dictionary, at: float) -> void:
	if clarity < 0.45 or not _station.in_use():
		return
	var words: Array = item.words
	for i: int in range(words.size() - 1, -1, -1):
		if at >= words[i][0]:
			if item.told != i:
				item.told = i
				Captions.say(self, words[i][1], words[i][2])
			return


## A signal's items as streams with lengths and subtitles.
func _program(one: Dictionary) -> Array[Dictionary]:
	if _programs.has(one.id):
		var ready_made: Array[Dictionary] = []
		ready_made.assign(_programs[one.id])
		return ready_made
	var made: Array[Dictionary] = []
	for item: Dictionary in one.items:
		var entry := {"stream": null, "length": float(item.get("gap", 1.0)), "words": [], "told": -1}
		if item.has("line"):
			var id := "radio_waves/" + String(item.line)
			var path := Voice.RECORDINGS + id + ".ogg"
			if ResourceLoader.exists(path):
				entry.stream = load(path)
			entry.length = entry.stream.get_length() + 0.2 if entry.stream != null else 4.0
			entry.words = [[0.0, Voice.text_of(id), entry.length + 0.5]]
		elif item.has("sound"):
			entry.stream = Sounds.stream(item.sound)
			entry.length = entry.stream.get_length()
		elif item.has("morse"):
			entry.merge(_morse(item.morse), true)
		elif item.has("music"):
			entry.stream = _record(made.size())
			entry.length = entry.stream.get_length()
		made.append(entry)
	_programs[one.id] = made
	return made


## Something from the library, or the lonely piano if the shelves are bare.
static func _record(number: int) -> AudioStream:
	if FileAccess.file_exists("res://data/radio/records.json"):
		var records: Array = RadioAir.data("records").get("records", [])
		if not records.is_empty():
			var path := "res://art/music/radio/%s.ogg" % records[(number * 7 + 3) % records.size()].slug
			if ResourceLoader.exists(path):
				return load(path) as AudioStream
	return Sounds.stream("loop_radio_lonely")


## Slow hand-sent code, with a subtitle for each letter as it goes by.
static func _morse(text: String) -> Dictionary:
	const RATE := 11025
	var sound_data := PackedByteArray()
	var subtitles: Array = []
	var time := 0.0
	for letter: String in text:
		if letter == " ":
			time += DOT * 6.0
			_tone(sound_data, DOT * 6.0, false, RATE)
			continue
		var code: String = MORSE[letter]
		subtitles.append([time, " ".join(code.split("")).replace("-", "—").replace(".", "•"), DOT * 3.0 * code.length() + 0.6])
		for mark: String in code:
			var long := DOT * (3.0 if mark == "-" else 1.0)
			_tone(sound_data, long, true, RATE)
			_tone(sound_data, DOT, false, RATE)
			time += long + DOT
		_tone(sound_data, DOT * 5.0, false, RATE)
		time += DOT * 5.0
	var recording := AudioStreamWAV.new()
	recording.format = AudioStreamWAV.FORMAT_16_BITS
	recording.mix_rate = RATE
	recording.data = sound_data
	return {"stream": recording, "length": recording.get_length(), "words": subtitles}


static func _tone(into: PackedByteArray, seconds: float, sounding: bool, rate: int) -> void:
	var count := roundi(seconds * rate)
	var start := into.size()
	into.resize(start + count * 2)
	for i: int in count:
		var edge := clampf(minf(i, count - i) / (rate * 0.006), 0.0, 1.0)
		into.encode_s16(start + i * 2, roundi(sin(TAU * 640.0 * i / rate) * edge * 11000.0) if sounding else 0)


func _show() -> void:
	_face.repaint()
	_place_needle()
	_power.prompt = "Switch off the receiver" if on else "Switch on the receiver"
	_light.visible = on
	((_face.picture().mesh as QuadMesh).material as StandardMaterial3D).emission_energy_multiplier = 1.15 if on else 0.03
	_eye.set_shader_parameter(&"lit", 1.0 if on else 0.0)
	create_tween().tween_property(_band_knob, "rotation:z", 0.9 - band * 0.6, 0.12)


func _place_needle() -> void:
	var here: Dictionary = _bands[band]
	var along := inverse_lerp(here.low, here.high, tuned[band])
	var inside := EDGE / DIAL_PIXELS.x
	_needle.position.x = DIAL.x + (lerpf(inside, 1.0 - inside, along) - 0.5) * DIAL_SIZE.x
	_digits.text = ("%." + str(int(here.digits)) + "f") % tuned[band]
	_knob.rotation.z = -along * TAU * 6.0


func _make_front() -> void:
	_face = BackRoomArt.add(self, DIAL_PIXELS, DIAL_SIZE, DIAL + Vector3(0, 0, 0.002), _paint_dial, 1.15)
	_needle = box(Vector3(0.0022, DIAL_SIZE.y * 0.86, 0.002), DIAL + Vector3(0, 0, 0.007), "#c02010 r0.3 g0.7")
	_digits = words("", 0.034, Vector3(0.33, 0.315, FRONT + 0.004), Color("ffc070"), "typed")
	_light = lamp(DIAL + Vector3(0, 0.03, 0.22), Color("ffb04a"), 0.5, 1.8)
	var shader := Shader.new()
	shader.code = "shader_type spatial;\nrender_mode unshaded;\nuniform float strength = 0.0;\nuniform float lit = 1.0;\nvoid fragment() {\n\tvec2 p = UV * 2.0 - 1.0;\n\tfloat r = length(p);\n\tfloat angle = abs(atan(p.x, p.y));\n\tfloat gap = mix(1.15, 0.02, strength);\n\tfloat fan = smoothstep(gap - 0.03, gap + 0.03, angle) * step(0.34, r) * smoothstep(0.98, 0.9, r);\n\tvec3 dark = vec3(0.012, 0.03, 0.02);\n\tALBEDO = mix(dark, vec3(0.12, 1.0, 0.42) * (0.75 + 0.6 * (1.0 - r)), fan * lit);\n\tif (r > 1.0) { discard; }\n}\n"
	_eye = ShaderMaterial.new()
	_eye.shader = shader
	var eye := QuadMesh.new()
	eye.size = Vector2.ONE * 0.062
	eye.material = _eye
	part(eye, Vector3(0.33, 0.235, FRONT + 0.006)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_knob = _make_knob(Vector3(0.05, 0.09, FRONT), 0.05)
	_band_knob = _make_knob(Vector3(-0.24, 0.09, FRONT), 0.027)
	_make_knob(Vector3(-0.41, 0.07, FRONT), 0.018)
	_phones = pivot(Vector3(0.505, 0.27, 0.05))
	var arch: Array[Vector3] = []
	for i: int in 13:
		var angle := PI * i / 12.0
		arch.append(Vector3(0, sin(angle) * 0.085, cos(angle) * 0.075))
	tube(arch, 0.006, "#2a2422 r0.4", _phones)
	for side: float in [-1.0, 1.0]:
		var cup := cylinder(0.036, 0.03, Vector3(0, -0.02, side * 0.07), "#b8532a r0.5", _phones)
		cup.rotation.x = PI / 2.0
		cylinder(0.03, 0.034, Vector3(0, -0.02, side * 0.066), "#1a1614 r0.9", _phones).rotation.x = PI / 2.0


func _make_knob(at: Vector3, radius: float) -> Node3D:
	var knob := pivot(at)
	var body := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(radius * 1.12, 0), Vector2(radius * 1.12, 0.006),
			Vector2(radius, 0.008), Vector2(radius * 0.94, 0.028), Vector2(radius * 0.8, 0.032), Vector2(0, 0.033)]),
			Blocks.material("#1c1816 r0.35")), Vector3.ZERO, knob)
	body.rotation.x = PI / 2.0
	var cap := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.0332), Vector2(radius * 0.6, 0.0332), Vector2(radius * 0.55, 0.035), Vector2(0, 0.035)]),
			Blocks.material("#c9a55a r0.3 m0.9")), Vector3.ZERO, knob)
	cap.rotation.x = PI / 2.0
	box(Vector3(radius * 0.1, radius * 0.34, 0.003), Vector3(0, radius * 0.78, 0.032), "#efe2c4 r0.4", knob)
	return knob


func _paint_dial(canvas: Control) -> void:
	var size := Vector2(DIAL_PIXELS)
	for i: int in 24: # A bulb at each end, dimmer in the middle.
		var x := i / 24.0
		var bright := 0.72 + 0.28 * absf(x * 2.0 - 1.0)
		canvas.draw_rect(Rect2(x * size.x, 0, size.x / 24.0 + 1.0, size.y), Color("e59a3c") * Color(bright, bright, bright))
	var ink := Color("2a1408")
	for i: int in _bands.size():
		var here: Dictionary = _bands[i]
		var y := 88.0 + i * 98.0
		if i == band:
			canvas.draw_rect(Rect2(EDGE - 78, y - 44, size.x - 2 * EDGE + 156, 88), Color(1.0, 0.93, 0.7, 0.75))
		canvas.draw_line(Vector2(EDGE, y + 18), Vector2(size.x - EDGE, y + 18), ink, 3)
		BackRoomArt.write(canvas, here.name, Vector2(EDGE - 46, y + 12), 22, Color("8a2410"), "round")
		var steps := roundi((float(here.high) - float(here.low)) / float(here.step) * 5.0)
		for j: int in steps + 1:
			var value := float(here.low) + float(here.step) * j / 5.0
			var x := lerpf(EDGE, size.x - EDGE, inverse_lerp(here.low, here.high, value))
			var big := j % 5 == 0
			canvas.draw_line(Vector2(x, y + 18), Vector2(x, y + (0 if big else 9)), ink, 3 if big else 2)
			if big:
				BackRoomArt.write(canvas, ("%.0f" if here.id == "vhf" else "%.1f") % value, Vector2(x, y - 18), 25, ink, "round")
		if here.id == "vhf": # The printed scale stops here. The needle does not.
			var last := lerpf(EDGE, size.x - EDGE, inverse_lerp(here.low, here.high, 108.0))
			canvas.draw_line(Vector2(last, y - 34), Vector2(last, y + 26), Color("8a2410"), 5)
	BackRoomArt.write(canvas, "TANAGER  EIGHT", Vector2(size.x / 2.0, 22), 21, Color("8a2410"), "round")


## Fills in the log's blanks. The pages are rebuilt from what has been found.
func _write_log() -> void:
	var pages: Array = Document.find(_log.text).pages.duplicate(true)
	var listed: Array = []
	var extra: Array = []
	for one: Dictionary in _signals:
		var heard: bool = one.id in found
		var place := ("%.1f" if one.band == "vhf" else "%.3f") % float(one.at)
		if one.has("unlisted"):
			if heard:
				extra.append([place, one.log])
		elif heard:
			listed.append([place, one.log])
		else:
			listed.append([place, String(one.log) + " (?)" if one.has("known") else ". . . . . . . . ."])
	(pages[0] as Array).append({"columns": listed, "points": 40})
	if not extra.is_empty():
		(pages[1] as Array).append({"columns": extra, "points": 40})
	if found.size() == _signals.size():
		(pages[1] as Array).append_array([{"gap": 16}, {"hand": "That's all of them. I had these in 1974.  - Ivy", "color": "a03028", "points": 44}])
	_log.data["pages"] = pages
	_log._draw_page()


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
