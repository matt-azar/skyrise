class_name HospitalNightCards
extends Prop
## A hand of Eights against the other chair, which is empty. It plays well, and only
## while the player looks out of the window.
##
## Cards are numbers from 0 to 51: suit times 13, plus rank. Hearts, diamonds, clubs, spades.

signal hand_over(won: bool)

const SUITS: PackedStringArray = ["hearts", "diamonds", "clubs", "spades"]
const EIGHT := 7
const CARD := Vector2(0.062, 0.087)
const TOP := 0.735
const DRAWS := 3 ## After this many in one turn, pass.
const WINDOW := Vector3(-0.3, 1.5, -3.0)

enum { YOURS, NAMING, LOOKING, OVER }

var state := YOURS
var deck: Array[int] = []
var pile: Array[int] = []
var mine: Array[int] = []
var theirs: Array[int] = []
## The suit to follow, which an eight can change.
var suit := 0
var wins := 0
var losses := 0

var _chosen := 0
var _drawn := 0
var _station: PropStation
var _table: Node3D
var _score: Label3D
var _suit_words: Label3D
var _eye: Marker3D
var _meshes: Dictionary[int, ArrayMesh] = {}


func _ready() -> void:
	remember()
	_table = pivot(Vector3.ZERO)
	var pad := pivot(Vector3(0.3, TOP + 0.002, 0.02))
	pad.rotation.y = -0.2
	box(Vector3(0.09, 0.004, 0.13), Vector3.ZERO, "#efe6cc r0.9", pad)
	_score = HospitalNight.small_words(self, "", 0.017, Vector3(0, 0.0032, 0), Color("25356b"), "hand", pad, true)
	_score.line_spacing = -14.0
	_suit_words = HospitalNight.small_words(self, "", 0.018, Vector3(0.03, TOP + 0.003, 0.085), Color("efe6cc"), "sign", self, true)
	_station = station("Take the hand", "", Vector3(0.7, 0.14, 0.62), Vector3(0, TOP + 0.06, 0.03), Vector3(0, 1.2, 0.5), Vector3(0, TOP, 0.03))
	_station.field_of_view = 62.0
	_station.began.connect(func() -> void: _hint())
	_station.finished.connect(func() -> void:
		if state == NAMING:
			name_suit(_best_suit_of(mine)))
	_station.pressed.connect(_on_pressed)
	_eye = Marker3D.new()
	add_child(_eye)
	_eye.transform = _station.view.transform.translated(_station.position)
	deal()
	# It was half finished when the player came.
	for i: int in 2:
		deck.append(mine.pop_back())
		deck.append(theirs.pop_back())
	_show()


func capture() -> Variant:
	return {"deck": deck, "pile": pile, "mine": mine, "theirs": theirs, "suit": suit, "over": state == OVER, "wins": wins, "losses": losses}


func restore(saved: Variant) -> void:
	var from: Dictionary = saved if saved is Dictionary else {}
	wins = int(from.get("wins", 0))
	losses = int(from.get("losses", 0))
	var piles: Array = [deck, pile, mine, theirs]
	var all: Array = []
	for key: String in ["deck", "pile", "mine", "theirs"]:
		all.append_array(from.get(key, []))
	if all.size() != 52 or (from.pile as Array).is_empty(): # An older save: a new hand.
		deal()
	else:
		for i: int in 4:
			(piles[i] as Array).clear()
			for card: float in from[["deck", "pile", "mine", "theirs"][i]]:
				(piles[i] as Array).append(int(card))
		suit = clampi(int(from.get("suit", 0)), 0, 3)
		state = OVER if bool(from.get("over", false)) else YOURS
	_show()


func deal() -> void:
	deck.clear()
	pile.clear()
	mine.clear()
	theirs.clear()
	for card: int in 52:
		deck.append(card)
	deck.shuffle()
	for i: int in 7:
		mine.append(deck.pop_back())
		theirs.append(deck.pop_back())
	mine.sort()
	while deck.back() % 13 == EIGHT:
		deck.shuffle()
	pile.append(deck.pop_back())
	suit = pile[0] / 13
	state = YOURS
	_chosen = 0
	_drawn = 0


