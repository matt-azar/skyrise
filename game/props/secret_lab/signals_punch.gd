class_name LabSignalsPunch
extends Prop
## A key punch. Whatever is typed goes onto a card as holes, and along the top as words.

const LONGEST := 27
const KEYS: Array[String] = ["1234567890", "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM.?!"]
const BED := Vector3(0, 0.98, -0.06)

var typing := ""

var _station: PropStation
var _keys: MultiMesh
var _card: Node3D
var _line: Label3D
var _column: Label3D


func _ready() -> void:
	part(LabSignalsKit.panel("punch"), Vector3(0, 1.155, -0.0385))
	_keys = MultiMesh.new()
	_keys.transform_format = MultiMesh.TRANSFORM_3D
	_keys.mesh = Blocks.box_mesh(Vector3(0.017, 0.012, 0.017), "#4d4a42 r0.4")
	_keys.instance_count = 40
	for i: int in 40:
		_keys.set_instance_transform(i, Transform3D(Basis.IDENTITY, _key(i)))
	var many := MultiMeshInstance3D.new()
	many.multimesh = _keys
	many.visibility_range_end = 9.0
	add_child(many)
	for row: int in KEYS.size():
		var legend := words(" ".join(KEYS[row].split("")), 0.0085, _key(row * 10) + Vector3(0.098, 0.0065, 0), Color("e4dfcd"), "sign")
		legend.rotation.x = -PI / 2.0
		legend.visible = false # Letters are set one by one below.
		for i: int in KEYS[row].length():
			var letter := words(KEYS[row][i], 0.011, _key(row * 10 + i) + Vector3(0, 0.0065, 0), Color("e4dfcd"), "sign")
			letter.rotation.x = -PI / 2.0
			letter.visibility_range_end = 1.5
		legend.queue_free()
	rounded(Vector3(0.13, 0.012, 0.018), 0.004, Vector3(0, 0.765, 0.36), "#4d4a42 r0.4")
	_column = LabSignalsKit.digits(self, "01", 0.036, Vector3(-0.35, 1.115, -0.0405), self)
	_card = pivot(BED)
	_card.rotation.x = -0.6
	part(LabSignalsKit.panel("card"), Vector3.ZERO, _card)
	_line = words("", 0.0085, Vector3(0.004, 0.0355, 0.001), Color("2b2822"), "typed", _card)
	_card.visible = false
	_station = station("Punch a card", "Type a program and its numbers, such as FACTORS 437.     [Enter]  Punch the card", Vector3(0.95, 0.42, 0.4), Vector3(0, 0.95, 0.15), Vector3(0, 1.34, 0.53), Vector3(0, 0.92, 0.06))
	_station.field_of_view = 54.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		typing = ""
		_card.visible = true
		sound("lab_signals_card", BED, -8.0)
		_show())
	_station.finished.connect(func() -> void: _card.visible = false)


func _key(i: int) -> Vector3:
	return Vector3(-0.1 + (i % 10) * 0.0215 + (i / 10) * 0.004, 0.775 + (3 - i / 10) * 0.007, 0.255 + (i / 10) * 0.024)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER] or key.physical_keycode == KEY_ENTER:
		if not key.echo:
			punch()
	elif key.keycode == KEY_BACKSPACE:
		typing = typing.left(-1)
		_show()
	else:
		type_letter(char(key.unicode).to_upper() if key.unicode > 0 else "")


func type_letter(letter: String) -> void:
	if letter.is_empty() or typing.length() >= LONGEST or not (letter == " " or "".join(KEYS).contains(letter)):
		return
	typing += letter
	sound("lab_signals_punch", BED, -7.0, randf_range(0.94, 1.06))
	_show()
	var at := "1234567890QWERTYUIOPASDFGHJKL?ZXCVBNM.?!".find(letter)
	if at >= 0:
		_keys.set_instance_transform(at, Transform3D(Basis.IDENTITY, _key(at) + Vector3.DOWN * 0.005))
		await get_tree().create_timer(0.09).timeout
		_keys.set_instance_transform(at, Transform3D(Basis.IDENTITY, _key(at)))


func _show() -> void:
	_line.text = typing
	_column.text = "%02d" % (typing.length() + 1)
	_card.position.x = BED.x + 0.05 - typing.length() * 0.0035


## Drops the card into the player's hand.
func punch() -> void:
	if typing.strip_edges().is_empty():
		_station.say_hint("The card is still blank.")
		return
	var player := _station.player
	var words_on_it := typing.strip_edges()
	sound("lab_signals_card", BED, -3.0, 0.8)
	_station.leave()
	if player != null:
		Hands.of(player).take(LabSignalsCard.held(self, words_on_it))
		Captions.say(self, "Put the card in the card reader.", 2.5)
	fact("lab_card_punched")
