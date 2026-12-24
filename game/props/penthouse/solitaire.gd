extends Prop
## A game of patience on the card table, half played. Click a card and then where
## it goes, or use the keys. One card at a time from the stock, as often as you like.

const TOP := 0.742
const CARD := Vector2(0.063, 0.088)
const COLUMN := 0.0765
const ROW := Vector2(-0.225, -0.12) # The upper row's middle, and the first row of the columns.
const OPEN := 0.021 # Between open cards in a column.
const SHUT := 0.009
const THICK := 0.00045
const STOCK := 0
const WASTE := 1
const HOME := 2 # The first of four.
const COLUMNS := 6 # The first of seven.
const CARDS: Shader = preload("res://game/props/penthouse/card.gdshader")

## Stock, waste, four homes, then seven columns, each from the bottom up.
var piles: Array[Array] = []
## How many cards at the bottom of each column are face down.
var shut: Array[int] = [0, 0, 0, 0, 0, 0, 0]
var wins := 0

var _station: PropStation
var _cards: MultiMesh
var _picked := Vector2i(-1, -1) # Pile and place in it.
var _at := Vector2i(COLUMNS, 0)
var _ring: MeshInstance3D


func _ready() -> void:
	remember()
	_make_cards()
	var path: Array[Vector3] = []
	for corner: Vector2 in [Vector2(0, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(0, -1)]:
		path.append(Vector3(corner.x * (CARD.x / 2.0 + 0.0015), 0, corner.y * (CARD.y / 2.0 + 0.0015)))
	_ring = tube(path, 0.0009, "#ffd9a0 g0.8")
	_ring.hide()
	_station = station("Play solitaire", "", Vector3(0.62, 0.1, 0.62), Vector3(0, TOP + 0.05, 0), Vector3(0, TOP + 0.47, 0.2), Vector3(0, TOP, 0.01))
	_station.wants_mouse = true
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_ring.show()
		_point())
	_station.finished.connect(func() -> void:
		_ring.hide()
		_picked = Vector2i(-1, -1)
		_show())
	handle("Deal a new game", Vector3(0.1, 0.06, 0.13), Vector3(0.36, TOP + 0.03, -0.27), func(_player: Player) -> void: _deal(randi()))
	_deal(940, true)
	for i: int in 26: # Somebody has already begun.
		if not _step_for_them():
			break
	_show()


func capture() -> Variant:
	return {"piles": piles, "shut": shut, "wins": wins}


func restore(state: Variant) -> void:
	piles.clear()
	for pile: Array in (state as Dictionary).piles:
		piles.append(pile.map(func(card: Variant) -> int: return int(card)))
	shut.assign((state.shut as Array).map(func(many: Variant) -> int: return int(many)))
	wins = int(state.wins)
	_show()


func _make_cards() -> void:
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
	_cards = MultiMesh.new()
	_cards.transform_format = MultiMesh.TRANSFORM_3D
	_cards.use_custom_data = true
	_cards.mesh = plane
	_cards.instance_count = 52
	_cards.custom_aabb = AABB(Vector3(-0.4, TOP - 0.02, -0.4), Vector3(0.8, 0.1, 0.8))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _cards
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 20.0
	add_child(node)


func _deal(order: int, quietly := false) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = order
	var deck: Array[int] = []
	for card: int in 52:
		deck.append(card)
	for i: int in range(51, 0, -1):
		var j := dice.randi_range(0, i)
		var card := deck[i]
		deck[i] = deck[j]
		deck[j] = card
	piles.clear()
	for i: int in 13:
		piles.append([])
	for column: int in 7:
		for i: int in column + 1:
			piles[COLUMNS + column].append(deck.pop_back())
		shut[column] = column
	piles[STOCK].assign(deck)
	_picked = Vector2i(-1, -1)
	if not quietly:
		sound("penthouse_shuffle", Vector3(0, TOP, 0), -8.0)
		_show()


# The rules

static func _is_red(card: int) -> bool:
	return card / 13 == 1 or card / 13 == 2