func can_play(card: int) -> bool:
	return card % 13 == EIGHT or card / 13 == suit or card % 13 == pile.back() % 13


func play(which: int) -> void:
	if state != YOURS or which < 0 or which >= mine.size():
		return
	var card := mine[which]
	if not can_play(card):
		sound("card", Vector3(0, TOP, 0.2), -18.0, 0.8)
		Captions.say(self, "It has to be %s, or another %s, or an eight." % [SUITS[suit], _rank(pile.back())], 2.4)
		return
	mine.remove_at(which)
	_lay(card)
	if mine.is_empty():
		_finish(true)
	elif card % 13 == EIGHT:
		state = NAMING
		Captions.offer(self, ["Hearts", "Diamonds", "Clubs", "Spades"])
	else:
		_look_away()
	_show()


func name_suit(which: int) -> void:
	if state != NAMING:
		return
	suit = which
	Captions.offer(self, [])
	_look_away()
	_show()


## Takes a card, or passes after three.
func draw() -> void:
	if state != YOURS:
		return
	if _drawn >= DRAWS or not _take_card(mine):
		sound("card", Vector3(0, TOP, 0), -16.0, 0.7)
		_look_away()
		return
	_drawn += 1
	_chosen = mine.size() - 1
	sound("card", Vector3(-0.09, TOP, 0), -8.0)
	_show()


## Looks out of the window for a moment. When the player looks back, the chair has played.
func _look_away() -> void:
	state = LOOKING
	_drawn = 0
	_hint()
	var away := _station.view.transform
	var out := Transform3D(Basis.looking_at(WINDOW - _eye.position, Vector3.UP), _station.view.position)
	var turn := create_tween().set_trans(Tween.TRANS_SINE)
	turn.tween_interval(0.45)
	turn.tween_method(func(part: float) -> void: _station.view.transform = away.interpolate_with(out, part), 0.0, 1.0, 0.7)
	turn.tween_callback(func() -> void:
		_their_turn()
		sound("card", Vector3(0, TOP, -0.1), -12.0, 0.95))
	turn.tween_interval(0.9)
	turn.tween_method(func(part: float) -> void: _station.view.transform = out.interpolate_with(away, part), 0.0, 1.0, 0.6)
	turn.tween_callback(func() -> void:
		_station.view.transform = away
		if state == LOOKING:
			state = YOURS
		_hint())


func _their_turn() -> void:
	for tries: int in DRAWS + 1:
		var best := -1
		for card: int in theirs: # It keeps its eights for later.
			if can_play(card) and (best < 0 or best % 13 == EIGHT):
				best = card
		if best >= 0:
			theirs.erase(best)
			_lay(best)
			if best % 13 == EIGHT:
				suit = _best_suit_of(theirs)
			break
		if tries == DRAWS or not _take_card(theirs):
			break
	if theirs.is_empty():
		_finish(false)
	_show()


func _best_suit_of(hand: Array[int]) -> int:
	var count: Array[int] = [0, 0, 0, 0]
	for card: int in hand:
		count[card / 13] += 1
	return count.find(count.max())


func _take_card(hand: Array[int]) -> bool:
	if deck.is_empty(): # Turn the pile over, all but its top card.
		var top: int = pile.pop_back()
		deck.append_array(pile)
		deck.shuffle()
		pile.assign([top])
	if deck.is_empty():
		return false
	hand.append(deck.pop_back())
	return true


func _lay(card: int) -> void:
	pile.append(card)
	suit = card / 13
	sound("card", Vector3(0, TOP, 0), -6.0, randf_range(0.95, 1.05))


