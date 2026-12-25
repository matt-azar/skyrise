extends Prop
## An Orbex 2000 on demonstration. It answers, after a while, if typed to.

const WIDE := 34
const LINES := 9
const HELLO: Array[String] = ["ORBEX 2000  NOW IN AQUA", "56K FREE", "READY."]
const ANSWERS: Array[String] = ["SYNTAX ERROR", "UNKNOWN COMMAND", "TYPE HELP FOR A LIST", "THIS IS A DEMONSTRATION MODEL"]
## Words it knows, and what it says to them.
const KNOWN := {
	"HELLO": "HELLO. YOU ARE CUSTOMER 1.", "HELP": "HELLO RUN LOAD LIST MAIL WEB BYE", "RUN": "NO PROGRAM IN MEMORY", "WHO": "ORBEX 2000, SERIAL 004417", "LOAD": "INSERT DISC",
	"MAIL": "NO MAIL", "WEB": "DIALING. LINE IS BUSY.", "2000": "THIS MODEL IS READY FOR THE YEAR 2000",
	"57": "57", "PRINT": "NO PRINTER FOUND", "GAME": "INSERT GAME DISC", "BYE": "GOODBYE", "LIST": "NO FILES",
}

var said: Array[String] = []

var _station: PropStation
var _screen: Label3D
var _typed := ""
var _thinking := false
var _turn := 0


func _ready() -> void:
	said.assign(HELLO)
	_screen = words("", 0.0195, Vector3(-0.2, 1.285, 0.129), Color("a8b0ff"), "terminal")
	_screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_screen.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_screen.visibility_range_end = 9.0
	_station = station("Type something", "Type, then [Enter]      [Esc]  Leave", Vector3(0.6, 0.55, 0.4), Vector3(0, 1.05, 0.2), Vector3(0, 1.34, 0.62), Vector3(0, 1.19, 0.1))
	_station.pressed.connect(_on_key)
	_show()


func enter(line: String) -> void:
	_say(line)
	_typed = ""
	_thinking = true
	_show()
	await get_tree().create_timer(0.7, false).timeout
	if not is_inside_tree():
		return
	_thinking = false
	var answer := ANSWERS[_turn % ANSWERS.size()]
	var known := false
	for word: String in KNOWN:
		if not known and word in line:
			answer = KNOWN[word]
			known = true
	if not known:
		_turn += 1
	sound("mall_beep", Vector3(0, 1.1, 0.2), -20.0, 0.5)
	_say(answer)
	_show()


func _on_key(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or _thinking:
		return
	if key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if not key.echo and not _typed.strip_edges().is_empty():
			enter(_typed)
	elif key.physical_keycode == KEY_BACKSPACE:
		_typed = _typed.left(-1)
	elif key.unicode >= 32 and key.unicode < 127 and _typed.length() < WIDE:
		_typed += char(key.unicode).to_upper()
		sound("mall_key", Vector3(0, 0.8, 0.3), -22.0, randf_range(0.5, 0.6))
	_show()


func _say(line: String) -> void:
	said.append(line)
	while said.size() > LINES - 1:
		said.pop_front()


func _show() -> void:
	_screen.text = "\n".join(said) + "\n" + _typed + ("" if _thinking else "\u2588")
