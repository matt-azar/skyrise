class_name LabTalksCards
extends Prop
## The staff's card table. They left in the middle of a game of draw poker, played for
## matches, and dealt the visitor in. Keep what you like, draw the rest, and turn over
## what the others had. The deal goes on when the player does.

const TOP := 0.735
const CARD := Vector2(0.063, 0.088)
const WHO: Array[String] = ["You", "Dell", "Rourke", "Halasz"]
const RANKS: Array[String] = ["high card", "a pair", "two pair", "three of a kind", "a straight", "a flush", "a full house", "four of a kind", "a straight flush"]
const CARDS: Shader = preload("res://game/props/penthouse/card.gdshader")
enum { DRAW, SHOWN }

var hands: Array = [[], [], [], []]
var stage := DRAW
var matches := 10
var held: Array = [false, false, false, false, false]
var rounds := 0

var _deck: Array[int] = []
var _cards: MultiMesh
var _station: PropStation
var _at := 0
var _ring: MeshInstance3D
var _pile: MultiMesh
var _pot: MultiMesh


func _ready() -> void:
	remember()
	var sheet := SubViewport.new()
	var drawing := PenthouseCards.new()
	sheet.size = Vector2i(drawing.size)
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	sheet.add_child(drawing)
	add_child(sheet)
	var plane := PlaneMesh.new()
	plane.size = CARD
	var paint := ShaderMaterial.new()
	paint.shader = CARDS
	paint.set_shader_parameter(&"sheet", sheet.get_texture())
	plane.material = paint
	_cards = _many(plane, 26, true)
	var match_mesh := LabTalksKit.join([[LabTalksKit.box(Vector3(0.0022, 0.0022, 0.044), "#d9b98a r0.9"), Vector3.ZERO], [LabTalksKit.ball(Vector3(0.004, 0.004, 0.006), "#a03028 r0.7", 6), Vector3(0, 0, 0.022)]])
	_pile = _many(match_mesh, 40, false)
	_pot = _many(match_mesh, 12, false)
	for i: int in 40:
		_pile.set_instance_transform(i, Transform3D(Basis(Vector3.UP, sin(i * 5.3) * 0.5 + 1.2), Vector3(0.25 + sin(i * 3.7) * 0.03, TOP + 0.0015 + i / 8 * 0.0022, 0.16 + cos(i * 2.9) * 0.03)))
	for i: int in 12:
		_pot.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.1), Vector3(sin(i * 3.1) * 0.04, TOP + 0.0015 + i / 5 * 0.0022, 0.0 + cos(i * 2.3) * 0.028)))
	var path: Array[Vector3] = []
	for corner: Vector2 in [Vector2(0, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(0, -1)]:
		path.append(Vector3(corner.x * (CARD.x / 2.0 + 0.002), 0, corner.y * (CARD.y / 2.0 + 0.002)))
	_ring = tube(path, 0.001, "#ffd9a0 g0.8")
	_ring.hide()
	# Names, inked on tape along the edges.
	for i: int in 3:
		var label := words(WHO[i + 1], 0.026, _seat_place(i + 1) + Vector3(0, 0.0012, 0) + _seat_turn(i + 1) * Vector3(0, 0, 0.066), Color("e8dfc6"), "hand")
		label.basis = _seat_turn(i + 1) * Basis(Vector3.RIGHT, -PI / 2.0)
	var yours := words("(you)", 0.026, Vector3(-0.235, TOP + 0.0012, 0.27), Color("e8dfc6"), "hand")
	yours.rotation.x = -PI / 2.0
	_station = station("Pick up your hand", "", Vector3(0.6, 0.12, 0.6), Vector3(0, TOP + 0.06, 0), Vector3(0, TOP + 0.52, 0.42), Vector3(0, TOP, 0.03))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_ring.show()
		_point())
	_station.finished.connect(func() -> void: _ring.hide())
	_deal(1962)
	_show()


func _many(mesh: Mesh, count: int, custom: bool) -> MultiMesh:
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.use_custom_data = custom
	made.mesh = mesh
	made.instance_count = count
	made.custom_aabb = AABB(Vector3(-0.42, TOP - 0.02, -0.42), Vector3(0.84, 0.12, 0.84))
	var node := MultiMeshInstance3D.new()
	node.multimesh = made
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 14.0
	add_child(node)
	return made


func capture() -> Variant:
	return {"hands": hands, "stage": stage, "matches": matches, "held": held, "rounds": rounds, "deck": _deck}


func restore(state: Variant) -> void:
	hands.clear()
	for hand: Array in state.hands:
		hands.append(hand.map(func(card: Variant) -> int: return int(card)))
	stage = int(state.stage)
	matches = int(state.matches)
	held = (state.held as Array).duplicate()
	rounds = int(state.rounds)
	_deck.assign((state.deck as Array).map(func(card: Variant) -> int: return int(card)))
	_show()


# --- The game

