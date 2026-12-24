class_name LullOfficeTypewriter
extends Prop
## The typewriter where Gus makes out membership cards. Type a name, and carry the card away.

const ROWS: Array[String] = ["1234567890", "QWERTYUIOP", "ASDFGHJKL;", "ZXCVBNM,.-"]
const LONGEST := 20
const STRIKE := Vector3(-0.05, 0.815, -0.055)
const CARD := Vector2(0.105, 0.066)
const FIRST := 114

var typed := ""
var number := FIRST

var _station: PropStation
var _carriage: Node3D
var _card: Node3D
var _name: Label3D
var _number: Label3D
var _keys: Dictionary[String, Node3D] = {}
var _bar: Node3D
var _slide: Tween
var _asked := false


func _ready() -> void:
	remember()
	_carriage = pivot(Vector3.ZERO)
	cylinder(0.017, 0.26, STRIKE + Vector3(0, 0.0, -0.018), "#15161a r0.7", _carriage).rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		cylinder(0.02, 0.02, STRIKE + Vector3(side * 0.145, 0.0, -0.018), "#0e0d10 r0.3", _carriage).rotation.z = PI / 2.0
	rounded(Vector3(0.29, 0.012, 0.045), 0.004, STRIKE + Vector3(0, -0.024, -0.03), "#c9c8c4 r0.25 m1", _carriage)
	tube([STRIKE + Vector3(-0.14, 0, 0), STRIKE + Vector3(-0.165, 0.01, 0.03), STRIKE + Vector3(-0.185, 0.018, 0.07)], 0.004, "#c9c8c4 r0.25 m1", _carriage)
	_card = pivot(STRIKE + Vector3(0, 0.004, 0.0), _carriage)
	_card.rotation.x = -0.2
	var face := pivot(Vector3(0, CARD.y / 2.0 - 0.02, 0), _card)
	print_card(face)
	_number = _left("", 0.0068, Vector3(0.018, 0.0225, 0.0011), face)
	_name = _left("", 0.0078, Vector3(-0.045, -0.0075, 0.0011), face)
	for row: int in ROWS.size():
		for i: int in ROWS[row].length():
			var at := Vector3(-0.05 + (i - 4.5 + row * 0.25) * 0.0225, 0.782 - row * 0.0125, 0.045 + row * 0.024)
			var key := pivot(at)
			cylinder(0.0085, 0.004, Vector3.ZERO, "#0e0d10 r0.25", key)
			cylinder(0.002, 0.02, Vector3(0, -0.012, 0), "#c9c8c4 r0.25 m1", key)
			var mark := words(ROWS[row][i], 0.0088, Vector3(0, 0.0024, 0), Color("ece2c6"), "sign", key)
			mark.rotation.x = -PI / 2.0
			mark.visibility_range_end = 1.8
			_keys[ROWS[row][i]] = key
	var space := pivot(Vector3(-0.05, 0.732, 0.145))
	rounded(Vector3(0.15, 0.007, 0.013), 0.003, Vector3.ZERO, "#0e0d10 r0.25", space)
	_keys[" "] = space
	words("NOCTURNE No. 5", 0.011, Vector3(-0.05, 0.785, -0.0175), Color("2a1c10"), "deco").visibility_range_end = 3.0
	_bar = pivot(Vector3(-0.05, 0.775, -0.0))
	box(Vector3(0.003, 0.055, 0.003), Vector3(0, 0.027, 0), "#c9c8c4 r0.25 m1", _bar)
	_bar.rotation.x = 1.4
	_station = station("Type a membership card", "Type a name      [Enter]  Take the card      [Esc]  Leave it in", Vector3(0.38, 0.2, 0.38), Vector3(-0.05, 0.78, 0.02), Vector3(-0.05, 1.1, 0.27), Vector3(-0.05, 0.83, -0.06))
	_station.field_of_view = 40.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		if typed.is_empty() and not _asked: # As they signed at the stage door.
			_asked = true
			typed = LullOffice.name_of(self).left(LONGEST)
		_show())
	_station.finished.connect(func() -> void: _move(0.0, 0.3))
	_show()


func _left(text: String, height: float, at: Vector3, on: Node3D) -> Label3D:
	var label := words(text, height, at, Color("1c1a22"), "typed", on)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


