class_name CasinoPitIvy
extends Prop
## The reserved table. A hand is dealt, shown and gathered there, a step at a time and only while
## nobody looks. It makes no sound, and nothing says so.

const TOP := 0.782
const HERS := Vector3(0, TOP, 0.2)
const PILE := 240 # Chips beside the cards.
const AWAY := 3.2 # Seconds unwatched until something has moved.
const NATURALS: Array[int] = [10, 11, 12, 9]

var step := 0 # 0 dealt, 1 and 2 shown, 3 gathered

var _cards: Array[HotelPlayingCard] = []
var _chip: HotelChipStack
var _was_seen := false
var _unseen := 0.0
var _seed := 0


func _ready() -> void:
	remember()
	_chip = HotelChipStack.new()
	add_child(_chip)
	var pile := HotelChipStack.new()
	pile.position = Vector3(-0.32, TOP, 0.06)
	add_child(pile)
	pile.show_amount(PILE)
	var watch := Timer.new()
	watch.wait_time = 0.4
	watch.autostart = true
	watch.timeout.connect(_look)
	add_child(watch)
	_show()


func capture() -> Variant:
	return {"step": step, "seed": _seed}


func restore(state: Variant) -> void:
	var from := state as Dictionary
	step = clampi(int(from.get("step", 0)), 0, 3)
	_seed = int(from.get("seed", 0))
	_show()


func _look() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or absf(player.global_position.y - global_position.y) > 2.0:
		return
	var house := Casino.of(self)
	if house == null:
		return
	if house.is_watched(to_global(HERS + Vector3.UP * 0.03)):
		_was_seen = _was_seen or player.global_position.distance_to(global_position) < 7.0
		_unseen = 0.0
	elif _was_seen:
		_unseen += 0.4
		if _unseen >= AWAY:
			advance()


func advance() -> void:
	_was_seen = false
	_unseen = 0.0
	step = (step + 1) % 4
	if step == 0:
		_seed += 1
	_show()


func _show() -> void:
	for card: HotelPlayingCard in _cards:
		card.queue_free()
	_cards.clear()
	if step < 3:
		var up := step > 0
		_lay((_seed * 7 % 4) * 13, Vector3(-0.035, 0, 0.07), up) # An ace, and something worth ten.
		_lay((_seed * 5 % 4) * 13 + NATURALS[_seed % 4], Vector3(0.0, 0.001, 0.055), up)
		_lay((_seed * 3 % 4) * 13 + 9, Vector3(-0.045, 0, -0.2), true)
		_lay((_seed % 4) * 13 + 7 + _seed % 3, Vector3(0.045, 0, -0.2), up)
	_chip.position = HERS + (Vector3(0, 0, 0.02) if step != 3 else Vector3(0.0, 0, 0.1))
	_chip.show_amount(25)


func _lay(code: int, at: Vector3, up: bool) -> void:
	var card := HotelPlayingCard.make(code, up)
	card.position = Vector3(at.x, TOP + 0.002 + at.y, at.z + 0.0)
	add_child(card)
	_cards.append(card)
