class_name CasinoPoolRaft
extends Prop
## The floating table: Red Dog, played by swimmers. Two cards are laid with a gap between them,
## and the bet is that a third falls in the gap. The origin is on the water.
##
## The odds are the old ones: a gap of one pays 5 to 1, two 4 to 1, three 2 to 1, more even
## money. Two cards in a row are a push. A pair pays 11 to 1 if the third makes three.
## Bets settle at the end of a hand, so swimming off halfway costs nothing.

enum Phase { BET, BUSY, PLAY }

const TOP := 0.17
const BIG := 1.55 # Cards for wet hands
const MOST := 50

var phase := Phase.BET
var bet := 5
var deck: Array[int] = []
var cards: Array[HotelPlayingCard] = []

var _station: PropStation
var _raft: Node3D
var _felt: Node3D
var _wager: HotelChipStack
var _voice: Voice
var _raised := false
var _round := 0
var _clock := 0.0


func _ready() -> void:
	_raft = pivot(Vector3.ZERO)
	var hull := CasinoPoolWet.new() # Seen from below as well
	hull.turned([Vector2(0.52, -0.14), Vector2(0.6, -0.1), Vector2(0.64, -0.02), Vector2(0.64, 0.06), Vector2(0.6, 0.13), Vector2(0, 0.13)] as Array[Vector2], Vector3.ZERO, Color("ecdcb6"), 28)
	hull.put(Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.141), Vector2(0.53, -0.14)]), null, 28), Color("ecdcb6"))
	for i: int in 10:
		var turn := Basis(Vector3.UP, TAU * i / 10.0)
		hull.box(Vector3(0.2, 0.17, 0.025), turn * Vector3(0, 0.02, 0.632), Color("c8452f"), turn)
	hull.done(_raft)
	cylinder(0.56, 0.03, Vector3(0, 0.15, 0), "#12595c r0.95", _raft)
	lathe([Vector2(0.55, 0), Vector2(0.6, 0.0), Vector2(0.605, 0.03), Vector2(0.58, 0.045), Vector2(0.555, 0.03)] as Array[Vector2], Vector3(0, 0.135, 0), "pent_brass", _raft)
	for i: int in 3: # Places for the cards
		box(Vector3(0.13, 0.001, 0.175), Vector3((i - 1) * 0.17, 0.1657, -0.08), "#d9a441 r0.5", _raft)
		box(Vector3(0.12, 0.001, 0.165), Vector3((i - 1) * 0.17, 0.1662, -0.08), "#0f4a4d r0.95", _raft)
	for line: Array in [["RED DOG", 0.075, -0.29, "sign"], ["one between pays 5   two 4   three 2   more 1", 0.031, 0.06, "sign_light"]]:
		words(line[0], line[1], Vector3(0, 0.1665, line[2]), Color("ecdcb6"), line[3], _raft).rotation.x = -PI / 2.0
	rounded(Vector3(0.1, 0.06, 0.03), 0.01, Vector3(0.36, 0.195, -0.28), "pent_brass", _raft) # Lena's grille
	for i: int in 4:
		box(Vector3(0.08, 0.005, 0.004), Vector3(0.36, 0.178 + i * 0.011, -0.264), "#17130f r0.6", _raft)
	_felt = pivot(Vector3(0, TOP, 0), _raft)
	_felt.scale = Vector3.ONE * BIG
	_wager = HotelChipStack.new()
	_wager.position = Vector3(-0.03, 0.0, 0.17)
	_felt.add_child(_wager)
	Blocks.add_shape(self, "Raft", Vector3(1.15, 1.2, 1.15), Vector3(0, 0.3, 0))
	_station = station("Play Red Dog", "", Vector3(1.6, 1.3, 1.6), Vector3(0, 0.35, 0), Vector3(0, 0.95, 0.66), Vector3(0, TOP, -0.03))
	_station.field_of_view = 58.0
	_station.began.connect(_sit)
	_station.finished.connect(func() -> void: Captions.offer(self, []))
	_station.pressed.connect(_on_pressed)
	_voice = Voice.add_to(self, Vector3(0.36, 0.2, -0.28), -4.0)
	var near := VisibleOnScreenNotifier3D.new()
	near.aabb = AABB(Vector3(-0.7, -0.2, -0.7), Vector3(1.4, 0.5, 1.4))
	add_child(near)
	near.screen_entered.connect(set_process.bind(true))
	near.screen_exited.connect(set_process.bind(false))
	set_process(false)
	CasinoPoolWet.only_near(self, 12.0)


func _process(delta: float) -> void:
	_clock += delta
	_raft.position.y = sin(_clock * 1.1) * 0.012
	_raft.rotation = Vector3(sin(_clock * 0.8) * 0.012, 0, cos(_clock * 0.9) * 0.012)


static func rank(code: int) -> int:
	var low := HotelPlayingCard.rank_of(code)
	return 14 if low == 1 else low


## How many ranks lie between two cards, or -1 for a pair.
static func gap(a: int, b: int) -> int:
	return absi(rank(a) - rank(b)) - 1


## What one chip wins if the third card falls between.
static func odds(between: int) -> int:
	return {1: 5, 2: 4, 3: 2}.get(between, 1)


