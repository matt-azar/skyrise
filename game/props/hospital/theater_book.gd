extends Prop
## The visitors' book on its stand. Sign it, and turn back to see who came before.

const INK := Color("22305a")

var signed: Array = [] # The times the visitor signed.

var _page: Node3D
var _pen: Interactable


func _ready() -> void:
	remember()
	_page = pivot(Vector3(0, 1.115, 0.0))
	_page.rotation.x = 0.42
	_pen = handle("Sign the visitors' book", Vector3(0.56, 0.16, 0.42), Vector3(0, 1.13, 0.02), _sign)
	_write()


func _sign(_by: Player) -> void:
	var hospital := Hospital.of(self)
	signed.append(hospital.clock_time() if hospital != null else "4:00")
	if signed.size() > 3:
		signed = signed.slice(-3)
	sound("hotel_pen", Vector3(0, 1.1, 0), -8.0)
	_write()
	Captions.say(self, "You sign. The ink is wet on the line above yours, too." if signed.size() == 1 else "You sign again, for the evening shift.")


func _write() -> void:
	for old: Node in _page.get_children():
		old.queue_free()
	var guests: Array = Building.read_json("res://data/hospital/theater.json").guests
	_line("VISITORS", Vector3(-0.13, 0.013, -0.145), 0.02, "serif_bold", Color("4a2a18"))
	for i: int in guests.size():
		var side := -0.24 if i < 3 else 0.02
		var top := -0.105 + 0.085 * (i % 3)
		_line("%s   %s" % [guests[i][0], guests[i][1]], Vector3(side, 0.013, top), 0.0165, "hand", INK, 0.22, true)
		_line(String(guests[i][2]), Vector3(side, 0.013, top + 0.024), 0.0145, "hand", Color("3a3630"), 0.22, true)
	for i: int in signed.size():
		_line("%s   You" % signed[i], Vector3(0.02, 0.013, 0.068 + 0.024 * i), 0.0175, "hand", INK, 0.22, true)


func _line(text: String, at: Vector3, height: float, font: String, color: Color, wide := 0.0, from_left := false) -> void:
	var label := words(text, height, at, color, font, _page)
	label.rotation.x = -PI / 2.0
	label.visibility_range_end = 4.0
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if from_left:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.position.x += wide / 2.0
	if wide > 0.0:
		label.width = wide / label.pixel_size
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.line_spacing = -12.0


func capture() -> Variant:
	return signed


func restore(state: Variant) -> void:
	signed = (state as Array).duplicate() if state is Array else []
	_write()
