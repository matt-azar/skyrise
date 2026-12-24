extends Prop
## Marjorie's console. Calls blink on the left. Take one, listen to what the
## caller wants, and press the right extension. See data/office80/switchboard.json.

const DATA := "res://data/office80/switchboard.json"
const TILT := -1.1694 # 67 degrees back from upright.
const FACE := Vector3(0, 0.1463, 0.0325)
const LINES := 6
const MOST_WAITING := 3
const BLINK := 0.32
const AMBER := "#ffb000 g1.8"
const KEY := Vector2(0.041, 0.029)

static var _board: Dictionary = {}

var connected := 0
var mistakes := 0
## Which line is talking to the player, or -1.
var talking := -1
## The call on each line that rings: line number to call.
var waiting: Dictionary[int, Dictionary] = {}

var _station: PropStation
var _buttons: Office80Buttons
var _cue: Office80Cue
var _order: Array = []
var _until_next := 0.0
var _clock := 0.0
var _screen: Label3D
var _lamps: Dictionary[String, MeshInstance3D] = {}
var _typed := ""
var _finishing := false


func _ready() -> void:
	_station = station("Work the switchboard", "Take a blinking line, listen, then press who they want     [Q]  Hang up",
			Vector3(0.66, 0.34, 0.42), Vector3(0, 0.15, 0), Vector3(0, 0.56, 0.36), Vector3(0, 0.125, 0.02))
	_station.field_of_view = 50.0
	_station.wants_mouse = true
	_buttons = Office80Buttons.add_to(self, FACE, TILT, _station)
	await FloorManager.breathe(self)
	for i: int in LINES:
		_buttons.add("line%d" % i, _line_at(i), Vector2(0.036, 0.029))
		await FloorManager.breathe(self)
	for i: int in 12:
		_buttons.add("to:" + String(data().keys[i]), _key_at(i), KEY)
		await FloorManager.breathe(self)
	_buttons.chosen.connect(_on_button)
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_open)
	_station.finished.connect(_close, CONNECT_DEFERRED)
	_cue = Office80Cue.add_to(self, Voice.add_to(self, Vector3(-0.2, 0.25, 0.05), -2.0))
	_cue.voice.earshot = 3.0
	_screen = words("", 0.0165, Vector3(-0.165, 0.108, 0.0065), Color("ffb000"), "terminal", _buttons)
	_screen.shaded = false
	_print()
	_show()
	set_process(false)


static func data() -> Dictionary:
	if _board.is_empty():
		_board = Building.read_json(DATA)
	return _board


func _line_at(i: int) -> Vector3:
	return Vector3(-0.232 + (i % 3) * 0.043, 0.014 - (i / 3) * 0.045, 0.010)


func _key_at(i: int) -> Vector3:
	return Vector3(-0.057 + (i % 6) * 0.057, 0.014 - (i / 6) * 0.045, 0.010)


func _open() -> void:
	set_process(true)
	if _order.is_empty():
		_start()
	_show()


func _start() -> void:
	connected = 0
	mistakes = 0
	waiting.clear()
	talking = -1
	_finishing = false
	_order = (data().calls as Array).duplicate()
	_until_next = 1.2
	if not Facts.has("office80.board_done"):
		if int(Facts.value("office80.board_best", 0)) == 0:
			_cue.add([0.5, "board_help"])
			_until_next = 9.5
	else: # Later shifts come in any order.
		_order.shuffle()


func _close() -> void:
	if not is_inside_tree():
		return
	_let_go()
	_cue.stop()
	set_process(false)
	for id: String in _lamps:
		_lamps[id].visible = false
	_show()


func _process(delta: float) -> void:
	_clock += delta
	if not _finishing:
		_until_next -= delta
		if _until_next <= 0.0:
			_until_next = randf_range(6.0, 11.0)
			_ring_in()
	var blink := fmod(_clock, BLINK * 2.0) < BLINK
	for i: int in LINES:
		_light("line%d" % i, i == talking or (waiting.has(i) and blink) or (_finishing and blink))


## The next caller takes a free line.
func _ring_in() -> void:
	if waiting.size() >= MOST_WAITING or (_order.is_empty() and not waiting.is_empty()):
		return
	var call: Dictionary = _order.pop_front() if not _order.is_empty() else data().last
	var free: Array[int] = []
	for i: int in LINES:
		if not waiting.has(i):
			free.append(i)
	waiting[free.pick_random()] = call
	sound("office80_beep", Vector3(-0.2, 0.15, 0), -20.0, 1.6)
	sound("office80_beep", Vector3(-0.2, 0.15, 0), -24.0, 1.2)
	_show()


func take(line: int) -> void:
	sound("office80_line_key", FACE, -8.0)
	if not waiting.has(line):
		return
	_cue.stop()
	talking = line
	_typed = ""
	_cue.add([0.25, waiting[line].line])
	_show()


