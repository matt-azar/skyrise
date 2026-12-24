class_name HotelPatience
extends Prop
## A game of patience somebody left near its end. Each pile runs up from nine
## to king in one suit. Two cards may wait at the side.

const TOP := 0.765
const FROM := 10 # The first rank still to be placed.

var piles: Array[int] = [9, 9, 9, 9]
var columns: Array[Array] = [[], [], [], []] # Of HotelPlayingCard.
var waiting: Array[HotelPlayingCard] = [null, null]
var finished_games := 0

var _handles: Dictionary[HotelPlayingCard, Interactable] = {}
var _busy := false
var _extra: Array[HotelPlayingCard] = []


func _ready() -> void:
	remember()
	handle("Deal again", Vector3(0.12, 0.06, 0.14), Vector3(0.36, TOP + 0.03, -0.2), func(_player: Player) -> void: deal())
	for i: int in 6:
		_loose(randi() % 52, false, Vector3(0.36, TOP + 0.002 + i * 0.0014, -0.2))
	deal(true)


func capture() -> Variant:
	return finished_games


func restore(state: Variant) -> void:
	finished_games = int(state)


## Four columns of four, picked so that the game can be finished.
static func solvable_deal() -> Array[Array]:
	while true:
		var codes: Array[int] = []
		for suit: int in 4:
			for rank: int in range(FROM, 14):
				codes.append(suit * 13 + rank - 1)
		codes.shuffle()
		var deal_: Array[Array] = [[], [], [], []]
		for i: int in codes.size():
			deal_[i % 4].append(codes[i])
		if can_finish(deal_, [], [9, 9, 9, 9], {}):
			return deal_
	return []


static func can_finish(cols: Array[Array], held: Array, tops: Array, seen: Dictionary) -> bool:
	if tops == [13, 13, 13, 13]:
		return true
	var rest := held.duplicate()
	rest.sort()
	var key := str(cols.map(func(col: Array) -> int: return col.size()), rest)
	if seen.has(key):
		return false
	seen[key] = true
	for card: int in held:
		if tops[card / 13] == card % 13:
			var fewer := held.duplicate()
			fewer.erase(card)
			var higher := tops.duplicate()
			higher[card / 13] += 1
			return can_finish(cols, fewer, higher, seen)
	for i: int in 4:
		if cols[i].is_empty():
			continue
		var card: int = cols[i].back()
		var next := cols.duplicate(true)
		next[i].pop_back()
		if tops[card / 13] == card % 13:
			var higher := tops.duplicate()
			higher[card / 13] += 1
			if can_finish(next, held, higher, seen):
				return true
		elif held.size() < 2 and can_finish(next, held + [card], tops, seen):
			return true
	return false


func deal(at_once := false) -> void:
	if _busy:
		return
	for card: HotelPlayingCard in _handles:
		card.queue_free()
	_handles.clear()
	waiting = [null, null]
	piles = [9, 9, 9, 9]
	for card: HotelPlayingCard in _extra:
		card.queue_free()
	_extra.clear()
	for suit: int in 4:
		_extra.append(_loose(suit * 13 + 8, true, _pile_at(suit)))
	if not at_once:
		sound("hotel_shuffle", Vector3(0, TOP, 0), -12.0)
	var picked := solvable_deal()
	for i: int in 4:
		columns[i] = []
		for j: int in 4:
			var card := HotelPlayingCard.make(picked[i][j], at_once)
			var at := Vector3(-0.19 + i * 0.105, TOP + 0.002 + j * 0.0014, 0.0 + j * 0.032)
			card.position = at if at_once else Vector3(0.36, TOP + 0.02, -0.2)
			add_child(card)
			if not at_once:
				card.slide(at, true, (j * 4 + i) * 0.07)
			columns[i].append(card)
			_handles[card] = handle("", Vector3(HotelPlayingCard.SIZE.x, 0.012, HotelPlayingCard.SIZE.y), Vector3(0, 0.004, 0), func(_player: Player) -> void: move(card), card)
	_enable()


## Sends a card to its pile, or to the side to wait.
func move(card: HotelPlayingCard) -> bool:
	if _busy:
		return false
	var suit := card.code / 13
	var spare := waiting.find(card)
	if piles[suit] == card.code % 13:
		piles[suit] += 1
		_take(card, spare)
		card.slide(_pile_at(suit) + Vector3.UP * (piles[suit] - 9) * 0.0014, true)
		_handles[card].enabled = false
		_enable()
		if piles == [13, 13, 13, 13]:
			_win()
		return true
	if spare < 0 and waiting.has(null):
		_take(card, spare)
		spare = waiting.find(null)
		waiting[spare] = card
		card.slide(Vector3(0.36, TOP + 0.002, -0.02 + spare * 0.125), true)
		_enable()
		return true
	Captions.say(self, "It has to wait for the %s." % HotelPlayingCard.title(suit * 13 + piles[suit]))
	return false


func _take(card: HotelPlayingCard, spare: int) -> void:
	if spare >= 0:
		waiting[spare] = null
	for column: Array in columns:
		column.erase(card)


func _enable() -> void:
	for card: HotelPlayingCard in _handles:
		_handles[card].enabled = waiting.has(card)
	for column: Array in columns:
		if not column.is_empty():
			_handles[column.back()].enabled = true
	for card: HotelPlayingCard in _handles:
		_handles[card].collision_layer = Interactable.LAYER if _handles[card].enabled else 0
		_handles[card].prompt = "Move the " + HotelPlayingCard.title(card.code)


func _win() -> void:
	_busy = true
	finished_games += 1
	fact("hotel_patience")
	Captions.say(self, "It comes out." if finished_games == 1 else "It comes out again.")
	await get_tree().create_timer(5.0, false).timeout
	# Whoever it belongs to deals again once nobody is looking.
	var hotel := Hotel.of(self)
	while hotel != null and hotel.is_watched(global_transform * Vector3(0, TOP, 0)):
		await get_tree().create_timer(1.0, false).timeout
	_busy = false
	deal()


func _pile_at(suit: int) -> Vector3:
	return Vector3(-0.19 + suit * 0.105, TOP + 0.002, -0.2)


func _loose(code: int, up: bool, at: Vector3) -> HotelPlayingCard:
	var card := HotelPlayingCard.make(code, up)
	card.position = at
	add_child(card)
	return card
