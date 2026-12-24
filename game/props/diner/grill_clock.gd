extends Prop
## The time clock, and its rack of cards. It stamps the same minute every time.

const STAFF: Array[Array] = [["TARRANT, M.", "In 6:02 AM"], ["YANCEY, D.", "In 2:00 PM"], ["NOVAK, S.", "In 2:11 PM"], ["PELL-ORTEGA, J.", "In 4:58 PM"], ["FENN, W.", "In 6:30 PM"]]
const SLOT := Vector3(0, 0.0, 0.13)
const RACK := Vector3(0.36, 0.0, 0.03)

var punches := 0

var _card: Node3D
var _lines: Label3D
var _use: Interactable
var _busy := false


func _ready() -> void:
	remember()
	for i: int in STAFF.size():
		_paper(String(STAFF[i][0]), String(STAFF[i][1]) + "\nOut", pivot(RACK + Vector3(0, 0.24 - i * 0.105, 0)))
	_card = pivot(RACK + Vector3(0, 0.24 - 5 * 0.105, 0))
	_lines = _paper("NEW COOK", "", _card)
	var hand := words("26", 0.001, Vector3.ZERO) # Nothing. Keeps the font warm for the stamp.
	hand.hide()
	_use = handle("", Vector3(0.24, 0.42, 0.2), Vector3(0, 0.03, 0.08), _punch)
	var cards := station("Read the time cards", "", Vector3(0.2, 0.7, 0.08), RACK + Vector3(0, -0.02, 0.02), RACK + Vector3(0, -0.02, 0.62), RACK + Vector3(0, -0.02, 0))
	cards.event_name = &"item_read"
	_show()


func _paper(title: String, below: String, parent: Node3D) -> Label3D:
	box(Vector3(0.17, 0.088, 0.0012), Vector3(0, 0, 0.004), "#efe2b8 r0.95", parent)
	box(Vector3(0.17, 0.004, 0.0004), Vector3(0, 0.02, 0.0049), "#b8402f r0.9", parent)
	var head := words(title, 0.0135, Vector3(-0.078, 0.031, 0.0052), Color("33302a"), "typed", parent)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var lines := words(below, 0.0125, Vector3(-0.078, 0.012, 0.0052), Color("2f3f7a"), "typed", parent)
	lines.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lines.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	for label: Label3D in [head, lines]:
		label.visibility_range_end = 5.0
	return lines


func _punch(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	var home := _card.transform
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_card, "position", SLOT + Vector3(0, 0.2, 0.0), 0.35)
	move.tween_property(_card, "position", SLOT + Vector3(0, 0.11, 0.0), 0.15)
	move.tween_callback(func() -> void:
		punches += 1
		sound("diner_grill_punch", SLOT, -3.0)
		_show())
	move.tween_interval(0.3)
	move.tween_property(_card, "transform", home, 0.4)
	move.tween_callback(func() -> void:
		_busy = false
		if punches % 2 == 0:
			Captions.say(self, "In at 10:26, out at 10:26. Nobody can say you were late.")
		elif punches == 1:
			Captions.say(self, "On the clock. The clock doesn't mind."))


func _show() -> void:
	_use.prompt = "Punch in" if punches % 2 == 0 else "Punch out"
	var text := PackedStringArray()
	for i: int in range(maxi((punches - 1) / 2 * 2, 0), punches):
		text.append("%s OCT 4 10:26 PM" % ("In " if i % 2 == 0 else "Out"))
	_lines.text = "\n".join(text)


func capture() -> Variant:
	return punches


func restore(state: Variant) -> void:
	punches = int(state)
	_show()