## True if a card may be laid on a pile. `alone` is false for a run of cards.
func fits(card: int, pile: int, alone: bool) -> bool:
	var there: Array = piles[pile]
	if pile >= HOME and pile < COLUMNS:
		if not alone:
			return false
		return card % 13 == 0 if there.is_empty() else (card / 13 == there[-1] / 13 and card % 13 == there[-1] % 13 + 1)
	if pile >= COLUMNS:
		return card % 13 == 12 if there.is_empty() else (_is_red(card) != _is_red(there[-1]) and card % 13 == there[-1] % 13 - 1)
	return false


## True if the cards from here up can be picked up together.
func can_lift(from: Vector2i) -> bool:
	if from.x < WASTE or from.y < 0 or from.y >= piles[from.x].size():
		return false
	return from.y >= shut[from.x - COLUMNS] if from.x >= COLUMNS else from.y == piles[from.x].size() - 1


func move(from: Vector2i, to: int) -> bool:
	if from.x == to or not can_lift(from) or not fits(piles[from.x][from.y], to, from.y == piles[from.x].size() - 1):
		return false
	var lifted: Array = piles[from.x].slice(from.y)
	piles[from.x].resize(from.y)
	piles[to].append_array(lifted)
	if from.x >= COLUMNS and not piles[from.x].is_empty():
		shut[from.x - COLUMNS] = mini(shut[from.x - COLUMNS], piles[from.x].size() - 1)
	return true


func turn_stock() -> bool:
	if piles[STOCK].is_empty():
		if piles[WASTE].is_empty():
			return false
		piles[STOCK] = piles[WASTE].duplicate()
		piles[STOCK].reverse()
		piles[WASTE] = []
	else:
		piles[WASTE].append(piles[STOCK].pop_back())
	return true


func is_won() -> bool:
	return piles.slice(HOME, COLUMNS).all(func(pile: Array) -> bool: return pile.size() == 13)


func _send_home(pile: int) -> bool:
	for home: int in range(HOME, COLUMNS):
		if move(Vector2i(pile, piles[pile].size() - 1), home):
			return true
	return false


## One plain, sensible move, such as anybody would make.
func _step_for_them() -> bool:
	for pile: int in range(COLUMNS, 13):
		if not piles[pile].is_empty() and piles[pile][-1] % 13 < 3 and _send_home(pile):
			return true
	for from: int in range(COLUMNS, 13):
		var first := shut[from - COLUMNS]
		if piles[from].is_empty() or (first == 0 and piles[from][0] % 13 == 12):
			continue
		for to: int in range(COLUMNS, 13):
			if (first > 0 or not piles[to].is_empty()) and move(Vector2i(from, first), to):
				return true
	if not piles[WASTE].is_empty():
		for to: int in range(COLUMNS, 13):
			if move(Vector2i(WASTE, piles[WASTE].size() - 1), to):
				return true
	return not piles[STOCK].is_empty() and turn_stock()


# On the table

func _place(pile: int, i: int) -> Vector3:
	if pile < COLUMNS:
		var column: int = [0, 1, 3, 4, 5, 6][pile]
		var lift := minf(i, 30) * THICK
		return Vector3((column - 3) * COLUMN, TOP + 0.001 + lift, ROW.x)
	var closed := mini(i, shut[pile - COLUMNS])
	var many: int = piles[pile].size() - shut[pile - COLUMNS]
	var step := minf(OPEN, 0.215 / maxf(many, 1))
	return Vector3((pile - COLUMNS - 3) * COLUMN, TOP + 0.001 + i * THICK, ROW.y + closed * SHUT + (i - closed) * step)


func _show() -> void:
	for pile: int in 13:
		for i: int in piles[pile].size():
			var card: int = piles[pile][i]
			var face_down := pile == STOCK or (pile >= COLUMNS and i < shut[pile - COLUMNS])
			var at := _place(pile, i)
			var chosen := pile == _picked.x and i >= _picked.y
			if chosen:
				at += Vector3(0, 0.012, 0.004)
			var turn := Basis(Vector3.UP, sin(card * 12.9 + pile) * 0.02)
			if face_down:
				turn = turn * Basis(Vector3.BACK, PI)
			_cards.set_instance_transform(card, Transform3D(turn, at))
			_cards.set_instance_custom_data(card, Color(card, 1.0 if chosen else 0.0, 0, 0))


