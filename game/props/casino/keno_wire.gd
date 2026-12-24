class_name CasinoKenoWire
extends Prop
## The wall of chalkboards: three tracks that send their races in by telegraph. It keeps the
## cards, the odds and the tickets that were sold on them. A race with a ticket on it is run
## soon after the ticket is sold, and the ticker beside the desks types how it went.

signal typed(line: String)
signal posted(track: int)

const GROUP := &"casino_keno_wire"
const TRACKS: Array[String] = ["GILA DOWNS", "THREE PALMS", "SALT FLATS"]
const HORSES := 6
const FIRST: Array[String] = ["Quiet", "Brass", "Desert", "Lucky", "Paper", "Midnight", "Second", "Copper", "Honest", "Borrowed", "Velvet", "Sudden", "Cold", "Little", "Final", "Rented"]
const LAST: Array[String] = ["Money", "Button", "Rose", "Abacus", "Tiger", "Whistle", "Verdict", "Kettle", "Engine", "Opinion", "Sparrow", "Handshake", "Thunder", "Notice", "Alibi", "Trumpet"]
const BOARD := Vector2(3.05, 2.0)
const PIXELS := Vector2i(1098, 720)
const WAIT := 6.0
const RUN := 7.0

var cards: Array[Dictionary] = [] # number, names, class, today, remark, form, odds, result
var tickets: Array[Dictionary] = [] # track, race, horse, bet, price, name, state ("open", "won", "lost")
var tape: Array[String] = []

var _boards: Array[MeshInstance3D] = []
var _clocks: Array[float] = [] # Seconds until each track's next step.
var _running: Array[bool] = [false, false, false]
var _beat: Timer
var _next_quiet := 1


func _ready() -> void:
	add_to_group(GROUP)
	for track: int in TRACKS.size():
		cards.append(_new_card(3 + track * 2))
		_clocks.append(INF)
		var art := Chalk.new()
		art.wire = self
		art.track = track
		var board := CasinoKenoKit.canvas(self, art, PIXELS, BOARD, 0.32)
		board.position = Vector3((track - 1) * 3.2, 1.95, 0.075)
		_boards.append(board)
	_beat = Timer.new()
	_beat.wait_time = 1.0
	_beat.timeout.connect(_tick)
	add_child(_beat)
	_beat.start()
	handle("Take a piece of chalk", Vector3(0.3, 0.12, 0.16), Vector3(1.6, 0.93, 0.16), _take_chalk)
	remember()


static func find(near: Node) -> CasinoKenoWire:
	return near.get_tree().get_first_node_in_group(GROUP) as CasinoKenoWire if near.is_inside_tree() else null


func capture() -> Dictionary:
	return {"cards": cards, "tickets": tickets, "tape": tape}


func restore(state: Dictionary) -> void:
	if (state.get("cards", []) as Array).size() == TRACKS.size():
		cards.assign((state.cards as Array).duplicate(true))
	tickets.assign((state.get("tickets", []) as Array).duplicate(true))
	tape.assign(state.get("tape", []))
	for track: int in TRACKS.size():
		_running[track] = false
		_clocks[track] = WAIT if _is_backed(track) else INF
		CasinoKenoKit.redraw(_boards[track])


func price(track: int, horse: int) -> Vector2i:
	var odds: Array = cards[track].odds[horse]
	return Vector2i(int(odds[0]), int(odds[1]))


func horse_name(track: int, horse: int) -> String:
	return String(cards[track].names[horse])


## True while bets can be made on a track's next race.
func is_open(track: int) -> bool:
	return not _running[track] and (cards[track].result as Array).is_empty()


## Sells a ticket to win. The chips are paid now, as at any window.
func sell(track: int, horse: int, bet: int) -> Dictionary:
	if not is_open(track) or bet > Casino.chips(self) or bet <= 0:
		return {}
	var odds := price(track, horse)
	var ticket := {"track": track, "race": int(cards[track].number), "horse": horse, "bet": bet, "price": [odds.x, odds.y], "name": horse_name(track, horse), "state": "open"}
	tickets.append(ticket)
	Casino.pay(self, -bet)
	_clocks[track] = WAIT
	return ticket


## Pays every winning ticket and forgets the rest that are run. Returns the chips paid, and how many had lost.
func cash() -> Array[int]:
	var paid := 0
	var gained := 0
	var lost := 0
	for ticket: Dictionary in tickets.duplicate():
		if ticket.state == "won":
			var gain := CasinoKenoRace.winnings(int(ticket.bet), Vector2i(int(ticket.price[0]), int(ticket.price[1])))
			paid += int(ticket.bet) + gain
			gained += gain
			tickets.erase(ticket)
		elif ticket.state == "lost":
			lost += 1
			tickets.erase(ticket)
	if paid > 0:
		Casino.pay(self, paid)
		Casino.win(self, "races", gained)
	return [paid, lost]


