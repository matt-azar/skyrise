extends Prop
## A penny scale that wants a quarter. It weighs you, and prints a card with
## the number and a fortune.

const DIAL := Vector3(0, 1.49, 0.082)
const SLOT := Vector3(0.0, 1.115, 0.112)
const CARD := Vector2(0.1, 0.066)
const YOU := 163.0
const MOST := 300.0

var weighed := 0

var _station: PropStation
var _needle: Node3D
var _card: MeshInstance3D
var _sheet: Dictionary = {}
var _busy := false
var _plate: Node3D


static func fortunes() -> Array:
	return Office80Breaks.table("breaks_fortunes").fortunes


## The card for a weight. `pick` chooses the fortune.
static func card(pounds: int, pick: int, two := false) -> Dictionary:
	var list := fortunes()
	return {"name": "weight card", "style": "letter", "size": [CARD.x, CARD.y], "paper": "f0dfb4", "accent": "9a2c1c", "pages": [[
		{"small": "YOUR WEIGHT" if not two else "YOUR WEIGHT  (TWO PERSONS)", "center": true, "points": 40},
		{"title": "%d LB" % pounds, "center": true, "points": 92}, {"line": true},
		{"text": String(list[posmod(pick, list.size())]), "center": true, "points": 44},
		{"small": "Lucky number %d" % (posmod(pick * 37 + 12, 88) + 1), "center": true, "points": 38}]]}


func _ready() -> void:
	remember()
	var face := Office80Breaks.printed(self, "scale_dial", Vector2i(768, 768), func() -> Control: return Office80Drawing.of(_paint_dial), 0.45, true)
	part(Office80Breaks.picture(Vector2(0.37, 0.37), Rect2(0, 0, 1, 1), face), DIAL)
	var plate := Office80Breaks.printed(self, "scale_plate", Vector2i(768, 384), func() -> Control: return Office80Drawing.of(_paint_plate), 0.15)
	part(Office80Breaks.picture(Vector2(0.17, 0.085), Rect2(0, 0, 1, 1), plate), Vector3(0, 1.2, 0.1115))
	_needle = pivot(DIAL + Vector3(0, -0.02, 0.006))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.006, -0.03), Vector2(0.006, -0.03), Vector2(0.0015, 0.135), Vector2(-0.0015, 0.135)]), 0.002, Blocks.material("#9a1c14 r0.4")), Vector3.ZERO, _needle)
	cylinder(0.014, 0.008, Vector3.ZERO, "chrome", _needle).rotation.x = PI / 2.0
	_needle.rotation.z = _angle(0.0)
	var glass := cylinder(0.186, 0.002, DIAL + Vector3(0, 0, 0.014), "#e8f0f0 r0.03 a0.08")
	glass.rotation.x = PI / 2.0
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_plate = pivot(Vector3(0, 0.062, 0.12))
	rounded(Vector3(0.33, 0.016, 0.36), 0.007, Vector3.ZERO, "#2a2522 r0.8", _plate)
	for i: int in 7:
		box(Vector3(0.29, 0.004, 0.012), Vector3(0, 0.009, -0.144 + i * 0.048), "#3c3632 r0.7", _plate)
	_card = part(BoxMesh.new(), SLOT)
	_card.hide()
	_station = station("Weigh yourself", "", Vector3(0.46, 1.0, 0.3), Vector3(0, 1.3, 0.05), Vector3(0, 1.62, 0.78), Vector3(0, 1.38, 0.05))
	_station.field_of_view = 52.0
	_station.began.connect(_step_on)
	_station.finished.connect(_step_off)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			_press())


func capture() -> Variant:
	return weighed


func restore(state: Variant) -> void:
	weighed = int(state)


## From straight up at 0, clockwise round to where 300 meets it again.
static func _angle(pounds: float) -> float:
	return deg_to_rad(140.0 - 280.0 * clampf(pounds / MOST, 0.0, 1.0))


