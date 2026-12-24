class_name CasinoPitIvy
extends Prop
## The table that is kept for Ivy, with every chip she left behind. A game goes on there, a step at a time and
## only while nobody looks. She doesn't lose. A chip laid beside hers does as well as hers does.

const TOP := 0.782
const HERS := Vector3(0, TOP, 0.2)
const OURS := Vector3(0.13, TOP, 0.2)
const AWAY := 3.2 # Seconds unwatched until something has moved.
const NATURALS: Array[int] = [10, 11, 12, 9]

var step := 0 # 0 dealt, 1 shown, 2 paid, 3 gathered
var beside := 0
var hands := 0

var _cards: Array[HotelPlayingCard] = []
var _chip: HotelChipStack
var _ours: HotelChipStack
var _pile: HotelChipStack # Everything she won that night, one chip short.
var _handle: Interactable
var _lena: CasinoPitHouse
var _was_seen := false
var _unseen := 0.0
var _seed := 0


func _ready() -> void:
	remember()
	_chip = HotelChipStack.new()
	add_child(_chip)
	_pile = HotelChipStack.new()
	_pile.position = Vector3(-0.32, TOP, 0.06)
	add_child(_pile)
	_ours = HotelChipStack.new()
	_ours.position = OURS
	add_child(_ours)
	_lena = CasinoPitHouse.at(self, Vector3(0, TOP + 0.1, -0.4))
	_handle = handle("", Vector3(0.3, 0.12, 0.24), HERS + Vector3(0.05, 0.05, 0), func(_player: Player) -> void: touch())
	var watch := Timer.new()
	watch.wait_time = 0.4
	watch.autostart = true
	watch.timeout.connect(_look)
	add_child(watch)
	for seat: Node in find_children("*", "Seat", true, false):
		(seat as Seat).used.connect(func(_player: Player) -> void: _lena.insist("ivy_kept"))
	_show()


func capture() -> Variant:
	return {"step": step, "beside": beside, "hands": hands, "seed": _seed}


func restore(state: Variant) -> void:
	var from := state as Dictionary
	step = clampi(int(from.get("step", 0)), 0, 3)
	beside = int(from.get("beside", 0))
	hands = int(from.get("hands", 0))
	_seed = int(from.get("seed", 0))
	_show()


## Puts a chip beside hers, or picks up what is there.
func touch() -> void:
	if beside > 0:
		Casino.pay(self, beside)
		Captions.say(self, "%d chips. They are a little cold." % beside if beside > 5 else "You take your chip back.", 3.5)
		beside = 0
	elif step == 0 and Casino.chips(self) >= 5:
		Casino.pay(self, -5)
		beside = 5
		Captions.say(self, "You put 5 beside hers. It would be rude to watch.", 4.0)
	else:
		Captions.say(self, "Her chips stay where she left them. You find you have put your hand back in your pocket.", 4.0)
		return
	sound("hotel_chips", OURS, -8.0)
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
	elif step == 2:
		hands += 1
		if beside == 5:
			beside = 10
	sound("hotel_card", HERS, -22.0, 0.9)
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
	_chip.show_amount(25 if step != 2 else 50)
	_ours.show_amount(beside)
	_pile.show_amount(3995 + 25 * mini(hands, 40))
	_handle.prompt = "Pick up your chips" if beside > 5 else "Take your chip back" if beside > 0 else "Put a chip beside hers" if step == 0 else "Touch her chips"


func _lay(code: int, at: Vector3, up: bool) -> void:
	var card := HotelPlayingCard.make(code, up)
	card.position = Vector3(at.x, TOP + 0.002 + at.y, at.z + 0.0)
	add_child(card)
	_cards.append(card)
