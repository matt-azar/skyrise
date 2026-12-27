class_name RestBarDominoes
extends Prop
## A game of dominoes against the empty chair. Its tiles are played only while nobody
## looks at the table: glance out of the window, or walk away.

const TOP := 0.7405
const TILE := Vector3(0.046, 0.0075, 0.023)
const GAP := 0.001
const HINT := "[A] [D]  Choose     [Space]  Play     [W]  Other end     [Q]  Leave the table"

var game := RestBarDominoGame.new()
var wins: Array[int] = [0, 0]

var _station: PropStation
var _tiles: Dictionary[String, MeshInstance3D] = {}
var _moves: Dictionary[MeshInstance3D, Tween] = {} # What each tile is doing.
var _chosen := 0
var _side := 1
var _mark: MeshInstance3D
var _last: MeshInstance3D # A light edge around the tile M. Personne played last.
var _score: Label3D
var _looking_away := false
var _waiting := 0


func _ready() -> void:
	remember()
	var bone := ShaderMaterial.new()
	bone.shader = load("res://game/props/restaurant/bar/domino.gdshader")
	var mesh := Shapes.arrays_of(Blocks.rounded_mesh(TILE, 0.0018, "#ffffff"))
	var shared := ArrayMesh.new()
	shared.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh)
	shared.surface_set_material(0, bone)
	for high: int in 7:
		for low: int in high + 1:
			var tile := part(shared, Vector3.ZERO)
			tile.set_instance_shader_parameter(&"pips", Vector2(low, high))
			tile.visibility_range_end = 9.0
			_tiles[_name([low, high])] = tile
	await FloorManager.breathe(self)
	_mark = rounded(Vector3(TILE.x, 0.0012, TILE.z), 0.0005, Vector3.ZERO, "#e8a030 r0.6 g0.3 a0.85")
	_mark.hide()
	_last = rounded(Vector3(TILE.x + 0.01, 0.001, TILE.z + 0.01), 0.0004, Vector3.ZERO, "#1f7a72 r0.6")
	_last.hide()
	# A slate for the score.
	var slate := pivot(Vector3(-0.33, TOP, 0.06))
	slate.rotation.y = 0.35
	rounded(Vector3(0.1, 0.006, 0.075), 0.002, Vector3(0, 0.003, 0), "#5a2a17 r0.4", slate)
	box(Vector3(0.088, 0.001, 0.063), Vector3(0, 0.0063, 0), "#1b2220 r0.9", slate)
	_score = words("", 0.015, Vector3(0, 0.0071, 0), Color("e8e6dc"), "hand", slate)
	_score.rotation.x = -PI / 2.0
	_station = station("Play dominoes", HINT, Vector3(0.62, 0.12, 0.62), Vector3(0, TOP + 0.05, 0), Vector3(0, 1.3, 0.56), Vector3(0, TOP, 0.035))
	_station.wants_mouse = true
	_station.field_of_view = 46.0
	_station.began.connect(func() -> void: _refresh())
	_station.finished.connect(func() -> void:
		_mark.hide()
		_wait_for_nobody())
	_station.pressed.connect(_on_pressed)
	game.deal()
	_open_for_nobody()
	_lay(false)


## The first tile may be nobody's. It is there before anybody comes.
func _open_for_nobody() -> void:
	game.nobody_moves()


func _name(tile: Array) -> String:
	return "%d-%d" % [mini(tile[0], tile[1]), maxi(tile[0], tile[1])]


# --- Where tiles lie


## Places along the right arm, turning back and forth inside the table.
static func _path(count: int) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var at := Vector2(TILE.x / 2.0 + GAP, 0)
	var way := 1.0
	var row := 0
	var room_for := 4
	while result.size() < count:
		if room_for > 0:
			result.append(Transform3D(Basis(Vector3.UP, 0.0 if way > 0 else PI), Vector3(at.x + way * TILE.x / 2.0, 0, at.y)))
			at.x += way * (TILE.x + GAP)
			room_for -= 1
			continue
		result.append(Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(at.x + way * TILE.z / 2.0, 0, at.y + (TILE.x - TILE.z) / 2.0)))
		at = Vector2(at.x + way * TILE.z, at.y + TILE.x + GAP)
		way = -way
		row += 1
		room_for = 9
	return result


func _pose_on_table(side: int, i: int) -> Transform3D:
	var place := _path(i + 1)[i]
	if side == 0:
		place = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * place
	place.origin.y = TOP + TILE.y / 2.0
	return place