func _is_backed(track: int) -> bool:
	return tickets.any(func(ticket: Dictionary) -> bool: return int(ticket.track) == track and ticket.state == "open")


func _tick() -> void:
	if not CasinoKenoKit.is_near(self, 20.0):
		return
	var idle := true
	for track: int in TRACKS.size():
		if _clocks[track] == INF:
			continue
		idle = false
		_clocks[track] -= 1.0
		if _clocks[track] > 0.0:
			continue
		if not (cards[track].result as Array).is_empty():
			_clocks[track] = INF
			cards[track] = _new_card(int(cards[track].number) % 9 + 1)
			_chalk(track)
		elif _running[track]:
			_running[track] = false
			_result(track)
			_clocks[track] = 24.0
		else:
			_running[track] = true
			_clocks[track] = RUN
			_type("%s RACE %d THEY'RE OFF" % [TRACKS[track], int(cards[track].number)])
			_chalk(track)
	if idle and randf() < 0.05: # Somewhere a race is run whether anybody bets or not.
		_next_quiet = (_next_quiet + 1) % TRACKS.size()
		_clocks[_next_quiet] = 2.0


func _result(track: int) -> void:
	var card := cards[track]
	var weights: Array[float] = []
	for i: int in HORSES:
		weights.append(exp(float(card["class"][i]) + int(card.today[i]) * CasinoKenoRace.TODAY))
	var order := CasinoKenoRace.order(CasinoKenoRace.run(weights))
	card.result = order.slice(0, 3)
	for ticket: Dictionary in tickets:
		if int(ticket.track) == track and ticket.state == "open":
			ticket.state = "won" if int(ticket.horse) == order[0] else "lost"
	_type("%s RACE %d OFFICIAL  1ST %d %s  2ND %d  3RD %d  PAYS %s" % [TRACKS[track], int(card.number), order[0] + 1, String(card.names[order[0]]).to_upper(), order[1] + 1, order[2] + 1, CasinoKenoRace.written(price(track, order[0]))])
	_chalk(track)
	for ticket: Dictionary in tickets:
		if int(ticket.track) == track and int(ticket.race) == int(card.number) and ticket.state != "open":
			if CasinoKenoKit.is_near(self, 20.0):
				Captions.say(self, "Off the wire from %s: %s wins.%s" % [TRACKS[track].capitalize(), card.names[order[0]], " Your ticket is good. Cash it at the window." if ticket.state == "won" else " Your ticket had %s." % ticket.name], 6.0)
			break
	posted.emit(track)


func _type(line: String) -> void:
	tape.append(line)
	if tape.size() > 8:
		tape.pop_front()
	typed.emit(line)


func _chalk(track: int) -> void:
	sound("bowling_chalk", _boards[track].position, -6.0, randf_range(0.9, 1.1))
	CasinoKenoKit.redraw(_boards[track])


func _new_card(number: int) -> Dictionary:
	var used: Array[String] = []
	for card: Dictionary in cards:
		used.append_array(card.names)
	var names: Array[String] = []
	while names.size() < HORSES:
		var made: String = FIRST.pick_random() + " " + LAST.pick_random()
		if not used.has(made) and not names.any(func(other: String) -> bool: return other.get_slice(" ", 0) == made.get_slice(" ", 0) or other.get_slice(" ", 1) == made.get_slice(" ", 1)):
			names.append(made)
	var ranks: Array[float] = [0.9, 0.5, 0.15, -0.1, -0.5, -1.0]
	ranks.shuffle()
	var weights: Array[float] = []
	var today: Array[int] = []
	var remarks: Array[String] = []
	var forms: Array[String] = []
	for i: int in HORSES:
		weights.append(exp(ranks[i]))
		today.append(CasinoKenoRace.feeling())
		remarks.append(CasinoKenoRace.remark(today[i], randi() % 5).replace("Pulling at the chain. ", "Pulls hard. ").replace("Stiff behind. Needs oil.", "Stiff behind."))
	var past: Array[Array] = []
	for i: int in 4:
		past.append(CasinoKenoRace.order(CasinoKenoRace.run(weights)))
	for i: int in HORSES:
		forms.append(" ".join(past.map(func(order: Array) -> String: return str(order.find(i) + 1))))
	var odds: Array = (CasinoKenoRace.chances(weights)[0] as Array).map(func(chance: float) -> Array: return [CasinoKenoRace.odds(chance).x, CasinoKenoRace.odds(chance).y])
	return {"number": number, "names": names, "class": ranks, "today": today, "remark": remarks, "form": forms, "odds": odds, "result": []}