func _deal(order: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = order
	_deck.clear()
	for card: int in 52:
		_deck.insert(dice.randi_range(0, _deck.size()), card)
	for who: int in 4:
		hands[who] = []
		for i: int in 5:
			hands[who].append(_deck.pop_back())
		(hands[who] as Array).sort_custom(func(a: int, b: int) -> bool: return (a % 13 + 12) % 13 > (b % 13 + 12) % 13)
	held = [false, false, false, false, false]
	stage = DRAW


## How good a hand is: [kind, then the cards that decide, highest first]. An ace is 12.
static func worth(hand: Array) -> Array:
	var many: Dictionary = {}
	for card: int in hand:
		var rank := (card % 13 + 12) % 13
		many[rank] = int(many.get(rank, 0)) + 1
	var ranks: Array = many.keys()
	ranks.sort_custom(func(a: int, b: int) -> bool: return many[a] > many[b] or (many[a] == many[b] and a > b))
	var flush := hand.all(func(card: int) -> bool: return card / 13 == int(hand[0]) / 13)
	var straight: bool = ranks.size() == 5 and int(ranks[0]) - int(ranks[4]) == 4
	if ranks == [12, 3, 2, 1, 0]: # Ace to five.
		straight = true
		ranks = [3, 2, 1, 0, -1]
	var kind := 0
	if straight and flush:
		kind = 8
	elif many[ranks[0]] == 4:
		kind = 7
	elif many[ranks[0]] == 3 and ranks.size() == 2:
		kind = 6
	elif flush:
		kind = 5
	elif straight:
		kind = 4
	elif many[ranks[0]] == 3:
		kind = 3
	elif many[ranks[0]] == 2 and ranks.size() == 3:
		kind = 2
	elif many[ranks[0]] == 2:
		kind = 1
	return [kind] + ranks


static func _beats(a: Array, b: Array) -> bool:
	for i: int in mini(a.size(), b.size()):
		if a[i] != b[i]:
			return a[i] > b[i]
	return false


func draw_cards() -> void:
	if stage != DRAW:
		return
	for i: int in 5:
		if not held[i]:
			hands[0][i] = _deck.pop_back()
	stage = SHOWN
	rounds += 1
	var best := 0
	for who: int in range(1, 4):
		if _beats(worth(hands[who]), worth(hands[best])):
			best = who
	sound("lab_talks_card", Vector3(0, TOP, 0.2), -6.0)
	matches = matches + 3 if best == 0 else maxi(matches - 1, 0)
	var having := RANKS[int(worth(hands[best])[0])]
	if best == 0:
		sound("lab_talks_matches", Vector3(0.1, TOP, 0.1), -6.0)
		Captions.say(self, "You have %s. Three matches, and nobody to be sorry for." % having, 4.0)
		fact("lab_talks.poker")
	else:
		Captions.say(self, "%s had %s. %s" % [WHO[best], having, "You push a match over." if matches > 0 else "Your last match. Somebody has left you ten more."], 4.0)
		if matches == 0:
			matches = 10
	_show()
	_point()


func next_hand() -> void:
	sound("lab_talks_card", Vector3(0, TOP, 0), -8.0, 0.7)
	_deal(randi())
	_show()
	_point()


# --- On the table

func _seat_turn(who: int) -> Basis:
	return Basis(Vector3.UP, [0.0, PI / 2.0, PI, -PI / 2.0][who])


func _seat_place(who: int) -> Vector3:
	return Vector3(0, TOP, 0) + _seat_turn(who) * Vector3(0, 0, 0.24 if who > 0 else 0.26)


func _place(who: int, i: int) -> Transform3D:
	var step := 0.072 if who == 0 else (0.03 if stage == DRAW else 0.052)
	var at := _seat_place(who) + _seat_turn(who) * Vector3((i - 2) * step, 0.0012 + i * 0.0005, 0)
	var turn := _seat_turn(who) * Basis(Vector3.UP, sin(who * 7.0 + i * 3.0) * 0.04)
	if who > 0 and stage == DRAW:
		turn = turn * Basis(Vector3.BACK, PI)
	if who == 0 and held[i] and stage == DRAW:
		at += Vector3(0, 0.004, -0.024)
	return Transform3D(turn, at)


func _show() -> void:
	for who: int in 4:
		for i: int in 5:
			_cards.set_instance_transform(who * 5 + i, _place(who, i))
			_cards.set_instance_custom_data(who * 5 + i, Color(int(hands[who][i]), 1.0 if who == 0 and held[i] and stage == DRAW else 0.0, 0, 0))
	for i: int in 6: # The deck.
		_cards.set_instance_transform(20 + i, Transform3D(Basis(Vector3.UP, 0.1) * Basis(Vector3.BACK, PI), Vector3(-0.12, TOP + 0.001 + i * 0.002, 0.0)))
		_cards.set_instance_custom_data(20 + i, Color(0, 0, 0, 0))
	_pile.visible_instance_count = clampi(matches, 0, 40)
	_pot.visible_instance_count = 12 if stage == DRAW else 0


func _point() -> void:
	_ring.visible = stage == DRAW and _station.in_use()
	var under := _place(0, _at)
	_ring.position = under.origin + Vector3(0, 0.001, 0)
	if stage == DRAW:
		_station.say_hint("[A] [D]  Choose a card      [Space]  Keep it or not      [F]  Draw      %d matches" % matches)
	else:
		_station.say_hint("[F]  Deal again      [Esc]  Leave      %d matches" % matches)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	var picked := Captions.picked(event)
	if InputMap.has_action(&"use_held") and event.is_action_pressed(&"use_held") or key != null and key.pressed and not key.echo and key.physical_keycode == KEY_F:
		if stage == DRAW:
			draw_cards()
		else:
			next_hand()
	elif stage == DRAW and picked >= 0 and picked < 5:
		_at = picked
		keep(picked)
	elif stage == DRAW and event.is_action_pressed(&"fire") and _station.is_held():
		keep(_at)
	else:
		var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
		if step != 0:
			_at = posmod(_at + step, 5)
			_point()


func keep(which: int) -> void:
	held[which] = not held[which]
	sound("lab_talks_card", _place(0, which).origin, -14.0, 1.4)
	_show()
	_point()
