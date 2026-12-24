extends Prop
## The staff time clock. Pick a card and punch it.

const NAMES: Array[String] = ["WALT", "DOT", "SAL", ""]
const PAST: Array[Array] = [
	["MON  IN  3:58 PM", "MON OUT 12:04 AM", "TUE  IN  3:59 PM", "TUE OUT 12:31 AM", "WED  IN  4:00 PM", "WED OUT 11:58 PM"],
	["MON  IN  4:01 PM", "MON OUT 11:55 PM", "TUE  IN  3:45 PM", "TUE OUT 12:02 AM", "WED  IN  4:01 PM", "WED OUT 11:56 PM"],
	["MON  IN  6:12 PM", "MON OUT  1:40 AM", "TUE  IN  6:20 PM", "TUE OUT  1:15 AM", "WED  IN  6:14 PM", "WED OUT  1:38 AM"],
	["TUE  IN  7:02 PM", "TUE  IN  7:02 PM", "TUE  IN  7:02 PM", "TUE  IN  7:02 PM", "TUE  IN  7:02 PM", "TUE  IN  7:02 PM", "TUE  IN  7:02 PM", "TUE  IN  7:02 PM"],
]
const LINES := 11 # What fits on a card.
const SIZE := Vector2(0.084, 0.2)
const RACK := Vector3(0.07, 1.175, 0.056)
const HELD_UP := Vector3(0.0, 1.36, 0.42)

## The player's own punches, for each card.
var punches: Array = [0, 0, 0, 0]

var _station: PropStation
var _cards: Array[Node3D] = []
var _prints: Array[Label3D] = []
var _picked := -1
var _busy := false
var _hands: Array[Node3D] = []


func _ready() -> void:
	remember()
	var face := BowlingAssembly.new()
	face.cylinder(0.125, 0.004, Vector3(-0.27, 1.525, 0.198), "#f4ead0 r0.5", Vector3(90, 0, 0), 36)
	for i: int in 60:
		var way := Vector3(sin(TAU * i / 60.0), cos(TAU * i / 60.0), 0)
		face.box(Vector3(0.0035 if i % 5 == 0 else 0.0012, 0.012 if i % 5 == 0 else 0.006, 0.001), Vector3(-0.27, 1.525, 0.2005) + way * 0.112, "#23211f r0.7", Vector3(0, 0, -i * 6.0))
		if i % 5 == 0:
			face.text(str(12 if i == 0 else i / 5), 0.027, Vector3(-0.27, 1.525, 0.2005) + way * 0.09, "#23211f r0.7", "bold")
	face.text("ON TIME", 0.03, Vector3(-0.27, 1.372, 0.196), "#efe2c6 r0.5", "bold")
	face.text("IN", 0.03, Vector3(0.22, 1.385, 0.027), "#efe2c6 r0.6", "bold")
	face.text("OUT", 0.03, Vector3(0.22, 1.685, 0.027), "#efe2c6 r0.6", "bold")
	part(face.build(), Vector3.ZERO)
	for i: int in 2:
		var hand := pivot(Vector3(-0.27, 1.525, 0.2025 + i * 0.0015))
		rounded(Vector3(0.007 - i * 0.002, 0.06 + i * 0.035, 0.001), 0.0004, Vector3(0, 0.024 + i * 0.016, 0), "#23211f r0.5", hand)
		hand.rotation.z = -TAU * ((7.0 + 2.0 / 60.0) / 12.0 if i == 0 else 2.0 / 60.0)
		_hands.append(hand)
	ball(0.006, Vector3(-0.27, 1.525, 0.205), "#b08a3c r0.28 m1")
	for i: int in 4:
		var card := pivot(_slot(i))
		var paper := BowlingAssembly.new()
		paper.box(Vector3(SIZE.x, SIZE.y, 0.0012), Vector3.ZERO, "#ecdcb4 r0.9")
		paper.box(Vector3(SIZE.x - 0.008, 0.001, 0.0002), Vector3(0, 0.071, 0.0008), "#1d6b6e r0.9")
		paper.text("TIME CARD", 0.0085, Vector3(-0.018, 0.091, 0.0009), "#1d6b6e r0.9", "bold")
		if not NAMES[i].is_empty():
			paper.text(NAMES[i], 0.013, Vector3(0, 0.079, 0.0009), "#25356b r0.9", "typed")
		part(paper.build(), Vector3.ZERO, card)
		var lines := words("", 0.0112, Vector3(-0.036, 0.066, 0.001), Color("4a2a5a"), "terminal", card)
		lines.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		lines.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		lines.line_spacing = -4.0
		_cards.append(card)
		_prints.append(lines)
		_print_card(i)
	_station = station("Punch a card", "", Vector3(0.95, 0.6, 0.14), Vector3(0, 1.4, 0.13), Vector3(0, 1.42, 0.78), Vector3(0, 1.4, 0))
	_station.began.connect(_offer)
	_station.finished.connect(func() -> void:
		if is_inside_tree():
			Captions.offer(self, [])
			_pick(-1))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if _busy:
			return
		var which := Captions.picked(event)
		if which >= 0 and which < 4:
			_pick(which)
		elif event.is_action_pressed(&"fire") and _picked >= 0 and _station.is_held():
			_punch())
	var notice := Document.new()
	notice.text = "bowling/punching"
	notice.lying = false
	add_child(notice)
	notice.position = Vector3(0.22, 1.057, 0.028)


