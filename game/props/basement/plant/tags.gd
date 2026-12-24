class_name PlantTags
extends Prop
## Letter punches, a hammer and a tray of brass blanks. Type a name, one blow to
## a letter, and hang it on the board with the others.

const MOST := 9
const HOOKS := 6

var hung: Array[String] = ["No. 6", "IVY", "", "", "", ""]

var _station: PropStation
var _tag: Node3D
var _word := ""
var _letters: Label3D
var _hammer: Node3D
var _boards: Array[Label3D] = []
var _plates: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	made.box(Vector3(0.3, 0.06, 0.2), Vector3(0, 0.95, 0.12), "#4b4f50 r0.4 m0.7")
	made.box(Vector3(0.36, 0.05, 0.24), Vector3(0.52, 0.945, 0.0), "#5b3a22 r0.6")
	for i: int in 26:
		made.box(Vector3(0.018, 0.09, 0.018), Vector3(0.37 + (i % 9) * 0.037, 1.0, -0.07 + i / 9 * 0.06), PlantKit.STEEL)
	made.box(Vector3(0.26, 0.03, 0.2), Vector3(-0.5, 0.935, 0.05), "#3a3d3a r0.6")
	for i: int in 9:
		made.box(Vector3(0.09, 0.003, 0.045), Vector3(-0.5 + (i % 3 - 1) * 0.06, 0.953 + i * 0.002, 0.05 + (i / 3 - 1) * 0.04), PlantKit.BRASS, Vector3(0, i * 37, 0))
	made.box(Vector3(1.5, 0.42, 0.03), Vector3(0, 1.72, -0.41), "#5b3a22 r0.6")
	made.text("TAGS", 0.06, Vector3(0, 1.87, -0.393), "#d9b566 r0.4 m0.6", "deco")
	part(made.build(), Vector3.ZERO)
	for i: int in HOOKS:
		var at := Vector3(-0.6 + i * 0.24, 1.7, -0.385)
		cylinder(0.005, 0.03, at + Vector3(0, 0.035, 0), PlantKit.STEEL).rotation.x = PI / 2.0
		_plates.append(box(Vector3(0.2, 0.07, 0.004), at + Vector3(0, -0.02, 0.004), PlantKit.BRASS))
		_boards.append(words("", 0.036, at + Vector3(0, -0.02, 0.008), Color("1f160c"), "sign"))
		handle("Hook", Vector3(0.22, 0.16, 0.08), at + Vector3(0, 0, 0.03), func(player: Player) -> void: _on_hook(i, player))
	_tag = pivot(Vector3(0, 0.984, 0.12))
	box(Vector3(0.2, 0.004, 0.07), Vector3.ZERO, PlantKit.BRASS, _tag)
	_letters = words("", 0.036, Vector3(0, 0.0026, 0), Color("1f160c"), "sign", _tag)
	_letters.rotation.x = -PI / 2.0
	_tag.hide()
	_hammer = pivot(Vector3(0.24, 0.93, 0.3))
	var maul := BowlingAssembly.new()
	maul.cylinder(0.012, 0.28, Vector3(0, 0, 0.12), "#5b3a22 r0.6", Vector3(90, 0, 0))
	maul.cylinder(0.024, 0.1, Vector3(0, 0, -0.02), "#4b4f50 r0.4 m0.7")
	part(maul.build(), Vector3.ZERO, _hammer)
	_station = station("Stamp a brass tag", "", Vector3(1.2, 0.3, 0.6), Vector3(0, 1.05, 0.1), Vector3(0, 1.45, 0.52), Vector3(0, 0.97, 0.1))
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void: _tag.hide())
	_station.pressed.connect(_on_pressed)
	_show()


func capture() -> Variant:
	return hung.duplicate()


func restore(state: Variant) -> void:
	hung.assign(state)
	_show()


func _show() -> void:
	for i: int in HOOKS:
		_plates[i].visible = not hung[i].is_empty()
		_boards[i].text = hung[i]


func _begin() -> void:
	_word = ""
	_letters.text = ""
	_tag.show()
	_station.say_hint("Type a name      [Backspace]  Hammer it flat      [Enter]  Take the tag      [Esc]  Step back")


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_finish()
	elif key.physical_keycode == KEY_BACKSPACE:
		if not _word.is_empty():
			_word = _word.left(-1)
			_strike(0.7)
	elif _word.length() < MOST:
		var letter := String.chr(key.unicode).to_upper() if key.unicode > 0 else ""
		if letter.is_empty() and key.physical_keycode >= KEY_A and key.physical_keycode <= KEY_Z:
			letter = String.chr(key.physical_keycode)
		if letter.length() == 1 and (letter in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789" or (letter == " " and not _word.is_empty())):
			_word += letter
			_strike(1.0)


func _strike(pitch: float) -> void:
	_letters.text = _word
	sound("plant_hammer", _tag.position, -4.0, pitch * randf_range(0.94, 1.08))
	var at := Vector3(-0.08 + _word.length() * 0.018, 1.05, 0.14)
	var tween := create_tween()
	_hammer.position = at + Vector3(0, 0.12, 0.02)
	tween.tween_property(_hammer, "position", at, 0.05)
	tween.tween_property(_hammer, "position", at + Vector3(0.04, 0.1, 0.04), 0.14)


func _finish() -> void:
	var word := _word.strip_edges()
	if word.is_empty():
		_station.say_hint("It is still blank. Type a name.")
		return
	var player := _station.player
	_station.leave()
	Hands.of(player).take(tag(word))
	fact("plant_tag")
	if word == "IVY":
		Captions.say(self, "There is already one of those on the board. It is older than the board.")


static func tag(word: String) -> Held:
	var item := Held.new(StringName("plant_tag:" + word), "Brass tag, %s" % word, Vector3(0.2, 0.01, 0.07))
	item.pose = Transform3D(Basis.from_euler(Vector3(1.0, -0.1, 0)), Vector3(0.18, -0.24, -0.42))
	var plate := MeshInstance3D.new()
	plate.mesh = Blocks.box_mesh(Vector3(0.2, 0.004, 0.07), PlantKit.BRASS)
	item.add_child(plate)
	var label := Label3D.new()
	label.text = word
	label.font = Lettering.font("sign")
	label.font_size = 64
	label.pixel_size = 0.036 / 64.0
	label.outline_size = 0
	label.modulate = Color("1f160c")
	label.position.y = 0.0026
	label.rotation.x = -PI / 2.0
	item.add_child(label)
	item.data["word"] = word
	return item


func _on_hook(i: int, player: Player) -> void:
	var hands := Hands.of(player)
	if Hands.has(self, "plant_tag") and hung[i].is_empty():
		hung[i] = String(hands.item.data.word)
		hands.discard()
	elif not hung[i].is_empty() and hands.item == null:
		if hung[i] == "IVY":
			Captions.say(self, "It won't come off the hook.")
			return
		hands.take(tag(hung[i]))
		hung[i] = ""
	else:
		return
	sound("plant_chain", _plates[i].position, -14.0, 1.4)
	_show()
