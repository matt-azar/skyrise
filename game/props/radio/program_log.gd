extends Prop
## Tonight's hour on a lit board. It ticks itself as things really go out on the
## air, times the silences, and keeps count of the hours without any.

## A time past the hour, what is due, and its name here.
const ITEMS: Array[Array] = [
	[":00", "Station ID", "station_id"], [":03", "Record", "record"], [":08", "Weather", "weather"],
	[":12", "Record", "record"], [":19", "Sponsor", "sponsor"], [":24", "Bulletin", "bulletin"],
	[":31", "Caller", "call"], [":58", "Sign off", "signoff"],
]
const SIGN_OFF := 7
const HOLE := 8.0 # Seconds of silence that spoil an hour.
const INK := "#25356b"
const FACE_FOOT := Vector3(0, 0.98, 0.034)
const FIRST_ROW := 0.925
const ROW := 0.082
const DONE := ["ivy_hour_1", "ivy_hour_2", "ivy_hour_3"]

var hours := 0
var clean := 0
## When each item went out, or "" if it has not.
var ticks: Array[String] = ["", "", "", "", "", "", "", ""]
var holed := false

var _face: Node3D
var _times: Array[Label3D] = []
var _initials: Array[Label3D] = []
var _notes: Array[Label3D] = []
var _marks: Array[MeshInstance3D] = []
var _dead: Label3D
var _count: Label3D
var _footer: Label3D
var _last_record := ""
var _closing := false
var _air: RadioAir


func _ready() -> void:
	remember()
	_face = pivot(FACE_FOOT)
	_words("Program Log", 0.08, Vector3(-0.71, 1.1, 0), "#b8532a", "round")
	_words("HALFLIGHT 108.3", 0.032, Vector3(-0.71, 1.032, 0), "#4a3a28", "sign")
	_words("LAST NIGHT", 0.034, Vector3(0.41, 1.032, 0), "#4a3a28", "sign")
	for i: int in ITEMS.size():
		var y := FIRST_ROW - ROW * i
		_words(ITEMS[i][0], 0.042, Vector3(-0.71, y, 0), "#7a6a50", "typed")
		_words(ITEMS[i][1], 0.05, Vector3(-0.58, y, 0), "#2a221a", "sign")
		_marks.append(_tick(Vector3(-0.17, y, 0.001), INK))
		_times.append(_words("", 0.062, Vector3(-0.1, y, 0), INK, "hand"))
		_initials.append(_words("", 0.062, Vector3(0.12, y, 0), "#5a1f3a", "hand"))
		_notes.append(_words("", 0.036, Vector3(-0.38, y - 0.004, 0), INK, "hand"))
		_tick(Vector3(0.45, y, 0.001), "#5a1f3a")
		_words("IVY", 0.062, Vector3(0.52, y + [0.0, 0.004, -0.003, 0.002, 0.0, -0.004, 0.003, 0.0][i], 0), "#5a1f3a", "hand")
	_words("DEAD AIR", 0.034, Vector3(-0.68, 0.195, 0.004), "#c9b48a", "sign")
	_words("CLEAN HOURS", 0.034, Vector3(0.3, 0.195, 0.004), "#c9b48a", "sign")
	_dead = _words("", 0.062, Vector3(-0.44, 0.195, 0.004), "#ffb04a", "terminal")
	_count = _words("", 0.062, Vector3(0.6, 0.195, 0.004), "#ffb04a", "terminal")
	_footer = _words("", 0.062, Vector3(-0.7, 0.07, 0), "#5a1f3a", "hand")
	var reading := station("Read the program log", "[Space]  Start a clean sheet", Vector3(1.56, 1.24, 0.06), Vector3(0, 1.6, 0.03), Vector3(0, 1.57, 1.12), Vector3(0, 1.57, 0))
	reading.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and not _closing:
			sound("page", Vector3(0, 1.6, 0.1), -8.0)
			_clear())
	var clock := Timer.new()
	clock.wait_time = 0.25
	clock.autostart = true
	clock.timeout.connect(_watch)
	add_child(clock)
	_show()
	FloorManager.when_complete(_connect)


func _connect() -> void:
	_air = RadioAir.on(self)
	if _air != null:
		_air.aired.connect(_on_aired)


func _words(text: String, height: float, at: Vector3, color: String, font: String) -> Label3D:
	var label := words(text, height, at, Color(color), font, _face)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


func _tick(at: Vector3, color: String) -> MeshInstance3D:
	return part(Shapes.tube(PackedVector3Array([Vector3(-0.02, 0.004, 0), Vector3(-0.006, -0.018, 0), Vector3(0.026, 0.03, 0)]),
			0.0028, Blocks.material(color + " r0.8"), 5), at, _face)


