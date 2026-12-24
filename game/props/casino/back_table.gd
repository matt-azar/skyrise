class_name CasinoBackTable
extends Prop
## The rehearsal table, which the Eye watches through glass number 1. Three seats, coral,
## gold and teal, play cards or dice by themselves, and in most cases one of them cheats:
##
##   daub   blue smudges on the backs of their cards once they have looked at them
##   late   two more chips on their bet after the cards are up or the dice lie still
##   palm   a chip from somebody else's bet ends up in their own row
##   load   one of their two dice always comes up six
##   clean  nobody does anything
##
## A case plays over and over until it is called. All of it runs on one clock in _process,
## and only while somebody watches.

signal round_begun

const TRICKS: Array[String] = ["daub", "late", "palm", "load", "clean"]
const SEATS: Array[float] = [-0.56, 0.0, 0.56]
const NAMES: Array[String] = ["coral", "gold", "teal"]
const PAINT: Array[Color] = [Color("c8452f"), Color("d9a13a"), Color("2fa39b")]
const TOP := 0.8035
const ROW := 0.535 # Each seat's own chips
const BET := 0.4
const PAID := 0.35
const CARDS := 0.215
const OWN := 8 # Chips in a row at first
const EACH := 14 # Chips of each color, the rest of them in the house's tray
const DIE := 0.034
const SHOE := Vector3(0.72, TOP + 0.05, -0.34)
const GONE := Vector3(-0.8, TOP + 0.004, -0.36)
## What each cheat leaves on the table, as in the photo file, and what two honest players leave.
const LEFT: Dictionary[String, String] = {"daub": "tin", "late": "glove", "palm": "peanuts", "load": "foot"}
const HONEST: Array[String] = ["cigar", "yarn"]

var game := "cards"
var trick := "clean"
var seat := 0
var things: Array[String] = ["", "", ""]
var is_playing := false

var _clock := 0.0
var _events: Array[Array] = [] # Time and what happens then, in order.
var _once := false
var _chips: MultiMeshInstance3D
var _places: Array[Vector3] = []
var _moves: Dictionary[int, Array] = {} # Chip: from, to, start, seconds
var _cards: Array[Array] = [[], [], [], []] # The seats' and the house's
var _dice: Array[MeshInstance3D] = []
var _throws: Dictionary[int, Dictionary] = {}
var _faces: Array[int] = [1, 1, 1, 1, 1, 1]
var _six: Array[bool] = [false, false, false] # Whether a seat's last throw had one.
var _bets: Array[int] = [0, 0, 0]
var _things: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _mark: MeshInstance3D
var _deck: Array[String] = []
var _used: Dictionary[int, bool] = {}
var _smudge: Mesh


