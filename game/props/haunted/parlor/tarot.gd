class_name HauntedTarot
extends Prop
## The Merrow tarot: twenty-two cards of the house. A reading is three cards, and
## the last is about whoever in the house still wants something.
## The player's side is +Z. The cards come from tools/assets/haunted_parlor.py.

const TOP := 0.74
const CARD := Vector2(0.092, 0.161)
const DECK := Vector3(-0.27, TOP, -0.06)
const ACROSS := 6.0
const ROWS := 4.0
const BACK := 22

var drawn: Array[int] = []
var step := 0

var _station: PropStation
var _cards: Array[Node3D] = []
var _busy := false


func _ready() -> void:
	for i: int in 5: # The rest of the pack, not quite square.
		var layer := _card(BACK, DECK + Vector3(randf_range(-0.002, 0.002), 0.003 + i * 0.004, randf_range(-0.002, 0.002)))
		layer.rotation = Vector3(0, randf_range(-0.03, 0.03), PI)
	_station = station("Have your cards read", "[Space]  Turn a card      [Esc]  Leave", Vector3(0.8, 0.12, 0.7), Vector3(0, TOP + 0.04, 0), Vector3(0.06, 1.24, 0.33), Vector3(0.06, TOP, 0.03))
	_station.field_of_view = 46.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			next())
	_station.began.connect(func() -> void:
		if step == 0:
			next())
	Blocks.light_from_probes(self)


## Turns the next card, then says what the house asks, then gathers them up.
func next() -> void:
	if _busy:
		return
	_busy = true
	if step < 3:
		await _deal(step)
		step += 1
	elif step == 3:
		_sum_up()
		step += 1
	else:
		for card: Node3D in _cards:
			var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
			tween.tween_property(card, ^"position", DECK + Vector3(0, 0.025, 0), 0.3)
			tween.tween_property(card, ^"rotation", Vector3(0, 0, PI), 0.3)
		sound("card", DECK, -8.0, 0.8)
		await get_tree().create_timer(0.35, false).timeout
		for card: Node3D in _cards:
			card.queue_free()
		_cards.clear()
		drawn.clear()
		step = 0
		await _deal(0)
		step = 1
	_busy = false


func _deal(which: int) -> void:
	var words := HauntedParlorArt.words()
	var id := _choose(which)
	drawn.append(id)
	var known: Array = words.cards[id]
	var reversed := randf() < 0.3
	var card := _card(id, DECK + Vector3(0, 0.026, 0))
	card.rotation.z = PI
	_cards.append(card)
	sound("card", DECK, -7.0, randf_range(0.95, 1.05))
	var to := Vector3(-0.08 + which * 0.14, TOP + 0.003, 0.02 + 0.01 * absf(which - 1.0))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(card, ^"position", to + Vector3(0, 0.07, 0), 0.4)
	tween.parallel().tween_property(card, ^"rotation:y", (PI if reversed else 0.0) + randf_range(-0.04, 0.04), 0.4)
	tween.tween_property(card, ^"rotation:z", 0.0, 0.35)
	tween.tween_property(card, ^"position", to, 0.18)
	await tween.finished
	Captions.say(self, "%s: %s%s. %s" % [words.seats[which], known[0], ", upside down" if reversed else "", known[2 if reversed else 1]], 7.0)
	if id == 13 or id == 16:
		var house := HauntedHouse.of(self)
		if house != null:
			house.gutter(global_position, 5.0, 2.0)


## Any card, except that the third one speaks for a spirit who still waits.
func _choose(which: int) -> int:
	var cards: Array = HauntedParlorArt.words().cards
	var all := range(cards.size()).filter(func(i: int) -> bool: return i not in drawn)
	if which == 2:
		var house := HauntedHouse.of(self)
		var asking := all.filter(func(i: int) -> bool:
			var who := String(cards[i][3])
			return not who.is_empty() and (house == null or not house.is_rested(who)))
		if not asking.is_empty():
			return asking.pick_random()
		if 21 in all:
			return 21
	return all.pick_random()


func _sum_up() -> void:
	var words := HauntedParlorArt.words()
	var who := String(words.cards[drawn[2]][3])
	var house := HauntedHouse.of(self)
	if who.is_empty() or (house != null and house.is_rested(who)):
		Captions.say(self, "The house asks for nothing more. It is glad you came.", 6.0)
	else:
		Captions.say(self, String(words.asks[who]), 6.0)


## A card lying face up, its top toward -Z.
func _card(id: int, at: Vector3) -> Node3D:
	var card := pivot(at)
	for side: int in 2:
		var face := id if side == 0 else BACK
		var cut := Rect2((face % int(ACROSS)) / ACROSS, (face / int(ACROSS)) / ROWS, 1.0 / ACROSS, 1.0 / ROWS)
		var sheet := part(HauntedParlorArt.picture(CARD, "cards.jpg", cut), Vector3(0, 0.0008 if side == 0 else -0.0008, 0), card)
		sheet.rotation.x = -PI / 2.0 if side == 0 else PI / 2.0
	return card