## The printed part of a card, facing +Z.
static func print_card(on: Node3D) -> void:
	Blocks.add_mesh(on, "Card", Blocks.box_mesh(Vector3(CARD.x, CARD.y, 0.0006), "#efe6cc r0.7"), Vector3.ZERO)
	for y: float in [0.030, -0.030]:
		Blocks.add_mesh(on, "Rule", Blocks.box_mesh(Vector3(0.098, 0.0006, 0.0002), "#18203f r0.7"), Vector3(0, y, 0.0004))
	Blocks.add_mesh(on, "Under", Blocks.box_mesh(Vector3(0.09, 0.0004, 0.0002), "#8a7a5a r0.9"), Vector3(0, -0.0125, 0.0004))
	for line: Array in [["THE LULL", 0.0108, Vector3(-0.0215, 0.021, 0.0009), "deco", "18203f"], ["No.", 0.0062, Vector3(0.0125, 0.0225, 0.0009), "serif", "18203f"], ["MEMBER, AND ONE GUEST NOT NECESSARILY VISIBLE", 0.0034, Vector3(0, 0.0095, 0.0009), "sign", "7a2a22"], ["Good any night we are here.", 0.0046, Vector3(-0.0185, -0.0215, 0.0009), "serif", "18203f"], ["A. Lull", 0.0085, Vector3(0.036, -0.0215, 0.0009), "script", "25356b"]]:
		var label := Label3D.new()
		label.text = line[0]
		label.font = Lettering.font(line[3])
		label.font_size = 64
		label.outline_size = 0
		label.pixel_size = float(line[1]) / 64.0
		label.modulate = Color(String(line[4]))
		label.position = line[2]
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		on.add_child(label)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if not key.echo:
			take()
	elif key.keycode == KEY_BACKSPACE:
		typed = typed.left(-1)
		sound("hotel_lib_key_1", STRIKE, -12.0, 1.2)
		_show()
	elif key.unicode >= 32 and key.unicode < 0x250:
		type(String.chr(key.unicode))


func type(letter: String) -> void:
	if typed.length() >= LONGEST:
		sound("hotel_lib_bell", STRIKE, -10.0)
		return
	typed += letter
	sound("hotel_lib_key_%d" % (randi() % 3), STRIKE, -7.0, randf_range(0.95, 1.05))
	var key: Node3D = _keys.get(letter.to_upper())
	if key != null:
		var home := key.position.y
		var press := key.create_tween()
		press.tween_property(key, ^"position:y", home - 0.007, 0.03)
		press.tween_property(key, ^"position:y", home, 0.07)
	if letter != " ":
		var hit := _bar.create_tween()
		hit.tween_property(_bar, ^"rotation:x", -0.7, 0.035)
		hit.tween_property(_bar, ^"rotation:x", 1.4, 0.07)
	_show()


func _show() -> void:
	_name.text = typed
	_number.text = str(number)
	_move(0.045 - 0.0045 * typed.length() if _station.in_use() else 0.0, 0.05)


func _move(x: float, seconds: float) -> void:
	if not is_inside_tree():
		return
	if _slide != null:
		_slide.kill()
	_slide = create_tween()
	_slide.tween_property(_carriage, ^"position:x", x, seconds)


## Pulls the card out. The player leaves with it, and a blank one rolls in.
func take() -> void:
	var name_ := typed.strip_edges()
	if name_.is_empty():
		Captions.say(self, "It wants a name. Any name.")
		return
	var player := _station.player
	LullOffice.memory(self)["name"] = name_
	var made := number
	number += 1
	typed = ""
	_station.leave()
	sound("hotel_lib_ratchet", STRIKE, -7.0)
	_show()
	var club := Lull.of(self)
	if club != null:
		club.memory["member"] = {"name": name_, "number": made}
		club.tell(&"member", {"name": name_, "number": made})
	fact("jazz_office_member")
	if player != null:
		Hands.of(player).take(card_for(name_, made))


## A member's card to carry.
static func card_for(name_: String, made: int) -> Held:
	var card := Held.new(&"jazz_card", "Membership card, %s" % name_, Vector3(CARD.x, 0.01, CARD.y))
	card.data = {"name": name_, "number": made}
	var face := Node3D.new()
	face.rotation.x = -PI / 2.0
	card.add_child(face)
	print_card(face)
	for line: Array in [[str(made), 0.0068, Vector3(0.018, 0.0225, 0.0009)], [name_, 0.0078, Vector3(-0.045, -0.0075, 0.0009)]]:
		var label := Label3D.new()
		label.text = line[0]
		label.font = Lettering.font("typed")
		label.font_size = 64
		label.outline_size = 0
		label.pixel_size = float(line[1]) / 64.0
		label.modulate = Color("1c1a22")
		label.position = line[2]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		face.add_child(label)
	card.pose = Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0.13, -0.12, -0.34))
	card.verb = "Read"
	card.on_use = func(by: Player) -> void: Captions.say(by, "The Lull. Member %d, %s. And one guest, not necessarily visible." % [made, name_], 4.0)
	return card


func capture() -> Variant:
	return {"typed": typed, "number": number, "asked": _asked}


func restore(state: Variant) -> void:
	typed = str(state.get("typed", ""))
	number = int(state.get("number", FIRST))
	_asked = bool(state.get("asked", false))
	_show()