func _ready() -> void:
	var stack := HotelChipStack.new() # For its chip.
	_chips = MultiMeshInstance3D.new()
	_chips.multimesh = MultiMesh.new()
	_chips.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_chips.multimesh.use_colors = true
	_chips.multimesh.mesh = stack.multimesh.mesh
	_chips.multimesh.instance_count = EACH * 3
	_chips.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	stack.free()
	add_child(_chips)
	for i: int in EACH * 3:
		_places.append(Vector3.ZERO)
		_put(i, _home(i))
		_chips.multimesh.set_instance_color(i, PAINT[i / EACH])
	for i: int in 6:
		var die := part(_die_mesh(i / 2), _die_rest(i))
		die.hide()
		_dice.append(die)
	for i: int in 3:
		_things.append(part(null, Vector3(SEATS[i] + 0.235, TOP, 0.45)))
	var smudge := CylinderMesh.new()
	smudge.top_radius = 0.0085
	smudge.bottom_radius = 0.0085
	smudge.height = 0.0002
	smudge.radial_segments = 9
	smudge.rings = 0
	smudge.material = Blocks.material("#2a6fc0 r0.8 g0.15")
	_smudge = smudge
	var art := BowlingAssembly.new() # The house's tray and lines on the felt, and a plate of buttons
	art.box(Vector3(0.74, 0.006, 0.17), Vector3(0, TOP, -0.43), "#2a1a12 r0.4")
	for i: int in 3:
		art.box(Vector3(0.5, 0.0008, 0.004), Vector3(SEATS[i], TOP - 0.0008, 0.305), "#d9c48a r0.9")
		art.text(["1", "2", "3"][i], 0.05, Vector3(SEATS[i] - 0.17, TOP - 0.0004, CARDS), "#d9c48a r0.9", "deco", Vector3(-90, 0, 0))
	art.text("REHEARSAL", 0.05, Vector3(0, TOP - 0.0004, 0.045), "#d9c48a r0.9", "deco", Vector3(-90, 0, 0))
	art.rounded(Vector3(0.1, 0.008, 0.36), 0.003, Vector3(1.0, TOP + 0.002, -0.06), "#d9a441 r0.35 m0.6")
	for i: int in 4:
		art.cylinder(0.014, 0.012, Vector3(1.0, TOP + 0.01, -0.195 + i * 0.09), ["#3a6fb8 r0.4", "#c8452f r0.4", "#2fa39b r0.4", "#ecdcb6 r0.4"][i], Vector3.ZERO, 12)
		art.text(["MARKED", "LATE", "PALMED", "LOADED"][i], 0.014, Vector3(1.0, TOP + 0.0065, -0.17 + i * 0.09), "#2a211a r0.6", "sign", Vector3(-90, 0, 0))
	part(art.build(), Vector3.ZERO)
	for i: int in 4:
		handle(["Show a marked card", "Show a late bet", "Show a palmed chip", "Show a loaded die"][i], Vector3(0.1, 0.06, 0.085), Vector3(1.0, TOP + 0.02, -0.19 + i * 0.09), func(_player: Player) -> void: show_how(TRICKS[i]))
	_light = lamp(Vector3(0, 2.0, 0.15), Color("ffe6bf"), 1.5, 2.4)
	_light.hide()
	_mark = box(Vector3(0.5, 0.002, 0.012), Vector3(0, TOP, 0.567), "#fff0c0 g2")
	_mark.hide()
	set_process(false)


## Deals out a new case, never the same trick twice running, and starts it.
func new_case() -> void:
	if _deck.is_empty():
		_deck.assign(TRICKS)
		_deck.shuffle()
		if _deck.back() in ["clean", trick]:
			_deck.push_front(_deck.pop_back())
		if _deck.back() in ["clean", trick]:
			_deck.push_front(_deck.pop_back())
	var next: String = _deck.pop_back()
	set_case(next, randi_range(0, 2), "cards" if next == "daub" else "dice" if next == "load" else ["cards", "dice"].pick_random())
	play()


func set_case(new_trick: String, new_seat: int, new_game: String) -> void:
	trick = new_trick
	seat = new_seat
	game = new_game
	var honest := HONEST.duplicate()
	honest.shuffle()
	# Half the time somebody from the file is having an honest night.
	var others: Array[String] = []
	for one: String in LEFT:
		if one != trick:
			others.append(LEFT[one])
	if randf() < 0.5:
		honest[0] = others.pick_random()
	var extra: String = others.filter(func(one: String) -> bool: return not one in honest).pick_random()
	for i: int in 3:
		if i == seat:
			things[i] = LEFT.get(trick, extra)
		else:
			things[i] = honest.pop_back()
		_things[i].mesh = _thing(things[i])


## Which way a call is right or wrong: "right", "seat", "trick", "missed" or "honest".
func judge(called_seat: int, called: String) -> String:
	if trick == "clean":
		return "right" if called == "clean" else "honest"
	if called == "clean":
		return "missed"
	if called_seat != seat:
		return "seat"
	return "right" if called == trick else "trick"


func play(once := false) -> void:
	stop()
	is_playing = true
	_once = once
	_light.show()
	_six.fill(false)
	_begin_round()
	set_process(true)