func capture() -> Variant:
	return punches


func restore(state: Variant) -> void:
	punches = (state as Array).map(func(count: Variant) -> int: return int(count))
	punches[3] += 1 # It is always Tuesday by the time you come back.
	for i: int in 4:
		_print_card(i)


func _slot(i: int) -> Vector3:
	return RACK + Vector3(i * 0.1, 0.045, -0.008)


func _print_card(i: int) -> void:
	var lines: Array = PAST[i].duplicate()
	for j: int in int(punches[i]):
		lines.append("TUE %s  7:02 PM" % (" IN" if j % 2 == 0 or i == 3 else "OUT"))
	_prints[i].text = "\n".join(PackedStringArray(lines.slice(maxi(lines.size() - LINES, 0))))


func _offer() -> void:
	Captions.offer(self, NAMES.map(func(who: String) -> String: return who.capitalize() if not who.is_empty() else "The blank one"))
	_station.say_hint("[1] to [4]  Pick a card      [Esc]  Step back")


func _pick(which: int) -> void:
	if _picked == which:
		return
	if _picked >= 0:
		_move(_picked, _slot(_picked), 0.25)
	_picked = which
	if which >= 0:
		Captions.offer(self, [])
		_move(which, HELD_UP, 0.35)
		sound("bowling_paper", HELD_UP, -14.0, 1.3)
		_station.say_hint("[Space]  Punch in      [1] to [4]  Another card")


func _move(i: int, to: Vector3, seconds: float) -> void:
	create_tween().tween_property(_cards[i], "position", to, seconds).set_trans(Tween.TRANS_SINE)


func _punch() -> void:
	_busy = true
	var card := _cards[_picked]
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(card, "position", Vector3(-0.27, 1.43, 0.24), 0.3)
	tween.tween_property(card, "position", Vector3(-0.27, 1.38, 0.206), 0.14)
	tween.tween_callback(func() -> void:
		sound("bowling_punch", Vector3(-0.27, 1.3, 0.2), -2.0))
	tween.tween_property(card, "position:y", 1.372, 0.04).set_delay(0.12)
	tween.tween_callback(func() -> void:
		punches[_picked] += 1
		_print_card(_picked))
	tween.tween_property(card, "position", HELD_UP, 0.4).set_delay(0.2)
	await tween.finished
	_busy = false
	if not _station.in_use():
		_picked = -1
		for i: int in 4:
			_cards[i].position = _slot(i)
