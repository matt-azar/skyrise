extends Prop
## Think of a card. The gloves deal three columns three times, ask only which
## column it is in, and find it. The old twenty-one card trick, and it works.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const GRID := Vector2i(8, 7)
const BACK := 52
const COUNT := 21
const SIZE := Vector2(0.056, 0.078)
const PILE := Vector3(-0.27, 0.014, -0.1)

enum Mode { IDLE, BUSY, ASK }

var mode := Mode.IDLE
## The packet, top card first, as numbers from 0 to 51. For tests too.
var packet: Array[int] = []
var found := -1

var _rounds := 0
var _run := 0
var _station: PropStation
var _cards: Dictionary[int, Node3D] = {} # By number.
var _gloves: Array[MeshInstance3D] = []


func _ready() -> void:
	var deck := Kit.Join.new()
	deck.box(Vector3(SIZE.x, 0.014, SIZE.y), Vector3(0, 0.007, 0), "#f2ece0 r0.6")
	deck.paste(SIZE, Kit.paper("cards"), GRID, BACK, Vector3(0, 0.0146, 0), Vector3(-PI / 2.0, 0, 0))
	part(deck.done(), PILE - Vector3(0, 0.014, 0) + Vector3(0, 0.01, 0))
	for side: float in [-1.0, 1.0]:
		var glove := part(Kit.glove(), Vector3(side * 0.27, 0.03, -0.2))
		glove.scale = Vector3(side, 1, 1)
		glove.rotation.y = PI - side * 0.3
		_gloves.append(glove)
	_station = station("Think of a card", "", Vector3(0.7, 0.2, 0.44), Vector3(0, 0.1, 0), Vector3(0, 0.62, 0.34), Vector3(0, 0, 0.015))
	_station.field_of_view = 50.0
	_station.began.connect(func() -> void: _station.say_hint("[Space]  Deal      [Esc]  Step away"))
	_station.pressed.connect(_pressed)
	_station.finished.connect(_stop)


func _pressed(event: InputEvent) -> void:
	if mode == Mode.IDLE and event.is_action_pressed(&"fire"):
		_begin()
	elif mode == Mode.ASK:
		var column := Kit.one_of_three(event)
		if column >= 0:
			_answer(column)


func _begin() -> void:
	_clear()
	_run += 1
	_rounds = 0
	found = -1
	var all: Array[int] = []
	for i: int in 52:
		all.append(i)
	all.shuffle()
	packet = all.slice(0, COUNT)
	for number: int in packet:
		var card := pivot(PILE)
		part(Kit.picture(SIZE, "cards", GRID, number, 0.12), Vector3(0, 0.0004, 0), card).rotation.x = -PI / 2.0
		part(Kit.picture(SIZE, "cards", GRID, BACK), Vector3.ZERO, card).rotation.x = PI / 2.0
		card.rotation.z = PI
		_cards[number] = card
	_deal()


func _deal() -> void:
	var run := _run
	mode = Mode.BUSY
	_station.say_hint("Pick a card in your head. Keep it there." if _rounds == 0 else "Find it again")
	for i: int in COUNT:
		var card := _cards[packet[i]]
		var spot := Vector3((i % 3 - 1) * 0.115, 0.011 + (i / 3) * 0.0016, -0.115 + (i / 3) * 0.032)
		var tween := create_tween().set_parallel()
		tween.tween_property(card, "position", spot, 0.2).set_trans(Tween.TRANS_SINE)
		tween.tween_property(card, "rotation:z", 0.0, 0.2)
		_gloves[1].position = spot + Vector3(0.03, 0.04, -0.12)
		if i % 2 == 0:
			sound("mall_magic_card", spot, -16.0, randf_range(0.9, 1.15))
		await get_tree().create_timer(0.07, false).timeout
		if run != _run:
			return
	_gloves[1].position = Vector3(0.27, 0.03, -0.2)
	await get_tree().create_timer(0.2, false).timeout
	if run != _run:
		return
	mode = Mode.ASK
	_station.say_hint(["Which column is it in?", "And now?", "Once more."][_rounds] + "      [1] [2] [3]")


## Three columns, gathered with the chosen one in the middle.
static func gathered(cards: Array[int], column: int) -> Array[int]:
	var next: Array[int] = []
	for which: int in [(column + 1) % 3, column, (column + 2) % 3]:
		for row: int in COUNT / 3:
			next.append(cards[row * 3 + which])
	return next


func _answer(column: int) -> void:
	var run := _run
	mode = Mode.BUSY
	packet = gathered(packet, column)
	_rounds += 1
	sound("mall_magic_slide", Vector3.ZERO, -12.0)
	for i: int in COUNT:
		var tween := create_tween().set_parallel()
		tween.tween_property(_cards[packet[i]], "position", PILE + Vector3(0, 0.001 + (COUNT - i) * 0.0004, 0), 0.3).set_trans(Tween.TRANS_SINE)
		tween.tween_property(_cards[packet[i]], "rotation:z", PI, 0.3)
	await get_tree().create_timer(0.5, false).timeout
	if run != _run:
		return
	if _rounds < 3:
		_deal()
	else:
		_reveal(run)


## By now it can only be the eleventh.
func _reveal(run: int) -> void:
	_station.say_hint("")
	sound("mall_magic_drumroll", Vector3.ZERO, -14.0)
	for i: int in COUNT:
		var angle := lerpf(0.75, -0.75, i / float(COUNT - 1))
		var card := _cards[packet[i]]
		var tween := create_tween().set_parallel()
		tween.tween_property(card, "position", Vector3(-sin(angle) * 0.24, 0.012 + i * 0.0005, 0.1 - cos(angle) * 0.17), 0.5).set_trans(Tween.TRANS_SINE)
		tween.tween_property(card, "rotation:y", angle, 0.5)
	await get_tree().create_timer(1.6, false).timeout
	if run != _run:
		return
	found = packet[10]
	var chosen := _cards[found]
	var up := create_tween().set_parallel()
	up.tween_property(chosen, "position", Vector3(0, 0.3, 0.09), 0.6).set_trans(Tween.TRANS_BACK)
	up.tween_property(chosen, "rotation", Vector3(0.95, 0, TAU), 0.6)
	_gloves[1].position = Vector3(0.07, 0.24, 0.02)
	Kit.sparkle(self, Vector3(0, 0.26, 0.06), Color("ffd27a"), 18, 0.5)
	await get_tree().create_timer(0.7, false).timeout
	if run != _run:
		return
	Captions.say(self, ["This one.", "This one. You looked at it twice.", "This one. The gloves are not even trying."].pick_random())
	fact("card_trick")
	mode = Mode.IDLE
	_station.say_hint("[Space]  Again      [Esc]  Step away")


func _stop() -> void:
	_run += 1
	mode = Mode.IDLE
	if is_inside_tree():
		_clear()


func _clear() -> void:
	for card: Node3D in _cards.values():
		card.queue_free()
	_cards.clear()
	for i: int in 2:
		_gloves[i].position = Vector3((i * 2 - 1) * 0.27, 0.03, -0.2)