func _finish(won: bool) -> void:
	state = OVER
	wins += int(won)
	losses += int(not won)
	Captions.say(self, "You are out of cards. The other chair looks as if it is smiling." if won else "The other chair is out of cards. It made hardly any fuss.", 3.5)
	fact("hospital_night_cards")
	HospitalNight.tell(self, &"cards_won" if won else &"cards_lost")
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.remark("Beat an empty chair at cards." if won else "Lost at cards, to a chair.")
	hand_over.emit(won)
	_hint()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		_station.leave()
		return
	match state:
		NAMING:
			var picked := Captions.picked(event)
			if picked >= 0 and picked < 4:
				name_suit(picked)
		OVER:
			if event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
				sound("hotel_cards", Vector3(0, TOP, 0), -6.0)
				deal()
				_show()
		YOURS:
			if event.is_action_pressed(&"left"):
				_chosen = maxi(_chosen - 1, 0)
				_show()
			elif event.is_action_pressed(&"right"):
				_chosen = mini(_chosen + 1, mine.size() - 1)
				_show()
			elif event.is_action_pressed(&"back"):
				draw()
			elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire") or event.is_action_pressed(&"forward"):
				play(_chosen)


func _hint() -> void:
	match state:
		YOURS:
			var pull := "[S]  Pass" if _drawn >= DRAWS else "[S]  Draw a card"
			_station.say_hint("[A] [D]  Choose      [E]  Play it      %s      [Q]  Get up" % pull)
		NAMING:
			_station.say_hint("An eight. Name a suit with [1] to [4]")
		LOOKING:
			_station.say_hint("You look out of the window")
		OVER:
			_station.say_hint("[E]  Deal again      [Q]  Get up")


func _exit_tree() -> void:
	if state == NAMING:
		Captions.offer(self, [])


# --- The table


func _show() -> void:
	_hint()
	for old: Node in _table.get_children():
		_table.remove_child(old)
		old.queue_free()
	_chosen = clampi(_chosen, 0, maxi(mine.size() - 1, 0))
	if not deck.is_empty():
		var high := deck.size() * 0.0003
		box(Vector3(CARD.x - 0.002, high, CARD.y - 0.002), Vector3(-0.075, TOP + high / 2.0, -0.03), "#efe8d4 r0.8", _table)
		_card(-1, Vector3(-0.075, TOP + high + 0.0006, -0.03), 0.04)
	for i: int in mini(pile.size(), 3):
		var card := pile[pile.size() - mini(pile.size(), 3) + i]
		_card(card, Vector3(0.02, TOP + 0.001 + i * 0.0008, -0.03), sin(card * 2.4) * 0.16)
	var wide := minf(0.056, 0.52 / maxf(mine.size(), 1.0))
	for i: int in mine.size():
		var is_chosen := i == _chosen and state != OVER
		var at := Vector3((i - (mine.size() - 1) / 2.0) * wide, TOP + 0.012 + i * 0.0009, 0.17 - (0.022 if is_chosen else 0.0))
		var card := _card(mine[i], at, 0.0)
		card.rotation.x = -PI / 2.0 + 0.22
	for i: int in theirs.size():
		var turn := (i - (theirs.size() - 1) / 2.0)
		if state == OVER:
			_card(theirs[i], Vector3(turn * 0.05, TOP + 0.001 + i * 0.0006, -0.21), PI)
		else: # Held up by nobody, just over the edge of the table.
			var card := _card(-1, Vector3(turn * 0.028, TOP + 0.052 - absf(turn) * 0.002, -0.25 + i * 0.0008), 0.0)
			card.rotation = Vector3(-0.35, 0, -turn * 0.09)
	_score.text = "you    %d\nchair  %d" % [wins, losses]
	_suit_words.text = SUITS[suit].to_upper() if not pile.is_empty() and pile.back() % 13 == EIGHT else ""


func _card(card: int, at: Vector3, turn: float) -> MeshInstance3D:
	var made := part(_mesh(card), at, _table)
	made.rotation = Vector3(-PI / 2.0, turn, 0)
	return made


## A face, or the back if `card` is -1.
func _mesh(card: int) -> ArrayMesh:
	if not _meshes.has(card):
		var cell := card % 26 if card >= 0 else 27
		var sheet := "cards_1" if card >= 0 and card < 26 else "cards_2"
		_meshes[card] = HospitalNight.quad(sheet, Rect2(cell % 7 * 146 + 1, cell / 7 * 208 + 1, 144, 202), CARD)
	return _meshes[card]


static func _rank(card: int) -> String:
	return ["ace", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "jack", "queen", "king"][card % 13]