## What a thing on the air counts as, or "" for nothing on the sheet.
static func kind_of(kind: StringName, id: String) -> String:
	if kind == &"record" or kind == &"call" or kind == &"bulletin":
		return String(kind)
	if id == "jingle" or id.contains("station_id"):
		return "station_id"
	for word: String in ["weather", "sponsor", "bulletin", "signoff"]:
		if id.contains(word):
			return word
	return ""


func _on_aired(kind: StringName, id: String) -> void:
	var due := kind_of(kind, id)
	if due.is_empty() or _closing:
		return
	if due == "record":
		if id == _last_record: # Still the same one.
			return
		_last_record = id
	var row := -1
	for i: int in ITEMS.size():
		if ITEMS[i][2] == due and ticks[i].is_empty():
			row = i
			break
	if row < 0:
		return
	if row == SIGN_OFF and ticks.slice(0, SIGN_OFF).has(""):
		_notes[row].text = ""
		_times[row].text = "not yet"
		sound("radio_ctl_pen", FACE_FOOT + Vector3.UP * 0.4, -8.0)
		return
	if ticks.count("") == ticks.size():
		holed = false
	var now := Time.get_time_dict_from_system()
	ticks[row] = "%d:%02d" % [(int(now.hour) + 11) % 12 + 1, now.minute]
	sound("radio_ctl_pen", FACE_FOOT + Vector3.UP * (FIRST_ROW - row * ROW), -4.0)
	if due == "record" and Facts.has("radio.dedicated") and not String(Facts.value("radio.dedicated")).is_empty():
		_notes[row].text = "for " + ("the lights" if String(Facts.value("radio.dedicated")).ends_with("1") else "the elevator")
		Facts.put("radio.dedicated", "")
	_show()
	if not ticks.has(""):
		_finish_hour()


func _finish_hour() -> void:
	_closing = true
	hours += 1
	if not holed:
		clean += 1
	var line: String = "ivy_hour_rough" if holed else DONE[mini(clean, DONE.size()) - 1]
	fact("radio_hour")
	# Someone goes down the sheet and initials it.
	if not await _wait(5.0):
		return
	for i: int in ITEMS.size():
		_initials[i].text = "IVY"
		sound("radio_ctl_pen", FACE_FOOT + Vector3.UP * (FIRST_ROW - i * ROW), -6.0, randf_range(0.9, 1.1))
		if not await _wait(0.55):
			return
	_footer.text = "Seen." if holed else "Good hour."
	_show()
	if not await _wait(2.5):
		return
	Facts.put("radio.hours", hours)
	if _air != null and not _air.voice(RadioAir.Channel.MIC).is_speaking():
		var was := _air.switches[RadioAir.Channel.MIC]
		_air.set_switch(RadioAir.Channel.MIC, true)
		_air.set_fader(RadioAir.Channel.MIC, maxf(_air.faders[RadioAir.Channel.MIC], 0.6))
		await _air.say(RadioAir.Channel.MIC, "radio_mic/" + line, &"voice", global_position).said
		if not is_inside_tree():
			return
		_air.set_switch(RadioAir.Channel.MIC, was)
	if not await _wait(14.0):
		return
	sound("page", Vector3(0, 1.6, 0.1), -10.0)
	_closing = false
	_clear()


func _wait(seconds: float) -> bool:
	await get_tree().create_timer(seconds, false).timeout
	return is_inside_tree()


func _clear() -> void:
	for i: int in ticks.size():
		ticks[i] = ""
		_initials[i].text = ""
		_notes[i].text = ""
	_footer.text = ""
	holed = false
	_last_record = ""
	_show()


func _show() -> void:
	for i: int in ticks.size():
		_marks[i].visible = not ticks[i].is_empty()
		_times[i].text = ticks[i]
	_count.text = str(clean)
	_watch()


func _watch() -> void:
	var silent := _air.dead_air if _air != null else 0.0
	if silent > HOLE:
		holed = true
	var text := "%d:%02d" % [int(silent) / 60, int(silent) % 60]
	if text != _dead.text:
		_dead.text = text
		_dead.modulate = Color("#ff4a2a") if silent > HOLE else Color("#ffb04a")


func capture() -> Variant:
	var blank: Array[String] = ["", "", "", "", "", "", "", ""]
	return {"hours": hours, "clean": clean, "ticks": blank if _closing else ticks, "holed": holed, "record": _last_record}


func restore(state: Variant) -> void:
	hours = int(state.hours)
	clean = int(state.clean)
	holed = bool(state.holed)
	_last_record = String(state.record)
	for i: int in ticks.size():
		ticks[i] = String(state.ticks[i])
	_show()
