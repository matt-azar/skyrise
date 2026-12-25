class_name CasinoPokerBaccaratTable
extends CasinoPokerCardTable
## Baccarat behind the velvet rope. The player backs a side and then turns that side's cards
## over: hold the key to bend one up slowly, and let go to think about it.
##
## The banker's wins pay even money less a twentieth. That commission is written down and
## collected when it comes to a whole chip.

enum Phase { BET, BUSY, TURN }

const SIDES: Array[String] = ["player", "banker", "tie"]
const SHOE := Vector3(1.02, TOP + 0.09, -0.3)
const TRAY := Vector3(-0.95, TOP + 0.02, -0.38)
const LARGE := 1.3
const BEADS := 48
const COLORS: Dictionary[String, Color] = {"player": Color("2f6fd0"), "banker": Color("d03a34"), "tie": Color("2f9a58")}

var phase := Phase.BET
var bet := 10
var side := "player"
var owed := 0 ## Commission, in twentieths of a chip.
var results: Array[String] = []
var won := 0
var shoe: Array[int] = []
var coup: Dictionary = {}

var _cards: Dictionary[String, Array] = {"player": [], "banker": []}
var _wager: HotelChipStack
var _pile: HotelChipStack
var _beads: MultiMeshInstance3D
var _tally: Label3D
var _score: Dictionary[String, Label3D] = {}
var _turning: HotelPlayingCard # The one the player bends.
var _bend := 0.0
var _run := 0

signal turned


func _ready() -> void:
	_dice.randomize()
	_felt_words()
	_pile = chips_at(Vector3(0.42, TOP, 0.52))
	_wager = chips_at(_bet_at("player"))
	_bead_board()
	_make_shoe()
	sit_down("Play baccarat", Vector3(1.6, 0.3, 0.6), Vector3(0, 0.82, 0.5), Vector3(0, 1.52, 0.86), Vector3(0, TOP, -0.06), 60.0)
	_station.began.connect(_sit)
	_station.finished.connect(func() -> void:
		set_process(false)
		if _turning != null:
			_finish_card())
	_station.pressed.connect(_on_pressed)
	grille(Vector3(0, TOP + 0.1, -0.5))
	set_process(false)
	remember()
	FloorManager.when_complete(_count)
	_show_beads()


func capture() -> Dictionary:
	return {"results": results.duplicate(), "owed": owed, "won": won, "bet": bet}


func restore(state: Dictionary) -> void:
	results.assign(state.get("results", []))
	owed = int(state.get("owed", 0))
	won = int(state.get("won", 0))
	bet = int(state.get("bet", 10))
	_show_beads()
	_count()


## Backs a side and deals. `with` is a shoe to use, for tests.
func back(new_side: String, with: Array[int] = []) -> void:
	if phase != Phase.BET:
		return
	Casino.stake(self)
	side = new_side
	bet = clampi(bet, Casino.LEAST, maxi(Casino.chips(self), Casino.LEAST))
	phase = Phase.BUSY
	Captions.offer(self, [])
	for each: String in _cards:
		if not _cards[each].is_empty():
			muck(_cards[each], TRAY)
		_cards[each] = []
		_score[each].text = ""
	if shoe.size() < 30:
		shoe = HotelPlayingCard.shuffled(8)
		shoe.resize(416 - 1 - HotelPlayingCard.rank_of(shoe[-1])) # The first card says how many to burn.
		sound("hotel_shuffle", SHOE, -10.0)
		Captions.say(self, "The shoe is reshuffled. It holds eight decks.", 2.5)
		await pause(1.6)
	if not with.is_empty():
		shoe = with.duplicate()
	coup = CasinoPokerBaccarat.coup(shoe)
	_wager.position = _bet_at(side)
	_wager.show_amount(bet)
	_count()
	clatter(_wager.position)
	call_out("no_more")
	await pause(0.9)
	for i: int in 2:
		for each: String in ["player", "banker"]:
			_deal(each)
			await pause(0.4)
	await _open("player", 0)
	await _open("banker", 0)
	var mine: Array[int] = coup.player
	var bank: Array[int] = coup.banker
	if CasinoPokerBaccarat.is_natural(mine, bank):
		call_out("natural")
		await pause(1.0)
	if mine.size() > 2:
		call_out("card_player")
		await pause(0.7)
		_deal("player")
		await pause(0.6)
		await _open("player", 2)
	if bank.size() > 2:
		call_out("card_banker")
		await pause(0.7)
		_deal("banker")
		await pause(0.6)
		await _open("banker", 2)
	await pause(0.5)
	_settle()


