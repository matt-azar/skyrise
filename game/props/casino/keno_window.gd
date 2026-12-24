class_name CasinoKenoWindow
extends Prop
## The betting windows. Nobody is behind the grille, but a ticket slides out when chips go in,
## and winning tickets are paid at the last window.

const BETS: Array[int] = [5, 10, 25, 50]
const SLOT := Vector3(-0.0, 1.12, 0.62)

var track := 0
var horse := 0
var bet := 1

var _station: PropStation
var _slip: MeshInstance3D
var _art: Slip
var _paid: HotelChipStack


func _ready() -> void:
	_art = Slip.new()
	_art.window = self
	_slip = CasinoKenoKit.canvas(self, _art, Vector2i(640, 360), Vector2(0.5, 0.28), 0.3)
	_slip.position = Vector3(0, 1.62, 0.375)
	_station = station("Buy a race ticket", "[W] [S]  Horse      [A] [D]  Track      [1]  Bet      [Space]  Buy", Vector3(0.7, 0.7, 0.2), Vector3(0, 1.4, 0.6), Vector3(0, 1.62, 1.35), Vector3(0, 1.42, 0.3))
	_station.field_of_view = 50.0
	_station.began.connect(_sit)
	_station.finished.connect(func() -> void: Captions.offer(self, []))
	_station.pressed.connect(_on_pressed)
	handle("Cash your tickets", Vector3(0.7, 0.7, 0.2), Vector3(1.4, 1.4, 0.6), _cash)
	handle("Ask about the rules", Vector3(0.7, 0.7, 0.2), Vector3(-1.4, 1.4, 0.6), func(_player: Player) -> void:
		sound("desk_bell", Vector3(-1.4, 1.1, 0.6), -8.0)
		Captions.say(self, "A card in the window: \"To win only. The odds on your ticket are the odds you get. No credit, no clocks, no hard feelings.\"", 6.0))
	_paid = HotelChipStack.new()
	_paid.position = Vector3(1.35, 1.085, 0.58)
	add_child(_paid)
	FloorManager.when_complete(_join)


func _join() -> void:
	var wire := CasinoKenoWire.find(self)
	if wire != null:
		wire.posted.connect(func(_track: int) -> void: _show())
		_show()


func _show() -> void:
	CasinoKenoKit.redraw(_slip)
	if _station.in_use():
		Captions.offer(self, ["Bet %d instead of %d" % [BETS[(bet + 1) % BETS.size()], BETS[bet]]])


func _sit() -> void:
	Casino.stake(self)
	_show()


func _on_pressed(event: InputEvent) -> void:
	var down := int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward"))
	var across := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if down != 0:
		horse = posmod(horse + down, CasinoKenoWire.HORSES)
		sound("click", SLOT, -20.0)
		_show()
	elif across != 0:
		track = posmod(track + across, CasinoKenoWire.TRACKS.size())
		sound("click", SLOT, -20.0, 0.8)
		_show()
	elif Captions.picked(event) == 0:
		bet = (bet + 1) % BETS.size()
		sound("hotel_chips", SLOT, -14.0)
		_show()
	elif event.is_action_pressed(&"fire"):
		buy()


func buy() -> bool:
	var wire := CasinoKenoWire.find(self)
	if wire == null:
		return false
	if not wire.is_open(track):
		Captions.say(self, "%s is between races. The next card goes up in a moment." % CasinoKenoWire.TRACKS[track].capitalize(), 3.0)
		return false
	var ticket := wire.sell(track, horse, BETS[bet])
	if ticket.is_empty():
		Captions.say(self, "That is more than your chips can cover.", 2.5)
		return false
	sound("hotel_chips", SLOT, -8.0)
	sound("casino_keno_print", SLOT, -4.0)
	var by := _station.player
	Captions.say(self, "%d on %s to win at %s. The wire will have it in a moment." % [BETS[bet], ticket.name, CasinoKenoRace.written(wire.price(track, horse))], 4.0)
	if by != null:
		_station.leave()
		Hands.of(by).take(paper(ticket))
	return true