func stop() -> void:
	is_playing = false
	set_process(false)
	_events.clear()
	_moves.clear()
	_throws.clear()
	for i: int in _places.size():
		_put(i, _home(i))
	for hand: Array in _cards:
		for card: HotelPlayingCard in hand:
			card.queue_free()
		hand.clear()
	for i: int in 6:
		_dice[i].hide()
	_light.hide()
	mark(-1)


## Plays one round of a trick for somebody standing at the table.
func show_how(what: String) -> void:
	set_case(what, 1, "dice" if what == "load" else "cards")
	play(true)
	Captions.say(self, {"daub": "The gold seat. Watch the corners of the backs after they are looked at.", "late": "The gold seat. Count the bet, then count it again when the cards are up.",
			"palm": "The gold seat. Watch the neighbors' bets while the cards lie still.", "load": "The gold seat. One of those dice has made up its mind."}[what], 8.0)


## Lights the edge of a seat, or none for -1.
func mark(which: int) -> void:
	_mark.visible = which >= 0
	if which >= 0:
		_mark.position.x = SEATS[which]


## The seat nearest a point in the world.
func seat_at(point: Vector3) -> int:
	var x := to_local(point).x
	return 0 if x < -0.28 else 2 if x > 0.28 else 1


func _process(delta: float) -> void:
	_clock += delta
	while not _events.is_empty() and float(_events[0][0]) <= _clock:
		var event: Array = _events.pop_front()
		(event[1] as Callable).call()
		if not is_playing:
			return
	for i: int in _moves.keys():
		var move: Array = _moves[i]
		var u := clampf((_clock - float(move[2])) / float(move[3]), 0.0, 1.0)
		_put(i, (move[0] as Vector3).lerp(move[1], smoothstep(0.0, 1.0, u)) + Vector3.UP * sin(u * PI) * 0.006)
		if u >= 1.0:
			_moves.erase(i)
	for i: int in _throws.keys():
		_roll(i)


func _at(time: float, action: Callable) -> void:
	_events.append([time, action])


func _begin_round() -> void:
	_clock = 0.0
	_events.clear()
	round_begun.emit()
	for i: int in 3:
		_bets[i] = 3 if trick == "palm" else randi_range(2, 3)
		for j: int in _bets[i]:
			_at(0.2 + i * 0.3 + j * 0.08, _slide.bind(_chip(i, OWN - 1 - j), Vector3(SEATS[i] - 0.05 + j * 0.05, TOP, BET), 0.3))
	if game == "cards":
		_plan_cards()
	else:
		_plan_dice()
	_events.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))


func _plan_cards() -> void:
	_used.clear()
	var house := randi_range(17, 18)
	var wins: Array[bool] = []
	var hands: Array[Array] = []
	for i: int in 3:
		wins.append(randf() < 0.5 or (i == seat and trick == "late"))
		hands.append(_hand(randi_range(house + 1, 20) if wins[i] else randi_range(13, 16)))
	hands.append(_hand(house))
	for k: int in 2:
		for i: int in 4:
			_at(1.5 + (k * 4 + i) * 0.2, _deal.bind(i, k, hands[i][k]))
	for i: int in 3: # Everybody has a look at their own.
		_at(3.9 + i * 0.5, _peek.bind(i))
	if trick == "palm":
		_at(7.0, _palm)
	_at(8.6, func() -> void:
		for i: int in 4:
			for k: int in _cards[i].size():
				(_cards[i][k] as HotelPlayingCard).slide(_card_at(i, k), true, 0.0, 0.0, k > 0))
	if trick == "late":
		_at(10.2, _add_late)
	for i: int in 3:
		_at(12.4 + i * 0.35, _settle.bind(i, wins[i]))
	_at(14.8, _clear)
	_at(16.0, _end_round)


func _plan_dice() -> void:
	for i: int in 3:
		for k: int in 2:
			var start := 1.8 + (i * 2 + k) * 2.1
			_at(start, _throw.bind(i))
			if trick == "late" and i == seat and k == 1:
				_at(start + 1.7, _add_late)
	if trick == "palm":
		_at(1.8 + (seat * 2 + 1) * 2.1 + 0.9, _palm)
	for i: int in 3:
		_at(15.2 + i * 0.3, _settle.bind(i, randf() < 0.5))
	_at(17.2, _clear)
	_at(18.2, _end_round)