func _settle() -> void:
	var winner: String = coup.winner
	var player: int = CasinoPokerBaccarat.points(coup.player)
	var banker: int = CasinoPokerBaccarat.points(coup.banker)
	results.append(winner)
	if results.size() > BEADS:
		results.pop_front()
	_show_beads()
	call_out(winner + "_wins" if winner != "tie" else "tie")
	var change := 0
	var words_ := "Player %d, banker %d. " % [player, banker]
	if winner == side:
		change = bet * 8 if side == "tie" else bet
		words_ += "You win."
		if side == "banker":
			owed += bet
			if owed >= 20:
				var fee := owed / 20
				owed %= 20
				change -= fee
				words_ += " The house takes %d in commission." % fee
	elif winner == "tie":
		words_ += "A tie. Your bet comes back."
	else:
		change = -bet
		words_ += "The house wins." if side != "tie" else "No tie."
	Casino.pay(self, change)
	_wager.show_amount(0)
	_count()
	_commission()
	if change != 0:
		clatter(_pile.position, -7.0)
	Captions.say(self, words_ + ("" if change == 0 else "  %+d" % change), 4.5)
	if winner == side:
		won += 1
		fact("casino_baccarat")
		Casino.win(self, "baccarat", change)
	phase = Phase.BET
	if _station.in_use():
		Casino.stake(self)
		_offer()


# --- The player

func _sit() -> void:
	set_process(true)
	Casino.stake(self)
	_count()
	if phase == Phase.BET:
		_offer()


func _offer() -> void:
	bet = clampi(bet, Casino.LEAST, maxi(Casino.chips(self), Casino.LEAST))
	Captions.offer(self, ["Player, pays 1 to 1", "Banker, pays 1 to 1 less a twentieth", "Tie, pays 8 to 1"])
	_station.say_hint("Bet %d of %d      [A] [D]  Change      Pick a side to deal" % [bet, Casino.chips(self)])


func _on_pressed(event: InputEvent) -> void:
	if phase != Phase.BET:
		return
	var picked := Captions.picked(event)
	if picked >= 0 and picked < 3:
		back(SIDES[picked])
	elif event.is_action_pressed(&"right") or event.is_action_pressed(&"forward"):
		_change(5)
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"back"):
		_change(-5)


func _change(by: int) -> void:
	bet = clampi(bet + by * (1 if bet < 50 else 5), Casino.LEAST, maxi(Casino.chips(self), Casino.LEAST))
	clatter(_pile.position, -14.0)
	_offer()


## Turns a side's cards from place `first` on. The player does it for the side they back.
func _open(which: String, first: int) -> void:
	var cards: Array = _cards[which]
	for i: int in range(first, cards.size()):
		var card: HotelPlayingCard = cards[i]
		if which == side and _station.in_use():
			phase = Phase.TURN
			_turning = card
			_bend = 0.0
			_station.say_hint("Hold [Space]  Bend the card up")
			await turned
			phase = Phase.BUSY
			_station.say_hint("")
		else:
			card.slide(card.position, true, 0.0, card.rotation.y)
		await pause(0.45)
		var open: Array[int] = []
		open.assign((coup[which] as Array).slice(0, i + 1))
		_score[which].text = str(CasinoPokerBaccarat.points(open))


## Only while the player sits here.
func _process(delta: float) -> void:
	if _turning == null:
		return
	_bend = move_toward(_bend, 1.0 if _station.is_held() else 0.0, delta * (0.75 if _station.is_held() else 2.0))
	# It rises on its long edge, so the pips show from the side first.
	_turning.rotation.z = PI - signf(_turning.position.x) * _bend * PI * 0.72 # The face toward the player.
	_turning.position.y = TOP + 0.003 + absf(sin(_turning.rotation.z)) * HotelPlayingCard.SIZE.x * LARGE * 0.5
	if _bend >= 1.0:
		_finish_card()


func _finish_card() -> void:
	var card := _turning
	_turning = null
	card.rotation.z = wrapf(card.rotation.z, -PI, PI) # On over, not back.
	card.slide(Vector3(card.position.x, TOP + 0.003, card.position.z), true, 0.0, card.rotation.y)
	turned.emit()


# --- What is seen