## The racing form: what the three tracks run next, with a line on every horse.
func write_form() -> Dictionary:
	var pages: Array = []
	for track: int in TRACKS.size():
		var card := cards[track]
		var blocks: Array = [{"title": "The Comet Form", "center": true, "points": 50}, {"small": "%s, race %d. Six furlongs." % [TRACKS[track].capitalize(), int(card.number)], "center": true, "points": 26}, {"line": true}]
		for i: int in HORSES:
			var odds := price(track, i)
			blocks.append({"text": "%d  %s   %s   last: %s" % [i + 1, card.names[i], CasinoKenoRace.written(odds), card.form[i]], "points": 27})
			blocks.append({"small": "      " + String(card.remark[i])})
		blocks.append({"line": true})
		blocks.append({"small": "Our man at the rail sees them each morning. The bookmaker sleeps late."})
		pages.append(blocks)
	return {"name": "the racing form", "style": "newspaper", "size": [0.25, 0.33], "pages": pages}


func _take_chalk(player: Player) -> void:
	var held := Held.new(&"casino_keno_chalk", "Chalk", Vector3(0.02, 0.02, 0.08))
	held.verb = "Scratch a horse"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.6, 0.3, 0)), Vector3(0.18, -0.18, -0.4))
	var stick := MeshInstance3D.new()
	stick.mesh = Shapes.tube(PackedVector3Array([Vector3(0, 0.008, -0.035), Vector3(0, 0.008, 0.035)]), 0.006, Blocks.material("#f4f0e6 r0.9"), 8)
	held.add_child(stick)
	held.on_use = func(by: Player) -> void:
		var at := to_local(by.global_position)
		var track := clampi(roundi(at.x / 3.2) + 1, 0, 2)
		if at.z > 3.0 or absf(at.x) > 5.0:
			Captions.say(by, "Stand at the board to write on it.", 2.5)
		elif not is_open(track) or _is_backed(track):
			Captions.say(by, "The board is spoken for until this race is in.", 3.0)
		else: # Rubs the card out and has another sent.
			_running[track] = false
			_clocks[track] = INF
			cards[track] = _new_card(int(cards[track].number) % 9 + 1)
			_chalk(track)
			Captions.say(by, "Scratched. The wire sends another race for %s." % TRACKS[track].capitalize(), 3.5)
	Hands.of(player).take(held)


class Chalk extends Control:
	const DUST := Color(0.93, 0.92, 0.86, 0.95)

	var wire: CasinoKenoWire
	var track := 0

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("1d2c28"))
		var luck := RandomNumberGenerator.new()
		luck.seed = track * 7 + 3
		for i: int in 26: # Where it was rubbed out before.
			var from := Vector2(luck.randf_range(0, size.x), luck.randf_range(0, size.y))
			draw_line(from, from + Vector2(luck.randf_range(60, 260), luck.randf_range(-40, 40)), Color(0.8, 0.85, 0.8, luck.randf_range(0.015, 0.05)), luck.randf_range(20, 60))
		var card := wire.cards[track]
		CasinoKenoKit.write(self, TRACKS[track], Vector2(size.x / 2.0, 48), 66, "hand", Color(0.98, 0.83, 0.45))
		CasinoKenoKit.write(self, "Race %d" % int(card.number), Vector2(34, 118), 48, "hand", DUST, 0.0, false)
		var state := "They're off" if wire._running[track] else "Official" if not (card.result as Array).is_empty() else "Bets open"
		CasinoKenoKit.write(self, state, Vector2(size.x - 150, 118), 48, "hand", Color(0.55, 0.9, 0.85) if state != "They're off" else Color(1.0, 0.6, 0.5))
		draw_line(Vector2(28, 152), Vector2(size.x - 28, 155), DUST, 3.0)
		for i: int in HORSES:
			var y := 198.0 + i * 84.0
			var odds: Array = card.odds[i]
			CasinoKenoKit.write(self, str(i + 1), Vector2(60, y), 60, "hand", DUST)
			CasinoKenoKit.write(self, String(card.names[i]), Vector2(116, y), 60, "hand", DUST, 560.0, false)
			CasinoKenoKit.write(self, CasinoKenoRace.written(Vector2i(int(odds[0]), int(odds[1]))), Vector2(790, y), 60, "hand", Color(0.98, 0.83, 0.45))
			var place := (card.result as Array).map(func(horse: Variant) -> int: return int(horse)).find(i)
			if place >= 0:
				CasinoKenoKit.write(self, ["1st", "2nd", "3rd"][place], Vector2(980, y), 62, "hand", Color(0.55, 0.9, 0.85))
				if place == 0:
					var ring := PackedVector2Array()
					for j: int in 27:
						ring.append(Vector2(980, y) + Vector2(cos(j * 0.25) * (72 + j * 0.3), sin(j * 0.25) * 38))
					draw_polyline(ring, Color(1.0, 0.6, 0.5), 5.0, true)