func _point() -> void:
	var there: int = piles[_at.x].size()
	_at.y = clampi(_at.y, 0, maxi(there - 1, 0))
	if _at.x < COLUMNS:
		_at.y = maxi(there - 1, 0)
	_ring.position = _place(_at.x, _at.y) + Vector3(0, 0.0012, 0)
	var use := "Turn a card" if _at.x == STOCK else ("Pick up" if _picked.x < 0 else "Put down")
	_station.say_hint("Mouse or [W] [A] [S] [D]  Choose   [Space]  %s   [F]  Send home   [Q]  Turn a card   [Esc]  Leave" % use)


func _on_pressed(event: InputEvent) -> void:
	var key := (event as InputEventKey).physical_keycode if event is InputEventKey and event.is_pressed() and not event.is_echo() else KEY_NONE
	if event is InputEventMouse:
		var under := _under((event as InputEventMouse).position)
		if under.x < 0:
			return
		_at = under
		_point()
		var click := event as InputEventMouseButton
		if click == null or not click.is_pressed():
			return
		if click.button_index == MOUSE_BUTTON_RIGHT or click.double_click:
			_go_home()
		elif click.button_index == MOUSE_BUTTON_LEFT:
			_choose()
	elif key == KEY_F:
		_go_home()
	elif event.is_action_pressed(&"extra"):
		_turn_card()
	elif event.is_action_pressed(&"fire"):
		_choose()
	else:
		var across := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
		var down := int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward"))
		if across != 0:
			_at.x = posmod(_at.x + across, 13)
			_at.y = 99
			_point()
		elif down != 0:
			_step_down(down)


## Up and down go through a column's open cards, then between the two rows.
func _step_down(down: int) -> void:
	if _at.x < COLUMNS:
		if down > 0:
			_at = Vector2i(COLUMNS + [0, 1, 3, 4, 5, 6][_at.x], 99)
	else:
		var next := _at.y + down
		if next < shut[_at.x - COLUMNS] or piles[_at.x].is_empty():
			_at = Vector2i([STOCK, WASTE, WASTE, 2, 3, 4, 5][_at.x - COLUMNS], 99) if down < 0 else _at
		else:
			_at.y = next
	_point()


func _under(point: Vector2) -> Vector2i:
	var camera := get_viewport().get_camera_3d()
	var plane := Plane(global_basis.y.normalized(), to_global(Vector3(0, TOP, 0)))
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(point), camera.project_ray_normal(point))
	if hit == null:
		return Vector2i(-1, -1)
	var local := to_local(hit)
	for pile: int in 13:
		for i: int in range(maxi(piles[pile].size(), 1) - 1, -1, -1):
			var away := local - _place(pile, i)
			if absf(away.x) < CARD.x / 2.0 + 0.004 and absf(away.z) < CARD.y / 2.0 + 0.002:
				return Vector2i(pile, i)
	return Vector2i(-1, -1)


func _choose() -> void:
	if _at.x == STOCK:
		_turn_card()
		return
	if _picked.x >= 0:
		var from := _picked
		_picked = Vector2i(-1, -1)
		if move(from, _at.x):
			_after_move()
			return
		if from.x == _at.x:
			_show()
			_point()
			return
	if can_lift(_at):
		_picked = _at
		sound("page", Vector3(0, TOP, 0), -20.0, 1.7)
	_show()
	_point()


func _turn_card() -> void:
	_picked = Vector2i(-1, -1)
	if turn_stock():
		sound("penthouse_card", Vector3(0, TOP, 0), -12.0, randf_range(0.95, 1.08))
	_show()
	_point()


func _go_home() -> void:
	_picked = Vector2i(-1, -1)
	if _at.x != STOCK and (_at.x < HOME or _at.x >= COLUMNS) and _send_home(_at.x):
		_after_move()
	else:
		_show()


func _after_move() -> void:
	sound("penthouse_card", Vector3(0, TOP, 0), -9.0, randf_range(0.95, 1.08))
	_at.y = 99
	_show()
	_point()
	if is_won():
		wins += 1
		Captions.say(self, "It came out. A.V. used to write down the date." if wins == 1 else "It came out again.")
		fact("penthouse.solitaire")
