class_name RomeStreetPainter
extends Prop
## A wall for election notices, a pot of red paint and a brush. Choose somebody to vote
## for and paint it up, a letter at a time.

const NOTICES: Array[String] = [
	"VOTE FOR GAIVS\nHE BAKES GOOD BREAD",
	"THE FRVIT SELLERS\nASK FOR MARCVS",
	"THE COBBLER FOR AEDILE\nA MENDER OF SOLES",
	"VOTE FOR SEXTVS\nHE MENDED THE DRAINS",
	"VOTE FOR TITVS\nHE KEEPS HIS WORD",
	"CINNA THE POET\nREADS HERE TONIGHT",
	"HOVSE TO LET\nASK AT THE BAKERY",
]
const SPEED := 14.0 # Letters a second.

var notice := 0
var shown := NOTICES[0].length()

var _station: PropStation
var _words: Label3D
var _brush: Node3D
var _painted := 0.0


func _ready() -> void:
	remember()
	_words = RomeStreet.paint(words("", 0.21, Vector3(0, 1.88, 0.018), Color("8c1f17"), "serif_bold"))
	_words.line_spacing = -8.0
	_words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_station = station("Paint a notice", "", Vector3(2.7, 1.1, 0.2), Vector3(0, 1.55, 0.08), Vector3(0, 1.6, 1.75), Vector3(0, 1.55, 0))
	_station.field_of_view = 62.0
	_station.began.connect(_begin)
	_station.finished.connect(_stop)
	_station.pressed.connect(_press)
	_brush = pivot(Vector3.ZERO)
	var made := BowlingAssembly.new()
	made.tube([Vector3(0, 0, 0.03), Vector3(0.02, -0.12, 0.2)], 0.008, "#8a6238 r0.7")
	made.ball(Vector3(0.03, 0.03, 0.06), Vector3(0, 0.0, 0.02), "#8c1f17 r0.5", Vector3(-30, 0, 0), 8)
	part(made.build(), Vector3.ZERO, _brush)
	_show()
	set_process(false)


func _begin() -> void:
	_painted = shown
	set_process(true)
	_say()


func _say() -> void:
	_station.say_hint("[A] [D]  Another notice      Hold [Space]  Paint it" if shown < NOTICES[notice].length() else "[A] [D]  Whitewash it and choose another")


func _press(event: InputEvent) -> void:
	var step := 1 if event.is_action_pressed(&"right") else -1 if event.is_action_pressed(&"left") else 0
	if step != 0:
		notice = posmod(notice + step, NOTICES.size())
		shown = 0
		_painted = 0.0
		sound("rome_street_brush", _words.position, -10.0, 0.8)
		_show()
		_say()


func _process(delta: float) -> void:
	if not _station.is_held() or shown >= NOTICES[notice].length():
		return
	_painted += delta * SPEED
	if int(_painted) != shown:
		shown = mini(int(_painted), NOTICES[notice].length())
		if shown % 4 == 1:
			sound("rome_street_brush", _words.position, -14.0, randf_range(0.95, 1.2))
		_show()
		if shown == NOTICES[notice].length():
			Captions.say(self, "The notice is finished.")
			_say()


func _stop() -> void:
	set_process(false)
	shown = NOTICES[notice].length() # Someone finishes what was started.
	_show()


func _show() -> void:
	var all := NOTICES[notice]
	var faint := _station.in_use() and shown < all.length()
	_words.text = all.substr(0, shown) if faint else all
	_brush.visible = _station.in_use()
	var line := _words.text.get_slice("\n", _words.text.count("\n"))
	var wide := _words.font.get_string_size(line, HORIZONTAL_ALIGNMENT_CENTER, -1, 64).x * _words.pixel_size
	_brush.position = Vector3(wide / 2.0, 1.72 - 0.27 * _words.text.count("\n"), 0.03)


func capture() -> Variant:
	return notice


func restore(state: Variant) -> void:
	notice = clampi(int(state), 0, NOTICES.size() - 1)
	shown = NOTICES[notice].length()
	_show()