## Puts the caller through. An empty key is the one with the worn label.
func connect_to(key: String) -> void:
	sound("office80_line_key", FACE, -8.0, 0.95)
	_typed = ""
	_flash("to:" + key)
	if talking < 0 or _finishing:
		_show()
		return
	var call := waiting[talking]
	_cue.stop()
	if String(call.to) != key:
		mistakes += 1
		talking = -1
		_cue.add([_heard.bind("office80_connect"), 0.6, data().wrong[mistakes % 3]])
		_show()
		return
	connected += 1
	waiting.erase(talking)
	talking = -1
	Facts.put("office80.board_best", maxi(connected, int(Facts.value("office80.board_best", 0))), ["office80"])
	if key == "ALL":
		_finish()
		return
	sound("office80_connect", FACE, -4.0)
	_until_next = minf(_until_next, 3.0)
	_cue.add([0.25, _heard.bind("office80_ringback")])
	_show()


func _heard(id: String) -> void:
	sound(id, Vector3(-0.2, 0.2, 0.05), -12.0)


## Every light comes on, and every telephone is answered at once.
func _finish() -> void:
	_finishing = true
	Facts.put("office80.board_done", true, ["office80"])
	fact("office80_switchboard_done")
	_order.clear()
	var steps: Array = []
	for i: int in 12:
		steps += [_light.bind("to:" + String(data().keys[i]), true), _heard.bind("office80_connect"), 0.16]
	steps += [_heard.bind("office80_phone_ring"), 2.4, _heard.bind("office80_someone"), 6.0]
	for i: int in 12:
		steps += [_light.bind("to:" + String(data().keys[i]), false), 0.05]
	_cue.add(steps + [1.0, _start, _show])
	_show()


func _let_go() -> void:
	if talking >= 0:
		_cue.stop()
	talking = -1
	_typed = ""
	_show()


func _on_button(id: String) -> void:
	if id.begins_with("line"):
		take(id.right(1).to_int())
	else:
		connect_to(id.get_slice(":", 1))


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		sound("office80_line_key", FACE, -10.0, 0.9)
		_let_go()
		return
	if event.is_action_pressed(&"fire") and _buttons.current.is_empty() and talking < 0 and not waiting.is_empty():
		take(waiting.keys()[0])
		return
	var digit := Office80Buttons.digit_of(event)
	if digit.is_empty() or talking < 0:
		return
	_typed += digit
	if _typed.length() == 3:
		if _typed in data().keys:
			connect_to(_typed)
		elif _typed == "226":
			connect_to("")
		else:
			_typed = ""
			_heard("office80_reorder")
	_show()


func _flash(id: String) -> void:
	_light(id, true)
	get_tree().create_timer(0.35).timeout.connect(_light.bind(id, false))


func _light(id: String, on: bool) -> void:
	if not _lamps.has(id):
		if not on:
			return
		var size := Vector3(0.026, 0.019, 0.001) if id.begins_with("line") else Vector3(0.0385, 0.0035, 0.001)
		var at := _buttons.middle(id) + (Vector3.ZERO if id.begins_with("line") else Vector3(0, 0.0095, 0))
		_lamps[id] = box(size, at + Vector3(0, 0, 0.0002), AMBER, _buttons)
	_lamps[id].visible = on


func _show() -> void:
	if _finishing:
		_screen.text = "ALL PRESENT"
	elif not _station.in_use():
		_screen.text = "NIGHT SERVICE\nBEST  %02d" % int(Facts.value("office80.board_best", 0))
	elif not _typed.is_empty():
		_screen.text = "CONNECTED %02d\nTO  %s" % [connected, _typed]
	elif talking >= 0:
		_screen.text = "CONNECTED %02d\nLINE %d" % [connected, talking + 1]
	else:
		_screen.text = "CONNECTED %02d\nWAITING %d" % [connected, waiting.size()]


func _print() -> void:
	var keys: Array = []
	for i: int in 12:
		var at := _key_at(i)
		var name_on_key := String(data().keys[i])
		if not name_on_key.is_empty():
			keys.append([name_on_key, 0.0125, at.x, at.y - 0.0025])
	for i: int in LINES:
		keys.append([str(i + 1), 0.0085, _line_at(i).x - 0.0135, _line_at(i).y + 0.0065])
	Office80Print.add(_buttons, Vector3(0, 0, 0.0104), keys, "#2a2522 r0.8", "bold", 5.0)
	var marks: Array = [["LINES", 0.0085, -0.189, 0.0438], ["EXTENSIONS", 0.0085, 0.0855, 0.0438], ["VESPER MUTUAL ASSURANCE CO.", 0.0105, -0.24, -0.0975, "left"]]
	Office80Print.add(_buttons, Vector3(0, 0, 0.0047), marks, "#3a2c22 r0.8", "bold", 5.0)
	var card: Array = []
	var row := 0
	var book: Dictionary = Office80Calls.book().extensions
	for number: String in book:
		if number.length() < 3 or String(book[number].name).is_empty():
			continue
		var x := 0.012 + (row / 5) * 0.124
		var y := 0.1285 - (row % 5) * 0.0125
		card.append([number, 0.0088, x, y, "left"])
		card.append([String(book[number].name), 0.0088, x + 0.0215, y, "left"])
		row += 1
	Office80Print.add(_buttons, Vector3(0, 0, 0.0062), card, "#2a2522 r0.9", "sign", 4.0)