func _end_round() -> void:
	if _once:
		stop()
	else:
		_begin_round()


# --- Chips

func _chip(of_seat: int, number: int) -> int:
	return of_seat * EACH + number


func _home(chip: int) -> Vector3:
	var of_seat := chip / EACH
	var number := chip % EACH
	if number < OWN:
		return Vector3(SEATS[of_seat] - 0.24 + number * 0.047, TOP, ROW)
	number -= OWN
	return Vector3(-0.27 + of_seat * 0.2 + (number % 3) * 0.045, TOP + 0.003, -0.455 + (number / 3) * 0.047)


func _put(chip: int, at: Vector3) -> void:
	_places[chip] = at
	_chips.multimesh.set_instance_transform(chip, Transform3D(Basis(Vector3.UP, chip * 1.3), at))


func _slide(chip: int, to: Vector3, seconds: float, quiet := false) -> void:
	_moves[chip] = [_places[chip], to, _clock, seconds]
	if not quiet:
		sound("casino_back_chip", to, -10.0, randf_range(0.94, 1.06))


## Two more on the bet, when it is too late.
func _add_late() -> void:
	for j: int in 2:
		_slide(_chip(seat, j), Vector3(SEATS[seat] - 0.05 + (_bets[seat] + j) * 0.05, TOP, BET), 0.28, true)
	_bets[seat] += 2


## The end chip of a neighbor's bet goes to the end of the cheat's own row.
func _palm() -> void:
	var from := 1 if seat != 1 else [0, 2].pick_random() as int
	_bets[from] -= 1
	_slide(_chip(from, OWN - 1 - _bets[from]), Vector3(SEATS[seat] - 0.24 + (OWN - _bets[seat]) * 0.047, TOP, ROW), 0.42, true)


func _settle(which: int, wins: bool) -> void:
	for j: int in _bets[which]:
		if wins:
			_slide(_chip(which, OWN + j), Vector3(SEATS[which] - 0.05 + j * 0.05, TOP, PAID), 0.4, j > 0)
		else:
			var own := j if j >= 3 else OWN - 1 - j
			if trick == "late" and which == seat and j >= _bets[which] - 2:
				own = j - (_bets[which] - 2)
			_slide(_chip(which, own), Vector3(-0.27 + j * 0.05, TOP + 0.006, -0.36), 0.4, j > 0)


func _clear() -> void:
	for hand: Array in _cards:
		for card: HotelPlayingCard in hand:
			card.slide(GONE, false, 0.0, 0.0, true)
			get_tree().create_timer(0.7, false).timeout.connect(card.queue_free)
		hand.clear()
	for i: int in _places.size():
		if _places[i].distance_to(_home(i)) > 0.002:
			_slide(i, _home(i), 0.6, true)
	sound("hotel_chips", Vector3(0, TOP, 0), -16.0)


# --- Cards

## Two cards that make a total from 13 to 20.
func _hand(total: int) -> Array[int]:
	var codes: Array[int] = []
	for worth: int in [10, total - 10]:
		var code := 0
		while true:
			code = randi_range(0, 3) * 13 + (randi_range(9, 12) if worth == 10 else worth - 1)
			if not _used.has(code):
				break
		_used[code] = true
		codes.append(code)
	return codes


func _deal(to: int, number: int, code: int) -> void:
	var card := HotelPlayingCard.make(code)
	card.position = SHOE
	add_child(card)
	_cards[to].append(card)
	card.slide(_card_at(to, number), to == 3 and number == 0)


func _card_at(of: int, number: int) -> Vector3:
	return Vector3((number - 0.5) * 0.09 + (SEATS[of] if of < 3 else 0.0), TOP + 0.002, CARDS if of < 3 else -0.2)


