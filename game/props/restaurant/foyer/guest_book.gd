class_name RestFoyerGuestBook
extends Prop
## The guest book on the console. The player can sign it. Later, when nobody has been
## looking, somebody has signed underneath and left the line empty.

const PAGE := Vector2(0.19, 0.25)
const TILT := 0.12
const LONGEST := 24
const LEFT := "Dinner was a long quiet river.\nO. Vance\n\nMy husband wept at the sole.\nHe is a fishmonger.\nMme B.\n\nWe asked for nobody's table.\nIt was taken.\nThe Harrows"
const RIGHT := "The oysters looked at me kindly.\nCapt. G.\n\nIvy was here.\nShe washed up.\n"

var signed_name := ""
var answered := false

var _book: Node3D
var _station: PropStation
var _page: Label3D
var _typing := false
var _typed := ""


func _ready() -> void:
	remember()
	_book = pivot(Vector3(0, 0.022, 0))
	_book.rotation.x = TILT
	rounded(Vector3(PAGE.x * 2 + 0.024, 0.01, PAGE.y + 0.02), 0.004, Vector3(0, -0.01, 0), "#4b2440 r0.5", _book)
	for side: float in [-1.0, 1.0]:
		box(Vector3(PAGE.x, 0.01, PAGE.y), Vector3(side * PAGE.x / 2.0, 0, 0), "#efe6d0 r0.9", _book)
		var label := words(LEFT if side < 0 else "", 0.0135, Vector3(side * PAGE.x / 2.0, 0.0058, 0), Color("25356b"), "hand", _book)
		label.rotation.x = -PI / 2.0
		label.line_spacing = -4.0
		if side > 0:
			_page = label
	var pen := pivot(Vector3(0.2, 0.012, 0.09))
	pen.rotation = Vector3(0, 0.9, PI / 2.0)
	lathe([Vector2(0, -0.07), Vector2(0.004, -0.05), Vector2(0.005, 0.02), Vector2(0.002, 0.08), Vector2(0, 0.082)], Vector3.ZERO, "#b99a55 r0.28 m0.9", pen)
	_station = station("Sign the guest book", "", Vector3(PAGE.x * 2, 0.07, PAGE.y), Vector3(0, 0.03, 0), Vector3(0, 0.36, 0.12), Vector3(0, 0.02, 0.0))
	_station.field_of_view = 52.0
	_station.event_name = &"item_read"
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_say_keys)
	_station.finished.connect(func() -> void:
		_typing = false
		_typed = ""
		_show())
	HotelPaper.every(self, 4.0, _maybe_answer)
	_show()
	Blocks.light_from_probes(self)


func capture() -> Dictionary:
	return {"name": signed_name, "answered": answered}


func restore(state: Dictionary) -> void:
	signed_name = String(state.get("name", ""))
	answered = bool(state.get("answered", false))
	_show()


func _say_keys() -> void:
	_station.say_hint("Type your name      [Enter]  Sign" if _typing else "[E]  Sign your name      [Esc]  Step back" if signed_name.is_empty() else "[Esc]  Step back")


func _on_pressed(event: InputEvent) -> void:
	if not _typing:
		if event.is_action_pressed(&"interact") and not event.is_echo():
			if signed_name.is_empty():
				_typing = true
				_show()
				_say_keys()
			else:
				_station.leave()
		return
	if event is InputEventJoypadButton and event.is_action_pressed(&"interact"):
		write_name(_typed)
		return
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	get_viewport().set_input_as_handled()
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		write_name(_typed)
		return
	if key.keycode == KEY_BACKSPACE:
		_typed = _typed.left(-1)
	elif key.unicode >= 32 and key.unicode != 127 and _typed.length() < LONGEST:
		_typed += char(key.unicode)
	_show()


func write_name(text: String) -> void:
	_typing = false
	_typed = ""
	signed_name = text.strip_edges()
	if signed_name.is_empty():
		signed_name = "Somebody"
	sound("hotel_pen", Vector3(0, 0.05, 0), -6.0)
	Captions.say(self, "The ink dries at once.")
	_show()
	_say_keys()


func _maybe_answer() -> void:
	var restaurant := Personne.of(self)
	if answered or signed_name.is_empty() or restaurant == null or _station.in_use() or HotelPaper.is_near(self, 6.0) or restaurant.is_watched(_book.global_position):
		return
	answered = true
	_show()


func _show() -> void:
	var text := RIGHT
	if _typing:
		text += "\n" + _typed + "_"
	elif signed_name.is_empty():
		text += "\nx ........................"
	else:
		text += "\n" + signed_name
	if answered:
		text += "\n\nThe same evening.\nExcellent, as always.\n\n........................"
	_page.text = text
