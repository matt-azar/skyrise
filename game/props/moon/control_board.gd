extends Prop
## Peg's noticeboard. The station log is the big sheet: her lines from earlier
## today, and then whatever the visitor has done, as it is done.

const SHEET := Vector2(0.62, 0.8)
const PIXELS := Vector2i(930, 1200)
const AT := Vector3(-0.38, 0.03, 0.03)
const LINES := 13
const HINT := "[A] [D]  Turn the sheets     [Space]  Step back"

## The minute each line was written, by its id.
var minutes: Dictionary = {}

var _art: BackRoomArt
var _station: PropStation
var _own: Array = []
var _lines: Dictionary = {}
var _back := 0 # Sheets turned back.
var _elapsed := 0.0


func _ready() -> void:
	remember()
	_own = Building.read_json("res://data/moon/moon_control.json").log
	_lines = Building.read_json(MoonBase.LOG)
	_art = BackRoomArt.add(self, PIXELS, SHEET, AT, _paint, 0.12)
	for x: float in [-0.27, 0.27]:
		ball(0.011, AT + Vector3(x, SHEET.y / 2.0 - 0.03, 0.006), "#d2571e r0.4")
	_station = station("Read the station log", HINT, Vector3(SHEET.x, SHEET.y, 0.05), AT, AT + Vector3(0, 0, 0.74), AT)
	_station.pressed.connect(_on_pressed)
	FloorManager.when_complete(func() -> void:
		var base := MoonBase.of(self)
		if base != null:
			base.logged.connect(_on_logged)
			base.restored.connect(_art.repaint)
			_art.repaint())


func capture() -> Variant:
	return minutes


func restore(state: Variant) -> void:
	minutes = (state as Dictionary).duplicate()
	_art.repaint()


## Every line there is to read now, as [time, words, whether it is the visitor's].
func written() -> Array[Array]:
	var all: Array[Array] = []
	for line: Array in _own:
		all.append([line[0], line[1], false])
	var base := MoonBase.of(self)
	if base != null:
		for id: String in base.entries:
			if _lines.has(id):
				var minute := 22 * 60 + 7 + int(minutes.get(id, 1))
				all.append(["%d:%02d PM" % [(minute / 60 - 1) % 12 + 1, minute % 60], _lines[id], true])
	return all


func _process(delta: float) -> void:
	_elapsed += delta


func _on_logged(id: String) -> void:
	minutes[id] = 1 + int(_elapsed / 60.0)
	_back = 0
	_art.repaint()
	sound("page", AT, -18.0, 1.3)


func _on_pressed(event: InputEvent) -> void:
	var last := maxi(0, ceili(float(written().size()) / LINES) - 1)
	var turn := int(event.is_action_pressed(&"left")) - int(event.is_action_pressed(&"right"))
	if event.is_action_pressed(&"fire"):
		_station.leave()
	elif turn != 0 and clampi(_back + turn, 0, last) != _back:
		_back = clampi(_back + turn, 0, last)
		sound("page", AT, -8.0)
		_art.repaint()


func _paint(canvas: Control) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color("ece6d2"))
	var ink := Color("2a2d2e")
	BackRoomArt.write(canvas, "STATION LOG", Vector2(60, 74), 58, ink, "sign", false)
	BackRoomArt.write(canvas, "Sunday, July 20, 1969", Vector2(60, 132), 28, ink, "typed", false)
	BackRoomArt.write(canvas, "kept by P. Sorrell", Vector2(560, 132), 38, Color("25356b"), "hand", false)
	canvas.draw_line(Vector2(50, 168), Vector2(880, 168), Color("d2571e"), 4.0)
	canvas.draw_line(Vector2(222, 168), Vector2(222, 1170), Color(0.82, 0.34, 0.12, 0.35), 2.0)
	var all := written()
	var sheets := maxi(1, ceili(float(all.size()) / LINES))
	var first := (sheets - 1 - mini(_back, sheets - 1)) * LINES
	var hand := Lettering.font("hand")
	var y := 214.0
	for i: int in range(first, mini(first + LINES, all.size())):
		var line := all[i]
		var ours: bool = line[2]
		BackRoomArt.write(canvas, line[0], Vector2(56, y), 27, ink, "typed", false)
		var words_left := String(line[1])
		var size := 40
		while not words_left.is_empty():
			var row := words_left
			while hand.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > 630.0:
				row = row.get_slice(" ", 0) if row.get_slice_count(" ") < 2 else row.left(row.rfind(" "))
			BackRoomArt.write(canvas, row, Vector2(240, y), size, Color("a03028") if ours else Color("25356b"), "hand", false)
			words_left = words_left.substr(row.length()).strip_edges()
			y += 46.0
		canvas.draw_line(Vector2(50, y - 18), Vector2(880, y - 18), Color(0.3, 0.4, 0.5, 0.22), 1.5)
		y += 14.0
	if all.size() <= _own.size() and first == 0:
		BackRoomArt.write(canvas, "Anybody who comes by: write it down!  - P.", Vector2(240, y + 24), 36, Color("25356b"), "hand", false)