func _deal(which: String) -> void:
	var cards: Array = _cards[which]
	var place := cards.size()
	var codes: Array = coup[which]
	var card := new_card(codes[place], SHOE, LARGE)
	cards.append(card)
	var middle := -0.3 if which == "player" else 0.3
	var at := Vector3(middle + (place - 0.5) * 0.105, TOP + 0.003, 0.0) if place < 2 else Vector3(middle, TOP + 0.003, 0.125)
	card.slide(at, false, 0.0, 0.0 if place < 2 else PI / 2.0)


func _bet_at(which: String) -> Vector3:
	return {"player": Vector3(-0.32, TOP, 0.36), "banker": Vector3(0.24, TOP, 0.36), "tie": Vector3(-0.04, TOP, 0.36)}[which]


func _felt_words() -> void:
	var gold := Color(0.86, 0.68, 0.36, 0.95)
	for line: Array in [["PLAYER", 0.06, Vector3(-0.3, 0, -0.13), "deco"], ["BANKER", 0.06, Vector3(0.3, 0, -0.13), "deco"],
			["PLAYER", 0.026, Vector3(-0.3, 0, 0.3), "deco"], ["TIE  8 TO 1", 0.026, Vector3(0, 0, 0.3), "deco"], ["BANKER", 0.026, Vector3(0.3, 0, 0.3), "deco"],
			["Banker pays 5% commission", 0.03, Vector3(0, 0, 0.44), "script"]]:
		words(line[0], line[1], line[2] + Vector3.UP * (TOP + 0.002), gold, line[3]).rotation.x = -PI / 2.0
	for each: String in ["player", "banker"]:
		var label := words("", 0.1, Vector3(-0.3 if each == "player" else 0.3, TOP + 0.002, -0.22), Color("ffe2a4"), "sign")
		label.rotation.x = -PI / 2.0
		_score[each] = label
	_tally = words("", 0.026, Vector3(0.68, TOP + 0.002, 0.3), gold, "sign_light")
	_tally.rotation.x = -PI / 2.0
	_commission()


func _commission() -> void:
	_tally.text = "COMMISSION\n%d / 20" % owed


func _count() -> void:
	_pile.show_amount(maxi(Casino.chips(self) - _wager.amount, 0))


## The dealing shoe, open at the front, with the edge of the next card showing.
func _make_shoe() -> void:
	var made := pivot(Vector3(1.08, TOP, -0.36))
	made.rotation.y = atan2(-1.0, 0.6)
	for x: float in [-0.055, 0.055]:
		box(Vector3(0.012, 0.11, 0.3), Vector3(x, 0.055, -0.08), "#6e1f1a r0.25", made)
	box(Vector3(0.1, 0.012, 0.3), Vector3(0, 0.006, -0.08), "#6e1f1a r0.25", made)
	box(Vector3(0.1, 0.085, 0.22), Vector3(0, 0.055, -0.09), "#f1ead8 r0.8", made).rotation.x = 0.2
	box(Vector3(0.122, 0.05, 0.012), Vector3(0, 0.025, 0.072), "pent_brass", made)
	for i: int in 2:
		ball(0.008, Vector3(-0.055 + i * 0.11, 0.113, 0.06), "pent_brass", made)
	rounded(Vector3(0.14, 0.02, 0.17), 0.008, TRAY - Vector3.UP * 0.01, "walnut")


## The score of the shoe, down each column from the left, on a stand at the table's far side.
func _bead_board() -> void:
	var made := pivot(Vector3(-0.35, TOP, -0.52))
	made.rotation.x = -0.25
	rounded(Vector3(0.46, 0.3, 0.018), 0.008, Vector3(0, 0.17, 0), "#c79a5a r0.6", made)
	box(Vector3(0.42, 0.24, 0.004), Vector3(0, 0.155, 0.01), "#ecdcb6 r0.7", made)
	words("THE SHOE", 0.022, Vector3(0, 0.298, 0.0125), Color("7c1e26"), "deco", made)
	_beads = MultiMeshInstance3D.new()
	var bead := SphereMesh.new()
	bead.radius = 0.0155
	bead.height = 0.014
	bead.radial_segments = 12
	bead.rings = 5
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.3
	bead.material = paint
	_beads.multimesh = MultiMesh.new()
	_beads.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_beads.multimesh.use_colors = true
	_beads.multimesh.mesh = bead
	_beads.multimesh.instance_count = BEADS
	made.add_child(_beads)


func _show_beads() -> void:
	_beads.multimesh.visible_instance_count = results.size()
	for i: int in results.size():
		_beads.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.182 + (i / 6) * 0.052, 0.255 - (i % 6) * 0.039, 0.0125)))
		_beads.multimesh.set_instance_color(i, COLORS[results[i]])