func _lay(moving := true) -> void:
	_put(game.first, Transform3D(Basis.IDENTITY, Vector3(0, TOP + TILE.y / 2.0, 0)), moving, game.first)
	for side: int in 2:
		for i: int in game.arms[side].size():
			_put(game.arms[side][i], _pose_on_table(side, i), moving, game.arms[side][i])
	var mine: Array = game.hands[RestBarDominoGame.YOU]
	var wide := minf(0.03, 0.42 / maxf(mine.size(), 1))
	var upright := Basis(Vector3.RIGHT, 1.05) * Basis(Vector3.UP, PI / 2.0)
	var choosing := _station.in_use() and not game.over and game.turn == RestBarDominoGame.YOU
	for i: int in mine.size(): # Those that fit stand a little higher.
		var lift := 0.014 if i == _chosen and _station.in_use() else 0.005 if choosing and (game.fits(mine[i], 0) or game.fits(mine[i], 1)) else 0.0
		_put(mine[i], Transform3D(upright, Vector3((i - (mine.size() - 1) / 2.0) * wide, TOP + 0.0215 + lift, 0.262)), moving, mine[i])
	var his: Array = game.hands[RestBarDominoGame.NOBODY]
	var away := Basis(Vector3.RIGHT, -1.25) * Basis(Vector3.UP, PI / 2.0)
	for i: int in his.size():
		_put(his[i], Transform3D(away, Vector3((i - (his.size() - 1) / 2.0) * 0.027, TOP + 0.0235, -0.285)), moving, his[i])
	for i: int in game.stock.size(): # Face down.
		_put(game.stock[i], Transform3D(Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, 0.03 * ((i * 7) % 5 - 2)), Vector3(0.29 + 0.05 * (i % 2), TOP + TILE.y / 2.0, -0.1 + 0.0275 * (i / 2))), moving, game.stock[i])
	_score.text = "You  %d\nM. Personne  %d" % [wins[0], wins[1]]


## `shown` is the tile as it lies, since its two numbers may be turned round.
func _put(tile: Array, to: Transform3D, moving: bool, shown: Array) -> void:
	if tile.is_empty():
		return
	var node := _tiles[_name(tile)]
	node.set_instance_shader_parameter(&"pips", Vector2(shown[0], shown[1]))
	if _moves.has(node): # Or it would still go to its old place.
		_moves[node].kill()
		_moves.erase(node)
	if moving and node.position.distance_to(to.origin) > 0.001:
		_moves[node] = create_tween().set_trans(Tween.TRANS_SINE)
		_moves[node].tween_property(node, "transform", to, 0.25)
	else:
		node.transform = to


# --- Playing


func _refresh() -> void:
	var mine: Array = game.hands[RestBarDominoGame.YOU]
	_chosen = clampi(_chosen, 0, maxi(mine.size() - 1, 0))
	_mark.hide()
	if game.over:
		_station.say_hint("%s     [Space]  Another game     [Q]  Leave the table" % ("You win" if game.winner == RestBarDominoGame.YOU else "M. Personne wins"))
	elif game.turn == RestBarDominoGame.NOBODY:
		_station.say_hint("M. Personne's turn     [Space]  Look out of the window     [Q]  Leave the table")
	elif not game.can_play(RestBarDominoGame.YOU):
		_station.say_hint("Nothing fits     [Space]  Take one from the table     [Q]  Leave the table")
	else:
		_station.say_hint(HINT)
		var tile: Array = mine[_chosen]
		if not game.first.is_empty() and not game.fits(tile, _side) and game.fits(tile, 1 - _side):
			_side = 1 - _side
		if not game.first.is_empty() and game.fits(tile, _side):
			_mark.transform = _pose_on_table(_side, game.arms[_side].size())
			_mark.position.y = TOP + 0.001
			_mark.show()
	_lay()


func _on_pressed(event: InputEvent) -> void:
	if _looking_away or event.is_echo():
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		var hit := _tile_at((event as InputEventMouse).position)
		if hit >= 0 and hit != _chosen:
			_chosen = hit
			_refresh()
		var button := event as InputEventMouseButton
		if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT and (hit >= 0 or game.over or not _may_choose()):
			act()
		return
	var many: int = maxi(game.hands[RestBarDominoGame.YOU].size(), 1)
	if event.is_action_pressed(&"extra"):
		_station.leave()
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		_chosen = posmod(_chosen + (1 if event.is_action_pressed(&"right") else -1), many)
		sound("click", Vector3(0, TOP, 0.26), -30.0, 1.5)
		_refresh()
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		_side = 1 - _side
		_refresh()
	elif event.is_action_pressed(&"fire") and _station.is_held():
		act()


func _may_choose() -> bool:
	return game.turn == RestBarDominoGame.YOU and game.can_play(RestBarDominoGame.YOU)