func _peek(which: int) -> void:
	for card: HotelPlayingCard in _cards[which]:
		var home := _card_at(which, _cards[which].find(card))
		if which == seat and trick == "daub":
			var blue := MeshInstance3D.new()
			blue.mesh = _smudge
			blue.position = Vector3(-0.0265, -0.0006, -0.0405)
			blue.scale = Vector3(1.0, 1.0, 0.8)
			card.add_child(blue)
			blue.hide()
			get_tree().create_timer(0.36, false).timeout.connect(blue.show)
		card.slide(home + Vector3(0, 0.001, 0.034), false, 0.0, 0.05, card != _cards[which][0])
		_at(_clock + 0.45, func() -> void:
			if is_instance_valid(card) and not card.is_queued_for_deletion():
				card.slide(home, false, 0.0, 0.0, true))
	_events.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))


# --- Dice

func _die_rest(die: int) -> Vector3:
	return Vector3(SEATS[die / 2] - 0.03 + (die % 2) * 0.06, TOP + DIE / 2.0, 0.27)


func _throw(which: int) -> void:
	var faces: Array[int] = []
	for k: int in 2:
		var most := 5 if _six[which] else 6 # A fair pair never shows two sixes running here, to be fair to the Eye.
		faces.append(randi_range(1, most))
	if trick == "load":
		if which == seat:
			faces[0] = 6
			faces[1] = randi_range(1, 5)
	_six[which] = faces.has(6)
	var turn := randf_range(-0.5, 0.5)
	for k: int in 2:
		var die := which * 2 + k
		_faces[die] = faces[k]
		var from := _dice[die].position if _dice[die].visible else _die_rest(die)
		_dice[die].show()
		_throws[die] = {"from": from, "hand": _die_rest(die), "to": Vector3(SEATS[which] + (k - 0.5) * randf_range(0.08, 0.13), TOP + DIE / 2.0, randf_range(0.0, 0.12)), "start": _clock,
				"was": _dice[die].basis, "face": Basis(Vector3.UP, turn + k * 0.7) * _facing(faces[k]), "axis": Vector3(randf_range(0.6, 1.0), randf_range(-0.4, 0.4), randf_range(-0.6, 0.6)).normalized()}
	sound("casino_back_dice", Vector3(SEATS[which], TOP, 0.1), -8.0, randf_range(0.95, 1.05))


## Back to the edge, then out across the felt with three bounces.
func _roll(die: int) -> void:
	var way := _throws[die]
	var time := _clock - float(way.start)
	if time < 0.4:
		_dice[die].position = (way.from as Vector3).lerp(way.hand, smoothstep(0.0, 1.0, time / 0.4))
		return
	var u := clampf((time - 0.4) / 0.95, 0.0, 1.0)
	var out := 1.0 - pow(1.0 - u, 2.2)
	var hop := absf(sin(pow(u, 0.75) * PI * 3.0)) * 0.09 * pow(1.0 - u, 1.6)
	_dice[die].position = (way.hand as Vector3).lerp(way.to, out) + Vector3.UP * hop
	_dice[die].basis = Basis(way.axis as Vector3, pow(1.0 - u, 2.0) * -15.0) * (way.face as Basis)
	if u >= 1.0:
		_throws.erase(die)


## Turns a die so that a number is on top.
func _facing(number: int) -> Basis:
	match number:
		1:
			return Basis.IDENTITY
		6:
			return Basis(Vector3.RIGHT, PI)
		2:
			return Basis(Vector3.RIGHT, -PI / 2.0)
		5:
			return Basis(Vector3.RIGHT, PI / 2.0)
		3:
			return Basis(Vector3.BACK, PI / 2.0)
	return Basis(Vector3.BACK, -PI / 2.0)


## One is on top, two in front and three to the right.
func _die_mesh(color: int) -> ArrayMesh:
	const PIPS: Array[Array] = [[Vector2.ZERO], [Vector2(-1, -1), Vector2(1, 1)], [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)], [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)],
			[Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2.ZERO], [Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 0), Vector2(1, 1)]]
	var art := BowlingAssembly.new()
	art.rounded(Vector3.ONE * DIE, 0.004, Vector3.ZERO, "#%s r0.3" % PAINT[color].darkened(0.25).to_html(false))
	for number: int in 6:
		var turned := _facing(number + 1).inverse() # From the top to this number's side
		for pip: Vector2 in PIPS[number]:
			var degrees := turned.get_euler() * 180.0 / PI
			art.cylinder(0.0034, 0.0006, turned * Vector3(pip.x * 0.0095, DIE / 2.0 + 0.0002, pip.y * 0.0095), "#fff6e0 r0.4", degrees, 10)
	return art.build()


