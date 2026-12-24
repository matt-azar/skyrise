extends CasinoVowsProp
## The chapel's register. Every wedding here is written in by itself, and guests can sign.

const LINES := 8
const LONGEST := 24
const BEFORE: Array[Array] = [["11,058", "R. Finch and the Yellow Umbrella"], ["11,059", "Two Strangers, now one party of two"], ["11,060", "The Horizon & a Cadillac"], ["11,061", "Mr. and Mrs. Encore, again"], ["11,062", "Hob P. and a sign he made for her"]]

var signed: Array[String] = []

var _station: PropStation
var _rows: Array[Array] = []
var _guests: Array[Label3D] = []
var _typing := ""


func _ready() -> void:
	remember()
	var still := pivot(Vector3.ZERO)
	rounded(Vector3(0.5, 0.012, 0.34), 0.004, Vector3(0, 1.018, 0.02), "#8e2630 r0.6", still)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.235, 0.022, 0.31), 0.006, Vector3(side * 0.119, 1.03, 0.02), "#f3ead2 r0.95", still)
	merge_parts(still)
	for i: int in LINES:
		var z := -0.085 + i * 0.028
		_rows.append([_line(-0.225, z, 0.0095, Color("7a5a24"), "sign_light"), _line(-0.183, z, 0.0125, Color("22305c"), "hand")])
		_guests.append(_line(0.02, z, 0.0145, Color("22305c"), "hand"))
	for side: float in [-1.0, 1.0]:
		_line(-0.225 if side < 0.0 else 0.02, -0.117, 0.012, Color("c8452f"), "sign").text = "MARRIED HERE" if side < 0.0 else "GUESTS"
	var pen := cylinder(0.004, 0.15, Vector3(0.27, 1.02, 0.08), "#12595c r0.2")
	pen.rotation = Vector3(PI / 2.0, 0.4, 0)
	_station = station("Read the register", "Type your name      [Enter]  Sign      [Esc]  Leave", Vector3(0.5, 0.1, 0.36), Vector3(0, 1.05, 0.02), Vector3(0, 1.42, 0.2), Vector3(0, 1.03, 0.015))
	_station.field_of_view = 58.0
	_station.pressed.connect(_typed)
	_station.began.connect(_show)
	_station.finished.connect(func() -> void:
		_typing = ""
		_show())
	when_restored(func() -> void:
		_show()
		var service := CasinoVowsService.of(self)
		if service != null and not service.changed.is_connected(_show):
			service.changed.connect(_show))


func capture() -> Variant:
	return signed.duplicate()


func restore(state: Variant) -> void:
	signed.assign(state)
	_show()


func _line(x: float, z: float, height: float, ink: Color, font: String) -> Label3D:
	var label := words("", height, Vector3(x, 1.0415, z), ink, font)
	label.rotation.x = -PI / 2.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.visibility_range_end = 5.0
	return label


func sign_as(typed: String) -> void:
	var tidy := typed.strip_edges().left(LONGEST)
	if tidy.is_empty():
		return
	signed.append(tidy)
	while signed.size() > 40:
		signed.pop_front()
	sound("hotel_pen", Vector3(0.1, 1.03, 0), -8.0)
	_show()


func _typed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		sign_as(_typing)
		_typing = ""
	elif key.keycode == KEY_BACKSPACE:
		_typing = _typing.left(-1)
	elif key.unicode >= 32 and key.unicode != 127 and _typing.length() < LONGEST:
		_typing += char(key.unicode)
	_show()


func _show() -> void:
	var list: Array = BEFORE.duplicate()
	for one: Array in notes(self).get("book", []):
		list.append([CasinoVowsCounter.number_text(int(one[0])), "%s & %s" % [one[1], one[2]]])
	list = list.slice(maxi(list.size() - LINES, 0))
	for i: int in LINES:
		var row: Array = list[i] if i < list.size() else ["", ""]
		(_rows[i][0] as Label3D).text = row[0]
		var label := _rows[i][1] as Label3D
		label.text = row[1]
		label.pixel_size = 0.0125 / 64.0
		var wide := label.get_aabb().size.x
		if wide > 0.17:
			label.pixel_size *= 0.17 / wide
	var shown: Array[String] = ["L. Quill", "G. M. (twice)", "The band"]
	shown.append_array(signed)
	shown = shown.slice(maxi(shown.size() - LINES + 1, 0))
	for i: int in LINES:
		_guests[i].text = shown[i] if i < shown.size() else (_typing + "_") if i == shown.size() and _station.in_use() else ""
