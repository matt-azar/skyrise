class_name CasinoPokerHouse
extends CasinoPokerCardTable
## A house of cards, three stories. Every piece is set down when the hand is steady. A
## crooked one makes all of it lean, and too much lean brings it down.

const SCALE := 1.1
const LEAN := 0.42 ## How far two cards that hold each other up lean, in radians.
const FALL := 1.0

var pieces := 0
var lean := 0.0
var houses := 0

var _plan: Array[Dictionary] = [] # "at" and "flat" for each piece, from the ground up.
var _built: Array[Node3D] = []
var _held: Node3D
var _time := 0.0
var _sway := 0.0
var _falling := false
var _blow: Interactable


func _ready() -> void:
	_dice.randomize()
	var high := cos(LEAN) * HotelPlayingCard.SIZE.y * SCALE
	var foot := sin(LEAN) * HotelPlayingCard.SIZE.y * SCALE * 2.0 + 0.008
	for story: int in 3:
		var y := TOP + story * (high + 0.0015)
		for i: int in 3 - story:
			_plan.append({"at": Vector3((i - (2 - story) / 2.0) * foot, y, 0), "flat": false})
		for i: int in 2 - story:
			_plan.append({"at": Vector3((i - (1 - story) / 2.0) * foot, y + high, 0), "flat": true})
	for i: int in 5: # The rest of the pack.
		var card := HotelPlayingCard.make(i * 7)
		card.position = Vector3(0.36, TOP + 0.001 + i * 0.0012, 0.12)
		card.rotation.y = i * 0.13
		add_child(card)
	sit_down("Build a house of cards", Vector3(0.85, 0.24, 0.5), Vector3(0, 0.84, 0.1), Vector3(-0.46, 1.16, 0.5), Vector3(0.02, TOP + 0.13, 0), 48.0)
	_station.began.connect(_sit)
	_station.finished.connect(_leave)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			set_down())
	_blow = handle("Blow", Vector3(0.4, 0.2, 0.2), Vector3(0, 1.06, 0.12), func(_player: Player) -> void: collapse())
	_let_blow(false)
	set_process(false)
	remember()


func capture() -> Dictionary:
	return {"pieces": pieces, "lean": lean, "houses": houses}


func restore(state: Dictionary) -> void:
	for piece: Node3D in _built:
		piece.queue_free()
	_built.clear()
	lean = float(state.get("lean", 0.0))
	houses = int(state.get("houses", 0))
	pieces = clampi(int(state.get("pieces", 0)), 0, _plan.size())
	for i: int in pieces:
		_built.append(_piece(i))
		_built[i].position = _plan[i].at
	_let_blow(pieces > 0)


## Puts the piece in hand where it belongs. How far the hand is out goes into the lean.
func set_down() -> void:
	if _held == null or _falling:
		return
	var out := absf(_sway)
	lean += maxf(out - 0.18, 0.0) * (0.55 + pieces * 0.05)
	var piece := _held
	_held = null
	piece.position = _plan[pieces].at
	piece.rotation.z = _sway * 0.05
	_built.append(piece)
	pieces += 1
	sound("hotel_card", piece.position, -12.0, 1.2)
	if lean >= FALL:
		collapse()
		return
	if pieces == _plan.size():
		houses += 1
		call_out("house", true)
		fact("casino_card_house")
		_station.say_hint("It stands.      [Esc]  Step back, gently")
		return
	_next()


func collapse() -> void:
	if _falling or _built.is_empty():
		return
	_falling = true
	_let_blow(false)
	sound("casino_poker_collapse", Vector3(0, TOP, 0), -4.0)
	for piece: Node3D in _built:
		var way := Vector3(_dice.randf_range(-0.22, 0.22), 0, _dice.randf_range(-0.12, 0.16))
		var fall := create_tween().set_parallel()
		var down := 0.18 + (piece.position.y - TOP) * 1.6
		fall.tween_property(piece, "position", Vector3(piece.position.x + way.x, TOP + _dice.randf() * 0.008, way.z), down).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		for card: Node3D in piece.get_children():
			fall.tween_property(card, "rotation", Vector3(0, _dice.randf_range(-2.0, 2.0), PI * _dice.randi_range(0, 1)), down)
			fall.tween_property(card, "position", Vector3(card.position.x, 0.002, 0), down)
	Captions.say(self, "Down it comes." if pieces < _plan.size() else "And that is why nobody sneezes in here.", 2.5)
	pieces = 0
	lean = 0.0
	await pause(1.6)
	for piece: Node3D in _built:
		piece.queue_free()
	_built.clear()
	_falling = false
	if _station.in_use():
		_next()


func _sit() -> void:
	_let_blow(false)
	if pieces == _plan.size():
		_station.say_hint("It stands. Leave it, or blow on it.")
	elif not _falling:
		_next()


func _leave() -> void:
	set_process(false)
	if _held != null:
		_held.queue_free()
		_held = null
	_let_blow(pieces > 0 and not _falling)


func _next() -> void:
	_held = _piece(pieces)
	_time = _dice.randf() * TAU
	set_process(true)
	_station.say_hint("[Space]  Set it down when it hangs still over its place      %d of %d" % [pieces, _plan.size()])


## A handle that is off still stops the player's aim, so it leaves its layer too.
func _let_blow(now: bool) -> void:
	_blow.enabled = now
	_blow.collision_layer = Interactable.LAYER if now else 0


## The hand sways more the higher it reaches.
func _process(delta: float) -> void:
	if _held == null:
		set_process(false)
		return
	_time += delta
	_sway = (sin(_time * 2.3) * 0.7 + sin(_time * 3.7 + 1.0) * 0.3) * (1.0 + pieces * 0.04)
	_held.position = (_plan[pieces].at as Vector3) + Vector3(_sway * 0.05, 0.035, 0)
	_held.rotation.z = _sway * 0.16


func _piece(which: int) -> Node3D:
	var made := pivot(Vector3.ZERO)
	var tall := HotelPlayingCard.SIZE.y * SCALE
	if _plan[which].flat:
		var card := HotelPlayingCard.make((which * 11 + 3) % 52)
		card.scale = Vector3.ONE * SCALE
		card.rotation = Vector3(0, PI / 2.0, 0)
		card.position.y = 0.0008
		made.add_child(card)
		return made
	for way: int in [-1, 1]:
		var card := HotelPlayingCard.make((which * 11 + way * 5 + 20) % 52, true)
		# On its short edge, leaning in, with the face outward.
		var up := Vector3(-way * sin(LEAN), cos(LEAN), 0)
		var out := Vector3(way * cos(LEAN), sin(LEAN), 0)
		card.basis = Basis(out.cross(-up), out, -up).scaled(Vector3.ONE * SCALE)
		card.position = Vector3(way * sin(LEAN) * tall / 2.0, cos(LEAN) * tall / 2.0, 0)
		made.add_child(card)
	return made