func _sit() -> void:
	Casino.stake(self)
	if phase == Phase.BET:
		bet = clampi(bet, Casino.LEAST, mini(MOST, maxi(Casino.chips(self), Casino.LEAST)))
		_hint()
	elif phase == Phase.PLAY:
		_offer()


func _hint() -> void:
	_wager.show_amount(bet)
	if _station.in_use():
		_station.say_hint("Bet %d of %d      [A] [D]  Change      [Space]  Deal" % [bet, Casino.chips(self)])


func _on_pressed(event: InputEvent) -> void:
	match phase:
		Phase.BET:
			if event.is_action_pressed(&"right"):
				_change(5)
			elif event.is_action_pressed(&"left"):
				_change(-5)
			elif event.is_action_pressed(&"fire"):
				deal()
		Phase.PLAY:
			var picked := Captions.picked(event)
			if picked == 0:
				third()
			elif picked == 1 and Casino.chips(self) >= bet * 2:
				raise()


func _change(by: int) -> void:
	bet = clampi(bet + by, Casino.LEAST, mini(MOST, maxi(Casino.chips(self), Casino.LEAST)))
	sound("hotel_chips", Vector3(0, TOP, 0.2), -14.0, randf_range(0.9, 1.1))
	_hint()


func deal() -> void:
	if phase != Phase.BET:
		return
	Casino.stake(self)
	bet = clampi(bet, Casino.LEAST, mini(MOST, Casino.chips(self)))
	phase = Phase.BUSY
	_raised = false
	_round += 1
	for card: HotelPlayingCard in cards:
		card.slide(Vector3(-0.27, 0.0, -0.1), false, 0.0, 0.0, card != cards[0])
	if not cards.is_empty():
		await _pause(0.5)
		for card: HotelPlayingCard in cards:
			card.queue_free()
		cards.clear()
	if deck.size() < 12:
		deck = HotelPlayingCard.shuffled()
		sound("hotel_shuffle", Vector3(0, TOP, 0), -10.0)
		await _pause(1.0)
	_lay(-0.11)
	await _pause(0.5)
	_lay(0.11)
	await _pause(0.6)
	var between := gap(cards[0].code, cards[1].code)
	if between == 0:
		_voice.speak("casino_pool/raft_row")
		_settle(0, "Two in a row. Nobody wins.")
	elif between < 0:
		_voice.speak("casino_pool/raft_pair")
		await _pause(1.0)
		_lay(0.0)
		await _pause(0.7)
		var three := rank(cards[2].code) == rank(cards[0].code)
		_settle(bet * 11 if three else 0, "Three of a kind, at 11 to 1!" if three else "A pair, and no third. Nobody wins.")
	else:
		_voice.speak("casino_pool/raft_gap_%d" % mini(between, 4))
		phase = Phase.PLAY
		_offer()


func _offer() -> void:
	if not _station.in_use():
		return
	var between := gap(cards[0].code, cards[1].code)
	Captions.offer(self, ["Turn the card", "Double the bet first"] if Casino.chips(self) >= bet * 2 else ["Turn the card"])
	_station.say_hint("%d between. It pays %d to 1." % [between, odds(between)])


func raise() -> void:
	if phase != Phase.PLAY:
		return
	_raised = true
	_wager.show_amount(bet * 2)
	sound("hotel_chips", Vector3(0, TOP, 0.2), -10.0)
	third()


func third() -> void:
	if phase != Phase.PLAY:
		return
	phase = Phase.BUSY
	Captions.offer(self, [])
	_lay(0.0)
	await _pause(0.75)
	var low := mini(rank(cards[0].code), rank(cards[1].code))
	var high := maxi(rank(cards[0].code), rank(cards[1].code))
	var fell := rank(cards[2].code)
	var stake := bet * (2 if _raised else 1)
	if fell > low and fell < high:
		_voice.speak("casino_pool/raft_in_%d" % (_round % 2))
		_settle(stake * odds(high - low - 1), "The %s falls between." % HotelPlayingCard.title(cards[2].code))
	else:
		_voice.speak("casino_pool/raft_out_%d" % (_round % 2))
		_settle(-stake, "The %s falls outside." % HotelPlayingCard.title(cards[2].code))


func _settle(change: int, line: String) -> void:
	Captions.offer(self, [])
	if change != 0:
		Casino.pay(self, change)
		sound("hotel_chips", Vector3(0, TOP, 0.2), -8.0)
	if change > 0:
		var casino := Casino.of(self)
		if casino != null:
			casino.tell(&"won", {"id": "red_dog", "by": change})
	Captions.say(self, line + ("" if change == 0 else "  %+d" % change), 4.0)
	phase = Phase.BET
	bet = clampi(bet, Casino.LEAST, mini(MOST, maxi(Casino.chips(self), Casino.LEAST)))
	_hint()


func _lay(x: float) -> void:
	var card := HotelPlayingCard.make(deck.pop_back())
	card.position = Vector3(0.27, 0.0, -0.12)
	_felt.add_child(card)
	cards.append(card)
	card.slide(Vector3(x, 0.001, -0.052), true)


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
