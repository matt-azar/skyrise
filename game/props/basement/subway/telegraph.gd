extends Prop
## A Morse key, a sounder and a paper tape. Someone at the other end reads it.

const CODE: Dictionary[String, String] = {".-": "A", "-...": "B", "-.-.": "C", "-..": "D", ".": "E", "..-.": "F", "--.": "G", "....": "H", "..": "I", ".---": "J",
	"-.-": "K", ".-..": "L", "--": "M", "-.": "N", "---": "O", ".--.": "P", "--.-": "Q", ".-.": "R", "...": "S", "-": "T", "..-": "U", "...-": "V", ".--": "W",
	"-..-": "X", "-.--": "Y", "--..": "Z", ".----": "1", "..---": "2", "...--": "3", "....-": "4", ".....": "5", "-....": "6", "--...": "7", "---..": "8", "----.": "9", "-----": "0"}
const DOT := 0.09
const LONG := 0.22 ## A press at least this long is a dash.
const ANSWERS: Dictionary[String, String] = {"SOS": "ALL WELL HERE", "HI": "HELLO AGAIN", "HELLO": "HELLO AGAIN", "TRAIN": "ON TIME", "WHO": "SAME AS YOU", "WHERE": "BELOW", "E": "PRACTISE", "T": "PRACTISE"}
const OTHERS: Array[String] = ["RECEIVED", "SAY AGAIN", "ONE MORE STOP", "KEEP THE LAMPS LIT", "NOT YET"]

var tape := ""

var _station: PropStation
var _key: Node3D
var _arm: Node3D
var _label: Label3D
var _marks := ""
var _word := ""
var _down := false
var _pressed := 0.0
var _idle := 0.0
var _answering := false
var _count := 0


func _ready() -> void:
	_key = pivot(Vector3(0.16, 0.8, 0.12))
	box(Vector3(0.012, 0.01, 0.15), Vector3(0, 0.03, 0), "brass", _key)
	cylinder(0.018, 0.012, Vector3(0, 0.045, 0.065), "#14110f r0.3", _key)
	_arm = pivot(Vector3(-0.2, 0.84, -0.08))
	box(Vector3(0.1, 0.012, 0.016), Vector3(0.0, 0.03, 0), "brass", _arm)
	var strip := box(Vector3(0.34, 0.001, 0.034), Vector3(-0.06, 0.792, 0.17), "#efe4c6 r0.8")
	strip.visibility_range_end = 12.0
	_label = words("", 0.019, Vector3(0.1, 0.794, 0.17), Color("2a2620"), "typed")
	_label.rotation.x = -PI / 2.0
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_station = station("Use the telegraph key", "[Space]  Key: short for a dot, long for a dash     [Esc]  Leave", Vector3(0.7, 0.3, 0.4), Vector3(0, 0.9, 0.05), Vector3(0, 1.3, 0.56), Vector3(0, 0.82, 0.02))
	set_process(false)
	_station.began.connect(set_process.bind(true))
	_station.finished.connect(func() -> void:
		_finish_word()
		if not _answering:
			set_process(false))


func _process(delta: float) -> void:
	var down := _station.is_held() and not _answering
	if down != _down:
		_down = down
		_click(down)
		_key.rotation.x = 0.06 if down else 0.0
		if down:
			_pressed = 0.0
		else:
			_marks += "-" if _pressed >= LONG else "."
			_idle = 0.0
	if _down:
		_pressed += delta
		return
	_idle += delta
	if not _marks.is_empty() and _idle > 0.55:
		var letter: String = CODE.get(_marks, "?")
		_marks = ""
		_word += letter
		_print(letter)
	elif not _word.is_empty() and _idle > 2.4:
		_finish_word()


func _finish_word() -> void:
	if _word.is_empty() or _answering:
		return
	var said := _word
	_word = ""
	fact("subway_telegraph")
	_answer(ANSWERS.get(said, OTHERS[_count % OTHERS.size()]))
	_count += 1


func _answer(text: String) -> void:
	_answering = true
	_print("  ")
	await get_tree().create_timer(1.2).timeout
	var back: Dictionary[String, String] = {}
	for code: String in CODE:
		back[CODE[code]] = code
	for letter: String in text:
		if not is_inside_tree():
			return
		if letter != " ":
			for mark: String in back[letter]:
				_click(true)
				await get_tree().create_timer(DOT * (2.6 if mark == "-" else 1.0)).timeout
				_click(false)
				await get_tree().create_timer(DOT * 0.8).timeout
		_print(letter)
		await get_tree().create_timer(DOT * 1.6).timeout
	Captions.say(self, "The tape reads: %s." % text)
	_print("  ")
	_answering = false
	if not _station.in_use():
		set_process(false)


func _click(down: bool) -> void:
	if not is_inside_tree():
		return
	sound("subway_sounder_down" if down else "subway_sounder_up", Vector3(-0.2, 0.86, 0), -4.0, randf_range(0.98, 1.03))
	_arm.rotation.z = -0.07 if down else 0.05


func _print(letters: String) -> void:
	tape = (tape + letters).right(26)
	_label.text = tape
