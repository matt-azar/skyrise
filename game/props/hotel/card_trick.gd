class_name HotelCardTrick
extends HotelStory
## The Great Lomax finds the card you are thinking of. It is the old trick with
## twenty-one cards and it really works: say which row it is in, three times.
## Then the card is not in the pack at all.

const ROWS := 3
const EACH := 7
const CARD := Vector2(0.074, 0.104)
const HINT := "[1] [2] [3]  Say which row your card is in"
const LINES: Array[String] = ["Think of one of these cards. Tell nobody. Which row is it in?",
		"Thank you. And now which row?", "Once more. Which row?"]

var order: Array[int] = []
var turn := -1

var _cards: Array[Node3D] = []
var _station: PropStation
var _pack: Node3D
var _busy := false


func _ready() -> void:
	_pack = pivot(Vector3(0.33, 0.755, 0.17))
	rounded(Vector3(CARD.x, 0.022, CARD.y), 0.002, Vector3(0, 0.011, 0), "hotel_china", _pack)
	_back(_pack, 0.0225)
	_station = station("Pick a card", HINT, Vector3(0.95, 0.1, 0.6), Vector3(0, 0.8, 0), Vector3(0, 1.42, 0.42), Vector3(0, 0.75, 0.02))
	_station.began.connect(_begin_trick)
	_station.finished.connect(_put_away)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var row := Captions.picked(event)
		if row >= 0 and row < ROWS and not _busy and turn >= 0:
			choose(row))
	begin_story()


func _back(home: Node3D, y: float) -> void:
	var red := box(Vector3(CARD.x - 0.008, 0.0006, CARD.y - 0.008), Vector3(0, y, 0), "hotel_velvet_red", home)
	for i: int in 3:
		box(Vector3(0.05 - i * 0.016, 0.0008, 0.05 - i * 0.016), Vector3(0, 0.0002 * (i + 1), 0), ["hotel_gold", "hotel_velvet_red", "hotel_gold"][i], red).rotation.y = PI / 4.0


static func face(card: int) -> StandardMaterial3D:
	return picture("cards.png", Vector2i(13, 4), Vector2i(card % 13, card / 13), 0.1)


func _begin_trick() -> void:
	_clear()
	var deck: Array = range(52)
	deck.shuffle()
	order.assign(deck.slice(0, ROWS * EACH))
	turn = 0
	for card: int in order:
		var home := pivot(_pack.position + Vector3(0, 0.03, 0))
		sheet(CARD, face(card), Vector3(0, 0.0005, 0), home).rotation.x = -PI / 2.0
		_cards.append(home)
	_deal()


## Deals the pack out again, one card to each row in turn.
func _deal() -> void:
	_busy = true
	sound("hotel_cards", Vector3(0, 0.8, 0), -10.0)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for i: int in _cards.size():
		tween.tween_property(_cards[i], "position", _spot(i % ROWS, i / ROWS), 0.3).set_delay(i * 0.03)
		tween.tween_property(_cards[i], "rotation:y", randf_range(-0.03, 0.03), 0.3).set_delay(i * 0.03)
	Captions.say(self, LINES[turn], 60.0)
	await tween.finished
	_busy = false


func _spot(row: int, column: int) -> Vector3:
	return Vector3((column - (EACH - 1) / 2.0) * 0.083 - 0.06, 0.758 + 0.0004 * column, (row - 1) * 0.118)


## The row with the card goes between the other two. After three deals it is
## the eleventh of twenty-one, whatever it was.
func choose(row: int) -> void:
	var rows: Array[Array] = [[], [], []]
	var homes: Array[Array] = [[], [], []]
	for i: int in order.size():
		rows[i % ROWS].append(order[i])
		homes[i % ROWS].append(_cards[i])
	var first := (row + 1) % ROWS
	var last := (row + 2) % ROWS
	order.assign(rows[first] + rows[row] + rows[last])
	_cards.assign(homes[first] + homes[row] + homes[last])
	turn += 1
	if turn < 3:
		_deal()
	else:
		_reveal()


func _reveal() -> void:
	_busy = true
	var found := order[order.size() / 2]
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for i: int in _cards.size():
		tween.tween_property(_cards[i], "position", _pack.position + Vector3(0, 0.024 + i * 0.0006, 0), 0.4).set_delay(i * 0.02)
	sound("hotel_cards", Vector3(0, 0.8, 0), -10.0, 0.9)
	Captions.say(self, "I have it. It is not in the pack.", 3.0)
	await tween.finished
	_cards[_cards.size() / 2].hide()
	await pause(1.4)
	if not is_inside_tree():
		return
	sound("hotel_flourish", Vector3(0, 0.9, 0), -10.0)
	shared()["lomax_card"] = found
	kept["card"] = found
	Facts.put("hotel.card_trick")
	turn = -1
	_busy = false
	if _station.in_use():
		_station.leave()
	Captions.say(self, "Try the hat.", 4.0)


func _put_away() -> void:
	if turn >= 0:
		Captions.hush(self)
	turn = -1
	if is_inside_tree():
		_clear.call_deferred()


func _clear() -> void:
	for card: Node3D in _cards:
		card.queue_free()
	_cards.clear()
