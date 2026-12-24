class_name HospitalPharmacyCards
extends Prop
## Lindqvist's index cards. The first explains his system, and there is one for each
## thing he keeps. They open at whatever is in front on the visitor's tray.

const CARD := Vector2(0.2, 0.125)
const STAND := Vector3(0, 0.212, 0.0)

var at := 0

var _all: Array = []
var _station: PropStation
var _card: Node3D
var _tween: Tween


func _ready() -> void:
	_all = HospitalPharmacy.data().things.duplicate()
	_all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.name) < String(b.name))
	var paper: Array = []
	for i: int in 26:
		var back := i < 13
		paper.append([Blocks.box_mesh(Vector3(CARD.x, 0.125, 0.0012), "#e8dfc6 r0.9"), Transform3D(Basis(Vector3.RIGHT, -0.2 if back else 0.3), Vector3(0, 0.085, (-0.13 + i * 0.008) if back else (0.05 + (i - 13) * 0.007)))])
	part(HospitalPharmacy.joined({"#e8dfc6 r0.9": paper}), Vector3.ZERO)
	_card = pivot(STAND)
	_station = station("Read the index cards", "[A] [D]  Turn a card     [W]  Next glass     [S]  The system", Vector3(0.28, 0.26, 0.36), Vector3(0, 0.13, 0), Vector3(0, 0.34, 0.33), STAND)
	_station.field_of_view = 38.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_write()


func _on_began() -> void:
	var tray := Hands.of(_station.player).item as HospitalPharmacyTray
	if tray != null and not tray.things.is_empty() and at != 0:
		show_card(find(tray.things[0]))
	elif tray != null:
		_station.say_hint("[A] [D]  Turn a card     [W]  The thing on your tray     [S]  The system")


## The number of a thing's card. The system itself is 0.
func find(id: String) -> int:
	for i: int in _all.size():
		if _all[i].id == id:
			return i + 1
	return 0


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		show_card((at + 1) % (_all.size() + 1))
	elif event.is_action_pressed(&"left"):
		show_card(posmod(at - 1, _all.size() + 1), -1.0)
	elif event.is_action_pressed(&"back"):
		show_card(0, -1.0)
	elif event.is_action_pressed(&"forward"):
		var tray := Hands.of(_station.player).item as HospitalPharmacyTray
		if tray != null and not tray.things.is_empty() and at != find(tray.things[0]):
			show_card(find(tray.things[0]))
		else:
			var color := int(_all[at - 1].color) if at > 0 else -1
			for i: int in _all.size():
				if int(_all[i].color) == (color + 1) % 5:
					show_card(i + 1)
					break


func show_card(number: int, way := 1.0) -> void:
	at = number
	sound("hospital_pharmacy_card", STAND, -6.0, randf_range(0.92, 1.1))
	if _tween != null:
		_tween.kill()
	_write()
	_card.rotation.x = 0.9 * way
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_card, "rotation:x", -0.2, 0.22)


func _write() -> void:
	for old: Node in _card.get_children():
		old.queue_free()
	_card.rotation.x = -0.2
	box(Vector3(CARD.x, CARD.y, 0.0012), Vector3.ZERO, "#e4d9ba r0.9 g0.28", _card)
	var ink := HospitalPharmacy.INK
	if at == 0:
		box(Vector3(CARD.x, 0.0014, 0.0014), Vector3(0, 0.04, 0.0003), "#b03028 r0.8", _card)
		_line("THE SYSTEM", 0.013, 0.05, ink)
		_line("1. By the glass, left to right, as the sky goes\nin the evening: amber, ruby, violet, cobalt, moon.", 0.0072, 0.026, ink)
		_line("2. By how hard it would be to catch.\nTop: it GOES. Middle: it FLOWS. Bottom: it STAYS.", 0.0072, 0.002, ink)
		_line("3. Of two, the shorter name stands on the left.\nLong names like to lean on something.", 0.0072, -0.022, ink)
		_line("There is no 4. I checked.  L.", 0.0115, -0.047, Color("25356b"), "hand")
		return
	var it: Dictionary = _all[at - 1]
	var tint := Color(HospitalPharmacy.GLASS[int(it.color)]).darkened(0.25 if int(it.color) == 4 else 0.0).to_html(false)
	box(Vector3(CARD.x, 0.0035, 0.0014), Vector3(0, 0.032, 0.0003), "#%s r0.8" % tint, _card)
	_line(String(it.name).to_upper(), minf(0.015, 0.29 / String(it.name).length()), 0.046, ink)
	_line("GLASS: %s      IT %s" % [HospitalPharmacy.GLASS_NAMES[int(it.color)].to_upper(), HospitalPharmacy.ROW_NAMES[int(it.row)]], 0.0092, 0.016, ink)
	_line("LETTERS: %d" % HospitalPharmacy.letters(it.name), 0.0092, 0.0, ink)
	var words_of := String(it.card)
	if words_of.length() > 30:
		words_of = HospitalPharmacy.broken(words_of)
	_line(words_of, 0.013, -0.032, Color("25356b"), "hand")


func _line(text: String, height: float, y: float, color: Color, font := "typed") -> void:
	var label := words(text, height, Vector3(0, y, 0.0016), color, font, _card)
	label.line_spacing = -6.0
