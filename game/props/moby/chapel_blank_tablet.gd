class_name MobyChapelBlankTablet
extends MobyChapelTablet
## The tablet with room for a name. Type one, and it is drawn on the stone in
## pencil. Enter cuts it, letter by letter, and it stays.

const MOST := 22
const LINE := 0.058 # Height of the middle of the room for a name, above the tablet's middle, as a share of its height.
const PENCIL := Color(0.45, 0.45, 0.47, 0.75)
const CUT := Color(0.40, 0.395, 0.385)
const EVERY := 0.24 # Seconds a letter takes.

var carved := "" ## What has been cut.
var drawn := "" ## What is only in pencil.

var _cut_label: Label3D
var _pencil_label: Label3D
var _light_label: Label3D
var _cutting := false


func _ready() -> void:
	super()
	remember()
	var at := Vector3(0, SIZE.y * LINE, FRONT + 0.002)
	_light_label = words("", 0.066, at + Vector3(0.0015, -0.0015, 0), Color(1, 1, 0.98), "serif_bold")
	_cut_label = words("", 0.066, at + Vector3(0, 0, 0.0005), CUT, "serif_bold")
	_pencil_label = words("", 0.066, at + Vector3(0, 0, 0.001), PENCIL, "serif")
	for label: Label3D in [_cut_label, _pencil_label, _light_label]:
		label.shaded = true
	reading.pressed.connect(_on_pressed)
	reading.finished.connect(func() -> void:
		if not _cutting:
			drawn = ""
			_write())
	_write()


func _prompt() -> String:
	return "Look at the new tablet"


func _hint() -> String:
	return "[A] to [Z]  Draw a name      [Enter]  Cut it      [Esc]  Step back"


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or _cutting:
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		cut()
	elif key.keycode == KEY_BACKSPACE:
		if drawn.is_empty() and not carved.is_empty():
			carved = ""
			sound("moby_chapel_wool", Vector3(0, 0, 0.1), -4.0, 0.7)
			Captions.say(self, "The name is filled with plaster and rubbed smooth.")
		drawn = drawn.left(-1)
		_write()
	elif key.unicode >= 32:
		draw_letter(String.chr(key.unicode))


func draw_letter(letter: String) -> void:
	letter = letter.to_upper()
	if not carved.is_empty() or drawn.length() >= MOST or not (letter in "ABCDEFGHIJKLMNOPQRSTUVWXYZ .-’'&" or letter.to_lower() != letter):
		if not carved.is_empty():
			reading.say_hint("[Backspace]  Have the name filled in")
		return
	drawn += "’" if letter == "'" else letter
	sound("moby_chapel_wool", Vector3(0, 0, 0.1), -16.0, 1.9)
	_write()


func cut() -> void:
	drawn = drawn.strip_edges()
	if drawn.is_empty() or _cutting:
		return
	_cutting = true
	while not drawn.is_empty():
		var letter := drawn.left(1)
		drawn = drawn.substr(1)
		carved += letter
		if letter != " ":
			sound("moby_chapel_chisel_%d" % randi_range(1, 3), Vector3(0, SIZE.y * LINE, 0.1), -5.0, randf_range(0.94, 1.08))
		_write()
		await get_tree().create_timer(EVERY).timeout
		if not is_inside_tree():
			return
	_cutting = false
	Captions.say(self, "“Yes, Ishmael, the same fate may be thine. But somehow I grew merry again.”", 6.0)


func _write() -> void:
	# The pencil keeps its place while the chisel catches up with it.
	_cut_label.text = carved
	_light_label.text = carved
	_pencil_label.text = drawn
	var font := _cut_label.font
	var whole := font.get_string_size(carved, 0, -1, 64).x
	var ahead := font.get_string_size(drawn, 0, -1, 64).x
	var room := SIZE.x * 0.80
	var size := minf(0.066 / 64.0, room / maxf(whole + ahead, 1.0))
	var start := -(whole + ahead) * size / 2.0
	for label: Label3D in [_cut_label, _pencil_label, _light_label]:
		label.pixel_size = size
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_cut_label.position.x = start + whole * size / 2.0
	_light_label.position.x = _cut_label.position.x + 0.0015
	_pencil_label.position.x = start + (whole + ahead / 2.0) * size


func capture() -> Variant:
	return carved + drawn if _cutting else carved


func restore(state: Variant) -> void:
	carved = String(state).left(MOST)
	_write()
