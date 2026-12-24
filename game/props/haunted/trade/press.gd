class_name HauntedCardPress
extends HauntedProp
## Prints black-bordered cards for a funeral. Type a name and press Enter.

const LONGEST := 20
const SAMPLE := Vector3(0.3, 1.19, -0.243)

var named := ""

var _station: PropStation
var _name: Label3D
var _screw: Node3D
var _printed := 0


func _ready() -> void:
	remember()
	_card(self, "", SAMPLE, 1.9)
	_name = words("", 0.034, SAMPLE + Vector3(0, 0.025, 0.002), Color("15100f"), "script")
	_screw = pivot(Vector3(-0.12, 0.98, -0.1))
	cylinder(0.018, 0.26, Vector3(0, 0.12, 0), "haunted_silver", _screw)
	rounded(Vector3(0.24, 0.03, 0.19), 0.006, Vector3(0, -0.02, 0.09), "haunted_iron", _screw)
	tube([Vector3(0, 0.03, 0.02), Vector3(0.12, 0.06, 0.08), Vector3(0.26, 0.09, 0.12)], 0.011, "haunted_iron", _screw)
	ball(0.026, Vector3(0.27, 0.095, 0.125), "haunted_wood", _screw)
	_station = station("Print a funeral card", "Type a name      [Enter]  Pull the lever", Vector3(0.96, 0.6, 0.5), Vector3(0, 1.0, 0), Vector3(0.22, 1.3, 0.42), Vector3(0.24, 1.14, -0.24))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_show)
	_station.finished.connect(_show)
	_show()


## A card with its border, `scale` times 0.11 by 0.075 m.
func _card(parent: Node3D, who: String, at: Vector3, size: float) -> Node3D:
	var card := pivot(at, parent)
	card.scale = Vector3.ONE * size
	box(Vector3(0.12, 0.13, 0.0015), Vector3(0, 0, -0.0008), "#121012 r0.8", card)
	box(Vector3(0.108, 0.118, 0.0016), Vector3.ZERO, "#ece4d0 r0.9", card)
	var ink := Color("15100f")
	words("You are kindly invited\nto the funeral of", 0.0085, Vector3(0, 0.04, 0.0012), ink, "serif", card)
	if not who.is_empty():
		words(who, 0.017, Vector3(0, 0.013, 0.0012), ink, "script", card)
	words("at a date to be arranged.\nThere will be cake.", 0.0085, Vector3(0, -0.017, 0.0012), ink, "serif", card)
	words("MERROW & DAUGHTER", 0.006, Vector3(0, -0.048, 0.0012), ink, "serif_bold", card)
	return card


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		print_card()
	elif key.keycode == KEY_BACKSPACE:
		named = named.left(-1)
	elif key.unicode >= 32:
		set_type(char(key.unicode))
	_show()


func set_type(letter: String) -> void:
	if named.length() < LONGEST:
		named += letter
		sound("haunted_trade_slot", Vector3(0, 0.9, 0), -16.0, randf_range(1.3, 1.6))


func _show() -> void:
	_name.text = named + ("_" if _station.in_use() else "" if not named.is_empty() else "Your Name")


func print_card() -> void:
	if named.strip_edges().is_empty() or not _station.in_use():
		return
	var by := _station.player
	var who := named.strip_edges()
	_printed += 1
	_station.leave()
	sound("haunted_trade_press", Vector3(-0.12, 0.9, 0), -4.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_screw, ^"rotation:y", -1.3, 0.4)
	tween.parallel().tween_property(_screw, ^"position:y", 0.89, 0.4)
	tween.tween_property(_screw, ^"rotation:y", 0.0, 0.7)
	tween.parallel().tween_property(_screw, ^"position:y", 0.98, 0.7)
	await tween.finished
	Hands.of(by).take(make_card(who))


func make_card(who: String) -> Held:
	var held := Held.new(StringName("funeral_card:" + who), "Funeral card", Vector3(0.24, 0.02, 0.26))
	_card(held, who, Vector3(0, 0.1, 0), 1.6)
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.15, 0.0, 0.03)), Vector3(0.2, -0.34, -0.42))
	held.verb = "Read it aloud"
	held.on_use = func(_player: Player) -> void:
		Captions.say(held, "You are kindly invited to the funeral of %s, at a date to be arranged. There will be cake." % who, 5.0)
	return held


func capture() -> Variant:
	return named


func restore(state: Variant) -> void:
	named = String(state)
	_show()
