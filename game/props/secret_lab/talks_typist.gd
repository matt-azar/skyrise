class_name LabTalksTypist
extends Prop
## A machine that writes down what the recorder plays, letter by letter. Its paper can
## be read back to the beginning.

const GROUP := &"lab_talks_typist"
const WIDE := 40
const SHOWN := 15
const SPEED := 34.0
const LONGEST := 420
const START: Array[String] = ["         TRANSCRIPT", "", "VISITOR  (Comes in. Reads this.)", ""]

var rows: Array[String] = []

var _to_type := ""
var _part := 0.0
var _label: Label3D
var _sound: AudioStreamPlayer3D
var _head: Node3D
var _back := 0 # Rows scrolled back.
var _station: PropStation


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	rows.assign(START)
	var paper := pivot(Vector3(0, 0.2, -0.045))
	paper.rotation.x = -0.22
	part(LabTalksKit.box(Vector3(0.27, 0.27, 0.0012), "#ece6d4 r0.85"), Vector3(0, 0.115, 0), paper)
	_label = words("", 0.0128, Vector3(-0.123, 0.03, 0.0016), Color("26241f"), "typed", paper)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_label.line_spacing = -1.0
	_label.font_size = 40
	_label.pixel_size = 0.0128 / 40.0
	_label.visibility_range_end = 5.0
	_head = pivot(Vector3(-0.11, 0.205, -0.03))
	part(LabTalksKit.join([[LabTalksKit.soft(Vector3(0.022, 0.03, 0.02), 0.004, LabTalksKit.DARK), Vector3.ZERO], [LabTalksKit.box(Vector3(0.004, 0.016, 0.01), "#a81f6b r0.5"), Vector3(0, 0.018, -0.004)]]), Vector3.ZERO, _head)
	part(LabTalksKit.printed("typer", 0.022), Vector3(0, 0.055, 0.1615))
	_sound = loop("loop_lab_talks_typing", Vector3(0, 0.2, 0), -13.0, 8.0)
	_station = station("Read the transcript", "[W] [S]  Up and down      [Esc]  Step away", Vector3(0.31, 0.22, 0.12), Vector3(0, 0.34, -0.04), Vector3(0, 0.36, 0.34), Vector3(0, 0.315, -0.06))
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(func() -> void:
		_back = 0
		_show())
	handle("Feed the paper", Vector3(0.08, 0.09, 0.12), Vector3(0.21, 0.19, -0.05), func(_player: Player) -> void:
		sound("lab_talks_carriage", Vector3(0, 0.2, 0), -8.0)
		_new_row("")
		_show())
	set_process(false)
	_show()


func capture() -> Variant:
	return rows


func restore(state: Variant) -> void:
	rows.assign((state as Array).map(func(row: Variant) -> String: return String(row)))
	if rows.is_empty():
		rows.assign(START)
	_show()


## The heading over a tape, unless the last thing written was one.
func head(title: String) -> void:
	_finish_row()
	for row: String in ["", "--- %s ---" % title.to_upper(), ""]:
		_new_row(row)
	_show()


func write(who: String, text: String) -> void:
	_finish_row()
	_to_type = "\n".join(_wrap(who.rpad(9) + text))
	_new_row("")
	set_process(true)


## True once everything it heard is on the paper.
func is_done() -> bool:
	return _to_type.is_empty()


func _wrap(text: String) -> Array[String]:
	var made: Array[String] = []
	var line := ""
	for word: String in text.split(" "):
		if line.length() + word.length() + 1 > WIDE and not line.strip_edges().is_empty():
			made.append(line)
			line = " ".repeat(9) + word
		else:
			line += (" " if not line.is_empty() else "") + word
	made.append(line)
	return made


func _finish_row() -> void:
	while not _to_type.is_empty():
		_strike()


func _strike() -> void:
	var letter := _to_type[0]
	_to_type = _to_type.substr(1)
	if letter == "\n":
		_new_row("")
		sound("lab_talks_carriage", Vector3(0, 0.2, 0), -16.0)
	else:
		rows[-1] += letter


func _new_row(text: String) -> void:
	rows.append(text)
	if rows.size() > LONGEST:
		rows = rows.slice(rows.size() - LONGEST)


func _process(delta: float) -> void:
	if _to_type.is_empty():
		_sound.stop()
		set_process(false)
		return
	if not _sound.playing:
		_sound.play()
	_part += delta * SPEED
	while _part >= 1.0 and not _to_type.is_empty():
		_part -= 1.0
		_strike()
	_show()


func _show() -> void:
	var last := maxi(rows.size() - _back, mini(SHOWN, rows.size()))
	_label.text = "\n".join(rows.slice(maxi(last - SHOWN, 0), last))
	_head.position.x = -0.12 + 0.24 * minf(rows[-1].length() / float(WIDE), 1.0)


func _on_pressed(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"forward", true)) - int(event.is_action_pressed(&"back", true))
	if step != 0:
		_back = clampi(_back + step * 3, 0, maxi(rows.size() - SHOWN, 0))
		sound("lab_talks_stopwatch", Vector3(0, 0.2, 0), -20.0, 0.7)
		_show()
