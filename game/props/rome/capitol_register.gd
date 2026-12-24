class_name RomeCapitolRegister
extends RomeCapitolBook
## "How many ages hence / Shall this our lofty scene be acted over." Every performance
## of the murder so far, and some that have not happened. Tonight's is added when the
## Senate rises. Space hears how the last line was said there.

const FILE := "res://data/julius_caesar/capitol_register.json"
const NIGHTS_SHOWN := 4

var heard := 0

var _book: Dictionary
var _voice: Voice


func _ready() -> void:
	_book = Building.read_json(FILE)
	super()
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0))


func use(by: Player) -> void:
	super(by)
	if player != null:
		hint = "[A] [D]  Turn pages      [Space]  Hear it as it was said there      [Esc]  Step away"
		player.hint_changed.emit(hint)


func _station_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and not event.is_action_pressed(&"interact"):
		hear()
	else:
		super(event)


func hear() -> void:
	if _voice.is_speaking():
		return
	heard += 1
	var pages: Array = _book.pages
	if page == 0:
		_voice.speak("rome_capitol/ages")
	elif page <= pages.size():
		_voice.speak("rome_capitol_night/" + String(pages[page - 1].voice))
	else:
		_voice.speak("rome_capitol/et_tu")


func _finish() -> void:
	super()
	if _voice.is_inside_tree(): # Not when the whole floor is going.
		_voice.quiet()


func _on_news(what: StringName, _about: Dictionary) -> void:
	if what == &"ides":
		_write()
		page = (data.pages as Array).size() - 1
		_draw_page()


func _write() -> void:
	var made: Array = [[{"gap": 60}, {"title": _book.title, "center": true, "points": 76}, {"line": true}, {"gap": 30}, {"text": _book.quote, "center": true, "points": 42}, {"gap": 40},
			{"small": "A register of performances. Please enter the state, the accent, and whether he got up afterward.", "center": true, "points": 32}]]
	for leaf: Dictionary in _book.pages:
		var blocks: Array = [{"small": "Acted over", "points": 28}, {"line": true}, {"gap": 10}]
		for row: Array in leaf.rows:
			blocks.append_array([{"text": row[0], "points": 40}, {"hand": row[1], "points": 48, "color": "3a2a22"}, {"gap": 14}])
		made.append(blocks)
	var rome := Rome.of(self)
	var nights: Array = rome.memory.get(RomeCapitol.NIGHTS, []) if rome != null else []
	var last: Array = [{"small": "Acted over", "points": 28}, {"line": true}, {"gap": 10}]
	if nights.is_empty():
		last.append_array([{"text": "Tonight. A tower, the thirty-second floor", "points": 40}, {"hand": "Accent: yours. The rest of the line is ruled, and waiting.", "points": 48, "color": "3a2a22"}])
	for i: int in range(maxi(0, nights.size() - NIGHTS_SHOWN), nights.size()):
		var answers: Array = nights[i].answers
		var ending: String = "constant" if not answers.is_empty() and answers[-1] == "refuse" else "moved"
		last.append_array([{"text": "A tower, the thirty-second floor" + ("" if i == 0 else ", again"), "points": 38}, {"hand": "Accent: yours. Caesar was %s, granted %d, and fell all the same." % [ending, answers.count("grant") - (1 if ending == "moved" else 0)], "points": 42, "color": "3a2a22"}, {"gap": 4}])
	made.append(last)
	data.pages = made
	page = clampi(page, 0, made.size() - 1)
	_draw_page()
