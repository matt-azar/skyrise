class_name CasinoPokerIvy
extends Node3D
## The reserved seat at the feature table: a card, one chip and two cards. The seat is dealt
## into every hand and folded. Its cards never beat the best hand shown.

var codes: Array[int] = [] ## The seat's cards, once the hand is over.
var looks := 0

var _table: Prop
var _cards: Array[HotelPlayingCard] = []
var _look: Interactable
var _line := ""


func set_up(table: Prop) -> void:
	_table = table
	var plate := table.pivot(Vector3(0, 0.012, 0.035), self)
	plate.rotation.x = -0.35
	table.rounded(Vector3(0.24, 0.1, 0.008), 0.003, Vector3(0, 0.05, 0), "pent_brass", plate)
	table.box(Vector3(0.228, 0.088, 0.002), Vector3(0, 0.05, 0.004), "#1e6b46 r0.5", plate)
	table.words("RESERVED", 0.034, Vector3(0, 0.05, 0.0056), Color("ffe2a4"), "deco", plate)
	var chip := HotelChipStack.new()
	chip.position = Vector3(0.15, 0, 0.17)
	add_child(chip)
	chip.show_amount(1)
	_look = table.handle("Turn over the cards", Vector3(0.24, 0.05, 0.16), Vector3(0, 0.02, 0.21), func(_player: Player) -> void: look(), self)
	_look.enabled = false


## Two cards come here like to every other seat.
func deal(from: Vector3) -> void:
	_look.enabled = false
	codes.clear()
	for card: HotelPlayingCard in _cards:
		card.slide(to_local(_table.to_global(from)), false, 0.0, 0.0, true)
		get_tree().create_timer(0.55, false).timeout.connect(card.queue_free)
	_cards.clear()
	for i: int in 2:
		var card := HotelPlayingCard.make(0)
		card.position = to_local(_table.to_global(from + Vector3.UP * 0.04))
		add_child(card)
		card.slide(_at(i), false, 0.35 + i * 0.6, PI)
		_cards.append(card)


## Finds two cards nobody was dealt that lose to the best hand, or the weakest there are.
func think(game: CasinoPokerGame) -> void:
	var best := 0
	for seat: int in game.seats():
		if game.live[seat]:
			best = maxi(best, game.worth(seat))
	var found: Array[int] = []
	var least := 1 << 30
	for i: int in game.deck.size():
		for j: int in i:
			var pair: Array[int] = [game.deck[i], game.deck[j]]
			var worth := CasinoPokerHand.score(pair + game.board)
			if worth < least:
				found = pair
				least = worth
			if worth < best: # The first that loses will do, so that they are ordinary cards.
				break
		if least < best:
			break
	codes = found
	_line = "The %s and the %s." % [HotelPlayingCard.title(codes[0]), HotelPlayingCard.title(codes[1])]
	for i: int in _cards.size(): # The cards were always these.
		var card := HotelPlayingCard.make(codes[i])
		card.position = _at(i)
		card.rotation.y = PI
		add_child(card)
		_cards[i].queue_free()
		_cards[i] = card
	_look.enabled = true


func look() -> void:
	if codes.is_empty():
		return
	_look.enabled = false
	looks += 1
	for i: int in 2:
		_cards[i].slide(_at(i) + Vector3((i - 0.5) * 0.03, 0, 0), true, i * 0.3, 0.0)
	Captions.say(self, _line, 4.0)


func _at(i: int) -> Vector3:
	return Vector3((i - 0.5) * 0.05, 0.002 + i * 0.001, 0.21)