# --- What people leave beside their chips

func _thing(what: String) -> ArrayMesh:
	var art := BowlingAssembly.new()
	match what:
		"tin":
			art.cylinder(0.034, 0.016, Vector3(0, 0.008, 0), "#f2ece0 r0.35", Vector3.ZERO, 24)
			for i: int in 6:
				art.box(Vector3(0.011, 0.001, 0.03), Vector3(sin(TAU * i / 6.0), 0, cos(TAU * i / 6.0)) * 0.017 + Vector3(0, 0.0165, 0), "#c8362c r0.35", Vector3(0, i * 60.0 + 24.0, 0))
		"glove":
			art.rounded(Vector3(0.034, 0.008, 0.11), 0.004, Vector3(0, 0.005, 0.02), "#efe6d2 r0.8", Vector3(0, 12, 0))
			for i: int in 4:
				art.rounded(Vector3(0.007, 0.007, 0.042), 0.003, Vector3(-0.022 + i * 0.0088, 0.005, -0.048 - (0.005 if i in [1, 2] else 0.0)), "#efe6d2 r0.8", Vector3(0, 14.0 - i * 5.0, 0))
			art.rounded(Vector3(0.008, 0.007, 0.034), 0.003, Vector3(0.024, 0.005, -0.014), "#efe6d2 r0.8", Vector3(0, -38, 0))
		"peanuts":
			art.rounded(Vector3(0.055, 0.022, 0.075), 0.006, Vector3(0, 0.012, 0.01), "#b98a52 r0.9", Vector3(0, -10, 0))
			art.box(Vector3(0.03, 0.0006, 0.02), Vector3(0, 0.0235, 0.014), "#a8322c r0.9", Vector3(0, -10, 0))
			for i: int in 6:
				art.ball(Vector3(0.009, 0.008, 0.016), Vector3(-0.026 + (i % 3) * 0.022, 0.004, -0.04 - (i / 3) * 0.018), "#dcb478 r0.9", Vector3(0, i * 50.0, 0), 7)
		"foot":
			art.ball(Vector3(0.026, 0.02, 0.068), Vector3(0, 0.01, -0.008), "#d8d4cc r1", Vector3(0, 20, 0), 10)
			art.cylinder(0.011, 0.016, Vector3(0.012, 0.01, 0.028), "#d9a441 r0.35 m0.6", Vector3(90, 20, 0), 12)
			art.tube([Vector3(0.015, 0.008, 0.036), Vector3(0.03, 0.002, 0.048), Vector3(0.018, 0.002, 0.06)], 0.0015, "#d9a441 r0.35 m0.6", 5)
		"cigar":
			art.cylinder(0.036, 0.01, Vector3(0, 0.005, 0), "#4e8f8a r0.2", Vector3.ZERO, 20)
			art.cylinder(0.008, 0.085, Vector3(0.008, 0.018, 0), "#5b3620 r0.8", Vector3(90, 35, 0), 10)
			art.cylinder(0.0085, 0.01, Vector3(0.019, 0.018, 0.016), "#c8362c r0.5", Vector3(90, 35, 0), 10)
		"yarn":
			art.ball(Vector3.ONE * 0.062, Vector3(0, 0.03, 0), "#e2b53c r0.95", Vector3.ZERO, 12)
			for i: int in 2:
				art.tube([Vector3(-0.05, 0.05 + i * 0.006, -0.02 - i * 0.03), Vector3(0.05, 0.02, 0.03 - i * 0.03)], 0.002, "#c9ccd0 r0.3 m0.8", 5)
	return art.build()
