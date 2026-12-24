class_name LibBinderyProof
extends Prop
## A proof on the wall with one mistake in it, which nobody has found in thirty-one
## years. The words on it can be marked one by one with a blue pencil. Everyone reads
## the small type, which is perfect.

const SHEET := Vector2(0.5, 0.68)
const HEAD: Array[String] = ["THERE IS ONE", "MISTAKE IN THE", "THE PROOF BELOW"]
## From Areopagitica, https://www.gutenberg.org/ebooks/608
const BODY := "Many a man lives a burden to the earth; but a good book is the precious life-blood of a master spirit, embalmed and treasured up on purpose to a life beyond life."
const FOOT := "Find it and be paid a dollar. T. Wren"
const WRONG: Array[String] = ["No. That one is right. I checked it in 1911.", "Right as rain. Look again.", "Mr. Pym thought so too, until Thursday.", "No, but thank you for doubting it.", "That is how Milton wanted it."]

var tries := 0

var _words: Array[Dictionary] = [] # {"at": Rect2, "row": int, "word": String}
var _chosen := 0
var _ring: MeshInstance3D
var _station: PropStation


func _ready() -> void:
	remember()
	part(Ironwork.box(Vector3(SHEET.x, SHEET.y, 0.002), 0.0, "#e0d6ba r0.95"), Vector3(0, 0, 0.003))
	for side: float in [-1.0, 1.0]:
		ball(0.006, Vector3(side * (SHEET.x / 2.0 - 0.02), SHEET.y / 2.0 - 0.02, 0.006), "lib_brass_loose")
	var y := 0.265
	for line: String in HEAD:
		_lines(line, "serif_bold", 0.05, y)
		y -= 0.064
	y -= 0.012
	var line := ""
	for word: String in BODY.split(" "):
		if (line + word).length() > 25:
			_lines(line.strip_edges(), "serif", 0.032, y)
			y -= 0.043
			line = ""
		line += word + " "
	_lines(line.strip_edges(), "serif", 0.032, y)
	_lines(FOOT, "serif_italic", 0.026, -0.3)
	_ring = part(QuadMesh.new(), Vector3(0, 0, 0.0062))
	(_ring.mesh as QuadMesh).material = Blocks.material("#4a6fc0 r1 a0.4")
	_ring.hide()
	_station = station("Read the proof", "", Vector3(SHEET.x, SHEET.y, 0.05), Vector3(0, 0, 0.02), Vector3(0, 0, 0.74), Vector3.ZERO)
	_station.field_of_view = 56.0
	_station.event_name = &"item_read"
	_station.began.connect(func() -> void:
		_tell()
		_show())
	_station.finished.connect(_show)
	_station.pressed.connect(_on_pressed)
	var library := Lanthorn.of(self)
	if library != null:
		library.restored.connect(_show)


func found() -> bool:
	return bool(LibBinderyJob.shop(self).get("found", false))


func _tell() -> void:
	_station.say_hint("Found, after thirty-one years." if found() else "[A] [D] [W] [S]  Choose a word     [E]  Mark it     [Esc]  Give up, like everyone")


func _lines(line: String, face: String, height: float, y: float) -> void:
	var label := words(line, height, Vector3(0, y, 0.0045), Color("26211c"), face)
	label.visibility_range_end = 7.0
	var font := Lettering.font(face)
	var whole := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * label.pixel_size
	var row := 0 if _words.is_empty() else int(_words[-1].row) + 1
	var before := ""
	for word: String in line.split(" "):
		var from := font.get_string_size(before, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * label.pixel_size
		var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * label.pixel_size
		_words.append({"at": Rect2(from - whole / 2.0, y - height * 0.55, wide, height * 1.1), "row": row, "word": word})
		before += word + " "


func _show() -> void:
	_ring.visible = _station.in_use() or found()
	if found():
		_chosen = _answer()
	var at: Rect2 = _words[_chosen].at
	(_ring.mesh as QuadMesh).size = at.size + Vector2(0.012, 0.004)
	_ring.position = Vector3(at.get_center().x, at.get_center().y, 0.0062)


## The second of the two.
func _answer() -> int:
	for i: int in range(1, _words.size()):
		if _words[i].word == _words[i - 1].word:
			return i
	return 0


func _on_pressed(event: InputEvent) -> void:
	if found() or event.is_echo():
		return
	if event.is_action_pressed(&"right"):
		_chosen = posmod(_chosen + 1, _words.size())
	elif event.is_action_pressed(&"left"):
		_chosen = posmod(_chosen - 1, _words.size())
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		_leap(1 if event.is_action_pressed(&"back") else -1)
	elif event.is_action_pressed(&"fire") and _station._armed:
		_mark()
		return
	else:
		return
	_show()


## To the nearest word of the row above or below.
func _leap(way: int) -> void:
	var x: float = (_words[_chosen].at as Rect2).get_center().x
	var row: int = _words[_chosen].row + way
	var best := -1
	for i: int in _words.size():
		if _words[i].row == row and (best < 0 or absf((_words[i].at as Rect2).get_center().x - x) < absf((_words[best].at as Rect2).get_center().x - x)):
			best = i
	if best >= 0:
		_chosen = best


func _mark() -> void:
	tries += 1
	sound("lib_bindery_crease", Vector3.ZERO, -12.0, 1.4)
	if _chosen == _answer() or _chosen == _answer() - 1:
		LibBinderyJob.shop(self)["found"] = true
		_show()
		_tell()
		Captions.say(self, "“THE THE.” Thirty-one years. There is a dollar at the bottom of the paste. T. W.", 6.0)
	else:
		Captions.say(self, WRONG[tries % WRONG.size()], 3.0)


func capture() -> Dictionary:
	return {"tries": tries}


func restore(state: Dictionary) -> void:
	tries = int(state.get("tries", 0))