static func paper(ticket: Dictionary) -> Held:
	var held := Held.new(&"casino_keno_tote", "Race ticket", Vector3(0.06, 0.005, 0.1))
	held.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0.2, 0)), Vector3(0.13, -0.12, -0.32))
	held.mass = 0.01
	held.verb = "Read"
	held.data = {"text": "%s, race %d. %d to win on %d %s at %s." % [CasinoKenoWire.TRACKS[int(ticket.track)].capitalize(), int(ticket.race), int(ticket.bet), int(ticket.horse) + 1, ticket.name, CasinoKenoRace.written(Vector2i(int(ticket.price[0]), int(ticket.price[1])))]}
	var card := MeshInstance3D.new()
	card.mesh = Blocks.box_mesh(Vector3(0.06, 0.001, 0.1), ["#e9b9a0 r0.8", "#b7d8c8 r0.8", "#ecd793 r0.8"][int(ticket.track)])
	card.position.y = 0.001
	held.add_child(card)
	for line: Array in [["COMET RACE BOOK", 0.0055, -0.04], [CasinoKenoWire.TRACKS[int(ticket.track)], 0.0065, -0.026], ["%d TO WIN" % int(ticket.bet), 0.0085, -0.004], [str(int(ticket.horse) + 1), 0.026, 0.02]]:
		var label := Label3D.new()
		label.text = line[0]
		label.font = Lettering.font("typed")
		label.font_size = 48
		label.pixel_size = float(line[1]) / 48.0
		label.modulate = Color("2a2320")
		label.outline_size = 0
		label.rotation.x = -PI / 2.0
		label.position = Vector3(0, 0.002, line[2])
		held.add_child(label)
	held.on_use = func(player: Player) -> void: Captions.say(player, held.data.text, 4.0)
	return held


func _cash(player: Player) -> void:
	var wire := CasinoKenoWire.find(self)
	if wire == null:
		return
	var open := wire.tickets.filter(func(ticket: Dictionary) -> bool: return ticket.state == "open").size()
	var made := wire.cash()
	if made[0] > 0:
		_paid.show_amount(mini(made[0], 900))
		get_tree().create_timer(6.0, false).timeout.connect(func() -> void: _paid.show_amount(0))
		sound("hotel_chips", _paid.position, -2.0)
		sound("casino_keno_stamp", _paid.position, -6.0)
		Captions.say(self, "Paid: %d chips." % made[0], 3.5)
		if Hands.has(self, "casino_keno_tote"):
			Hands.of(player).discard()
	elif made[1] > 0:
		Captions.say(self, "No winner there. The spike is for those.", 3.5)
	elif open > 0:
		Captions.say(self, "Your race isn't in yet. Watch the ticker.", 3.0)
	else:
		Captions.say(self, "This window pays. The middle one sells.", 3.0)


class Slip extends Control:
	var window: CasinoKenoWindow

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("efe4c6"))
		draw_rect(Rect2(10, 10, size.x - 20, size.y - 20), CasinoKenoKit.RED, false, 3.0)
		var wire := CasinoKenoWire.find(window)
		if wire == null:
			return
		CasinoKenoKit.write(self, "%s,  RACE %d" % [CasinoKenoWire.TRACKS[window.track], int(wire.cards[window.track].number)], Vector2(320, 40), 34, "sign", CasinoKenoKit.RED, 580)
		for i: int in CasinoKenoWire.HORSES:
			var y := 86.0 + i * 38.0
			if i == window.horse:
				draw_rect(Rect2(20, y - 18, 600, 36), Color(0.85, 0.6, 0.15, 0.5))
			CasinoKenoKit.write(self, "%d   %s" % [i + 1, wire.horse_name(window.track, i)], Vector2(36, y), 28, "typed", CasinoKenoKit.INK, 440, false)
			CasinoKenoKit.write(self, CasinoKenoRace.written(wire.price(window.track, i)), Vector2(550, y), 30, "typed", CasinoKenoKit.INK)
		CasinoKenoKit.write(self, ("%d CHIPS TO WIN" % BETS[window.bet]) if wire.is_open(window.track) else "BETWEEN RACES", Vector2(320, 324), 32, "sign", CasinoKenoKit.RED)
