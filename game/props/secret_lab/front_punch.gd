extends Prop
## The time clock. Everyone punched out at five on the same day, and one card
## has nobody's name on it.

const NAMES: Array[String] = ["TULL A.", "VAIL L.", "HALASZ I.", "OKAFOR J.", "ROURKE P.", "CRANE E.", "DELL SGT.", ""]
const OUT: Array[String] = ["5:31 PM", "7:50 PM", "9:12 PM", "5:44 PM", "6:20 PM", "5:00 PM", "11:59 PM"]
const RACK := Vector3(0.3, 0, 0.03)
const MOUTH := Vector3(-0.12, -0.1, 0.12)

## The visitor's punches, such as "IN 4:10 PM".
var punches: Array = []

var _card: Node3D
var _lines: Label3D
var _is_busy := false


func _ready() -> void:
	remember()
	part(LabFrontKit.disc("clock", 0.52), Vector3(-0.12, 0.09, 0.1245))
	part(Shapes.lathe(PackedVector2Array([Vector2(0.076, 0), Vector2(0.086, 0), Vector2(0.083, 0.012), Vector2(0.077, 0.008)]), Blocks.material("#b9bcbd r0.3 m0.9"), 28), Vector3(-0.12, 0.09, 0.122)).rotation.x = PI / 2.0
	_face_hands()
	for i: int in NAMES.size():
		var at := RACK + Vector3(-0.055 + (i % 2) * 0.11, 0.2 - (i / 2) * 0.135, 0)
		var card := pivot(at)
		box(Vector3(0.082, 0.13, 0.001), Vector3(0, 0, 0), "#e6dfc9 r0.9", card)
		box(Vector3(0.082, 0.022, 0.0012), Vector3(0, 0.05, 0.0001), "#a98a3e r0.8" if i < 7 else "#c9c2ac r0.8", card)
		words(NAMES[i], 0.012, Vector3(0, 0.05, 0.0012), LabFrontKit.INK, "typed", card).visibility_range_end = 4.0
		var said := words("NOV 16\nIN  8:00 AM\nOUT %s" % OUT[i] if i < 7 else "", 0.0105, Vector3(0, 0.008, 0.0012), Color("4b3a86") if i == 7 else LabFrontKit.INK, "typed", card)
		said.visibility_range_end = 4.0
		if i == 7:
			_card = card
			_lines = said
	handle("Punch the blank card", Vector3(0.26, 0.4, 0.2), Vector3(-0.12, 0.0, 0.06), func(_player: Player) -> void: punch())
	handle("Punch the blank card", Vector3(0.1, 0.13, 0.05), _card.position, func(_player: Player) -> void: punch())
	_show()


## The time clock's own hands stopped at five on that day.
func _face_hands() -> void:
	for hand: Array in [[0.04, 0.006, -TAU * 5.0 / 12.0], [0.058, 0.004, 0.0]]:
		var turning := pivot(Vector3(-0.12, 0.09, 0.126 + float(hand[1]) * 0.2))
		box(Vector3(hand[1], hand[0], 0.001), Vector3(0, float(hand[0]) / 2.0 - 0.006, 0), "#26282a r0.5", turning)
		turning.rotation.z = hand[2]


func capture() -> Variant:
	return punches


func restore(state: Variant) -> void:
	punches = (state as Array).duplicate()
	_show()


func punch() -> void:
	if _is_busy:
		return
	_is_busy = true
	var home := _card.position
	var move := create_tween()
	move.tween_property(_card, "position", MOUTH + Vector3(0, 0.05, 0.03), 0.35).set_trans(Tween.TRANS_SINE)
	move.tween_property(_card, "position", MOUTH + Vector3(0, -0.03, 0.0), 0.12)
	move.tween_callback(func() -> void:
		var now := Time.get_time_dict_from_system()
		var hour := int(now.hour) % 12
		punches.append("%s %d:%02d %s" % ["IN " if punches.size() % 2 == 0 else "OUT", 12 if hour == 0 else hour, now.minute, "AM" if int(now.hour) < 12 else "PM"])
		punches = punches.slice(-24)
		sound("lab_front_punch", MOUTH, -4.0)
		_show())
	move.tween_interval(0.25)
	move.tween_property(_card, "position", home, 0.4).set_trans(Tween.TRANS_SINE)
	move.tween_callback(func() -> void: _is_busy = false)


func _show() -> void:
	_lines.text = "\n".join(punches.slice(-6))