func _paint_dial(on: Office80Drawing) -> void:
	var middle := Vector2(384, 384)
	on.draw_circle(middle, 380, Color("f2ead2"), true, -1.0, true)
	on.draw_circle(middle, 372, Color("2f6a66"), false, 10.0, true)
	var hub := middle + Vector2(0, 768 * 0.02 / 0.37)
	for i: int in 151:
		var a := -_angle(i * 2.0) - PI / 2.0
		var way := Vector2.from_angle(a)
		var long := 44.0 if i % 10 == 0 else (30.0 if i % 5 == 0 else 16.0)
		on.draw_line(hub + way * 318, hub + way * (318 - long), Color("2a2522"), 4.0 if i % 5 == 0 else 2.0, true)
		if i % 10 == 0:
			on.center(str(i * 2), "bold", 40, hub + way * 244, Color("2a2522"))
	on.center("YOUR WEIGHT", "deco", 34, Vector2(384, 312), Color("9a2c1c"))
	on.center("and FORTUNE", "script", 44, Vector2(384, 510), Color("9a2c1c"))
	on.center("POUNDS  ·  HONEST", "sign", 26, Vector2(384, 610), Color("2a2522"))
	on.badge(Vector2(384, 690), 60)


func _paint_plate(on: Office80Drawing) -> void:
	on.draw_rect(Rect2(0, 0, 768, 384), Color("9a2c1c"))
	on.draw_rect(Rect2(14, 14, 740, 356), Color("f0dfb4"), false, 6)
	on.center("STEP ON", "deco", 96, Vector2(384, 92), Color("f0dfb4"))
	on.center("ONE QUARTER", "bold", 96, Vector2(384, 200), Color("ffd070"))
	on.center("One person at a time, please", "sign", 48, Vector2(384, 306), Color("f0dfb4"))


func _step_on() -> void:
	sound("office80_bump", Vector3.ZERO, -20.0, 1.6)
	create_tween().tween_property(_plate, "position:y", 0.056, 0.15)
	_hint()


func _step_off() -> void:
	create_tween().tween_property(_plate, "position:y", 0.062, 0.15)
	if not _busy:
		_settle()


func _hint() -> void:
	if not _sheet.is_empty():
		_station.say_hint("[Space]  Take the card")
	elif Office80Breaks.quarters() > 0:
		_station.say_hint("[Space]  Insert a quarter (%d left)" % Office80Breaks.quarters())
	else:
		_station.say_hint("No quarters. The snack machine's coin return may have some.")


func _press() -> void:
	if _busy:
		return
	if not _sheet.is_empty():
		var player := _station.player
		_station.leave()
		var card_now := _sheet
		_sheet = {}
		_card.hide()
		sound("page", SLOT, -10.0, 1.4)
		Hands.of(player).take(Office80Sheets.hold(card_now))
		_settle()
	elif Office80Breaks.quarters() > 0:
		Office80Breaks.add_quarters(-1)
		weigh(Hands.of(_station.player).item)
	else:
		sound("office80_ratchet_tick", SLOT, -8.0)
		_hint()


## Runs the works. What the player carries counts too, and so do snacks.
func weigh(carrying: Held) -> void:
	_busy = true
	weighed += 1
	var pounds := YOU + int(Facts.value("office80.snacks_eaten", 0)) + (carrying.mass * 2.2 if carrying != null else 0.0)
	var two := weighed % 4 == 0 # Now and then it counts one more.
	if two:
		pounds = minf(pounds + 118.0, MOST)
	_station.say_hint("")
	sound("office80_coin", SLOT, -6.0)
	await get_tree().create_timer(0.7, false).timeout
	sound("office80_scale", SLOT, -4.0)
	var swing := create_tween()
	swing.tween_interval(0.25)
	swing.tween_property(_needle, "rotation:z", _angle(pounds), 2.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await swing.finished
	_sheet = card(roundi(pounds), int(Facts.value("office80.fortune", 0)) * 7 + 3, two)
	Facts.put("office80.fortune", int(Facts.value("office80.fortune", 0)) + 1)
	var mesh := QuadMesh.new()
	mesh.size = CARD
	for old: Node in _card.get_children():
		old.queue_free()
	mesh.material = Office80Sheets.page_material(_card, _sheet)
	_card.mesh = mesh
	_card.position = SLOT + Vector3(0, 0.0, -0.05)
	_card.rotation.x = -1.2
	_card.show()
	var slide := create_tween()
	slide.tween_property(_card, "position", SLOT + Vector3(0, -0.008, 0.03), 0.4)
	await slide.finished
	_busy = false
	if _station.in_use():
		_hint()
	else:
		_settle()


func _settle() -> void:
	create_tween().tween_property(_needle, "rotation:z", _angle(0.0), 1.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_station.prompt = "Weigh yourself" if _sheet.is_empty() else "Take your card"
