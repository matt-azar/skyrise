class_name HauntedTelegraph
extends HauntedProp
## A telegraph key. Tap and hold to send Morse. Wait, and the other end answers.

const CODE: Dictionary[String, String] = {
	"A": ".-", "B": "-...", "C": "-.-.", "D": "-..", "E": ".", "F": "..-.", "G": "--.", "H": "....", "I": "..", "J": ".---", "K": "-.-", "L": ".-..", "M": "--",
	"N": "-.", "O": "---", "P": ".--.", "Q": "--.-", "R": ".-.", "S": "...", "T": "-", "U": "..-", "V": "...-", "W": ".--", "X": "-..-", "Y": "-.--", "Z": "--..",
}
const REPLIES: Dictionary[String, String] = {
	"HELLO": "HELLO", "HI": "HI", "WHO": "MERROW CELLAR", "SOS": "SAY WHERE", "YES": "GOOD", "NO": "VERY WELL", "PIP": "NOT SEEN TODAY",
	"BYE": "GOOD NIGHT", "HELP": "SAY WHERE", "AMBROSE": "IN THE LABORATORY", "WHERE": "WALL STREET", "WHY": "NO REASON GIVEN", "LOVE": "SENT ON",
}
const OTHERS: Array[String] = ["SAY AGAIN", "LINE IS POOR", "PLEASE REPEAT"]
const DOT := 0.085
const LONG := 0.2 # A longer press is a dash.
const LETTER := 0.65 # Silence that ends a letter.
const WORD := 2.1 # Silence that ends the message.
const TAPE := Vector3(0.24, 0.075, 0.1)

var sent := ""
var got := ""

var _station: PropStation
var _key: Node3D
var _tone: AudioStreamPlayer3D
var _paper: Label3D
var _down := false
var _since := 0.0
var _signs := ""
var _answering := false
var _next := 0


func _ready() -> void:
	# A mahogany board with the pivot posts, spring, contact and terminals, and a reel of tape.
	rounded(Vector3(0.11, 0.022, 0.27), 0.006, Vector3(-0.12, 0.011, 0.05), "haunted_wood")
	for x: float in [-0.138, -0.102]:
		box(Vector3(0.008, 0.052, 0.02), Vector3(x, 0.048, 0.055), "haunted_brass")
	cylinder(0.003, 0.046, Vector3(-0.12, 0.074, 0.055), "haunted_iron").rotation.z = PI / 2.0
	cylinder(0.009, 0.014, Vector3(-0.12, 0.029, -0.045), "haunted_brass")
	for i: int in 4:
		cylinder(0.008, 0.0028, Vector3(-0.12, 0.026 + i * 0.01, 0.0), "haunted_iron")
	for x: float in [-0.155, -0.085]:
		cylinder(0.009, 0.016, Vector3(x, 0.03, -0.065), "haunted_brass")
		tube([Vector3(x, 0.034, -0.065), Vector3(x * 1.06 + 0.008, 0.012, -0.09), Vector3(x, 0.006, -0.16)] as Array[Vector3], 0.0026, "#5a2a1a r0.7")
	var reel := Vector3(TAPE.x + 0.16, 0.07, TAPE.z)
	box(Vector3(0.05, 0.016, 0.07), Vector3(reel.x, 0.008, reel.z), "haunted_wood")
	box(Vector3(0.012, 0.06, 0.012), Vector3(reel.x, 0.04, reel.z - 0.028), "haunted_brass")
	cylinder(0.052, 0.014, reel, "#e8ddc0 r0.9").rotation.x = PI / 2.0
	cylinder(0.014, 0.018, reel, "haunted_brass").rotation.x = PI / 2.0
	_key = pivot(Vector3(-0.12, 0.075, 0.06))
	box(Vector3(0.016, 0.01, 0.2), Vector3(0, 0, -0.02), "haunted_brass", _key)
	lathe([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.026, 0.01), Vector2(0.024, 0.018), Vector2(0, 0.02)], Vector3(0, 0.006, 0.07), "#14110e r0.3", _key)
	_tone = loop("loop_haunted_lab_tone", Vector3(-0.12, 0.1, 0.05), -18.0, 9.0)
	_paper = words("", 0.034, TAPE + Vector3(0, 0.0035, 0), Color("22201a"), "typed")
	_paper.rotation.x = -PI / 2.0
	_station = station("Use the telegraph", "Tap [E] for a dot, hold it for a dash. Then wait.", Vector3(0.62, 0.2, 0.4), Vector3(0, 0.1, 0.02), Vector3(0.05, 0.52, 0.42), Vector3(0.05, 0.05, 0.03))
	_station.name = "Key"
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and not event.is_echo():
			press_key(true)
		elif event.is_action_released(&"fire"):
			press_key(false))
	_station.finished.connect(func() -> void: press_key.call_deferred(false))


func press_key(now: bool) -> void:
	if now == _down or _answering:
		return
	_down = now
	_key.rotation.x = 0.045 if now else 0.0
	sound("haunted_lab_sounder", Vector3(-0.12, 0.08, 0), -10.0, 1.0 if now else 1.2)
	if now:
		_tone.play()
	else:
		_tone.stop()
		_signs += "-" if _since > LONG else "."
	_since = 0.0


static func read(signs: String) -> String:
	for letter: String in CODE:
		if CODE[letter] == signs:
			return letter
	return "?"


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	_since += delta
	if _down or _answering:
		return
	if not _signs.is_empty() and _since > LETTER:
		sent += read(_signs)
		_signs = ""
		_show()
	elif _signs.is_empty() and not sent.is_empty() and _since > WORD:
		answer()


func answer() -> void:
	var words_back: String = REPLIES.get(sent, "")
	if words_back.is_empty():
		words_back = OTHERS[_next % OTHERS.size()]
		_next += 1
	fact("haunted_lab_telegraph")
	_answering = true
	got = ""
	for letter: String in words_back:
		if letter == " ":
			await get_tree().create_timer(DOT * 4.0).timeout
		else:
			for sign: String in CODE[letter]:
				_key.rotation.x = 0.045 # It works itself.
				_tone.play()
				await get_tree().create_timer(DOT if sign == "." else DOT * 2.6).timeout
				_tone.stop()
				_key.rotation.x = 0.0
				await get_tree().create_timer(DOT * 0.7).timeout
			await get_tree().create_timer(DOT * 1.6).timeout
		got += letter
		_show()
	Captions.say(self, got.capitalize() + ".")
	_answering = false
	sent = ""


func _show() -> void:
	_paper.text = "%s\n%s" % ["YOU  " + sent.right(12), "     " + got.right(16)]