## The player's tile under a point of the screen, or -1.
func _tile_at(at: Vector2) -> int:
	var camera := get_viewport().get_camera_3d()
	var mine: Array = game.hands[RestBarDominoGame.YOU]
	var best := -1
	var nearest := 60.0 * get_viewport().get_visible_rect().size.y / 1080.0
	for i: int in mine.size():
		var off := (camera.unproject_position(_tiles[_name(mine[i])].global_position) - at) * Vector2(1.0, 0.6)
		if off.length() < nearest:
			nearest = off.length()
			best = i
	return best


## What Space does now: play, take one, look away or shuffle.
func act() -> void:
	if game.over:
		sound("restaurant_bar_shuffle", Vector3(0, TOP, 0), -8.0)
		game.deal()
		_last.hide()
		_chosen = 0
		if game.turn == RestBarDominoGame.NOBODY:
			Captions.say(self, "M. Personne has the highest double and begins.")
		_refresh()
	elif game.turn == RestBarDominoGame.NOBODY:
		_look_away()
	elif not game.can_play(RestBarDominoGame.YOU):
		game.draw(RestBarDominoGame.YOU)
		_chosen = game.hands[RestBarDominoGame.YOU].size() - 1
		sound("restaurant_bar_domino", Vector3(0.3, TOP, 0), -14.0, 0.9)
		_after()
	else:
		var tile: Array = game.hands[RestBarDominoGame.YOU][_chosen]
		if not game.play(RestBarDominoGame.YOU, tile, _side):
			Captions.say(self, "That tile does not fit. The ends are %d and %d." % [game.open_end(0), game.open_end(1)])
			return
		sound("restaurant_bar_domino", Vector3(0, TOP, 0), -8.0, randf_range(0.94, 1.06))
		_after()


func _after() -> void:
	if game.over:
		wins[game.winner] += 1
		if game.winner == RestBarDominoGame.YOU:
			fact("dominoes_won")
		if not game.hands[0].is_empty() and not game.hands[1].is_empty():
			Captions.say(self, "Neither side can play. You hold %d points and M. Personne holds %d. The lower number wins." % [game.weight(RestBarDominoGame.YOU), game.weight(RestBarDominoGame.NOBODY)], 6.0)
	if _station.in_use():
		_refresh()
	else:
		_lay()


## The window for a moment. The table is out of sight.
func _look_away() -> void:
	_looking_away = true
	var back := _station.view.global_transform
	var eye := back.origin
	var out := Transform3D(Basis.looking_at(global_basis * Vector3(0.12, 0.05, -1.0)), eye)
	_station.say_hint("")
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(part_: float) -> void:
		if _station.in_use():
			_station.aim(back.interpolate_with(out, part_)), 0.0, 1.0, 0.55)
	tween.tween_interval(0.5)
	tween.tween_callback(nobody_moves)
	tween.tween_interval(0.7)
	tween.tween_method(func(part_: float) -> void:
		_station.aim(out.interpolate_with(back, part_)), 0.0, 1.0, 0.5)
	tween.tween_callback(func() -> void:
		_looking_away = false
		if _station.in_use():
			_refresh())


## The empty chair's move. Only call it while the table is out of sight.
func nobody_moves() -> void:
	if game.over or game.turn != RestBarDominoGame.NOBODY:
		return
	var before: Array[int] = [game.arms[0].size(), game.arms[1].size()]
	game.nobody_moves()
	_last.hide()
	for side: int in 2:
		if game.arms[side].size() > before[side]:
			_last.transform = _pose_on_table(side, game.arms[side].size() - 1)
			_last.position.y = TOP + 0.0006
			_last.show()
	sound("restaurant_bar_domino", Vector3(0, TOP, 0), -6.0, 0.92)
	_after()
	_lay(false)


## After the player has walked off, it plays as soon as it can.
func _wait_for_nobody() -> void:
	_waiting += 1
	var turn := _waiting
	await get_tree().create_timer(2.0, false).timeout
	var restaurant := Personne.of(self)
	if restaurant == null or turn != _waiting or game.turn != RestBarDominoGame.NOBODY or game.over:
		return
	restaurant.when_unseen(self, Vector3(0, TOP, 0), func() -> void:
		if turn == _waiting and not _station.in_use():
			nobody_moves())


func capture() -> Variant:
	return {"game": game.state(), "wins": wins}


func restore(state: Variant) -> void:
	var from := state as Dictionary
	if from.has("game"):
		game.set_state(from.game)
	var saved: Array = from.get("wins", [0, 0])
	wins = [int(saved[0]), int(saved[1])]
	_last.hide()
	_lay(false)
	_wait_for_nobody()
