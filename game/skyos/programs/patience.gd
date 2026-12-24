extends SkyProgram
## Klondike solitaire, one card at a time. Cards are numbers from 0 to 51: 13
## each of spades, hearts, clubs and diamonds.

const CARD := Vector2(98, 136)
const GAP := 16.0
const TOP := 14.0
const LOWER := 172.0 # Where the seven columns begin.
const RANKS: Array[String] = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
const RED_INK := Color("b8392c")

## Every card is in one of these. `face_down` counts the face-down cards at the top of each column.
var stock: Array = []
var waste: Array = []
var homes: Array = [[], [], [], []]
var columns: Array = [[], [], [], [], [], [], []]
var face_down: Array = [0, 0, 0, 0, 0, 0, 0]
var is_won := false

var _undo: Array[Array] = []
var _moving: Array = [] # Cards in the hand.
var _moving_from: Array = []
var _hold := Vector2.ZERO
var _pointer := Vector2.ZERO
var _finishing := false
var _wait := 0.0
var _face := Control.new()
var _words: Label


func _build() -> void:
	focus_mode = Control.FOCUS_ALL
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	fill(column)
	var felt := SkyLook.panel(Color("14332f"))
	felt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(felt)
	_face.name = "Table"
	_face.draw.connect(_paint)
	_face.gui_input.connect(_on_table)
	felt.add_child(_face)
	var foot := SkyLook.panel(SkyLook.PANEL, 0, 12, 7)
	column.add_child(foot)
	var row := strip()
	foot.add_child(row)
	row.add_child(SkyLook.button("New deal", deal))
	row.add_child(SkyLook.button("Undo", undo))
	row.add_child(SkyLook.button("Send home", send_all_home))
	_words = SkyLook.label("", 20, SkyLook.DIM, SkyLook.PLAIN)
	row.add_child(_words)
	set_process(false)
	deal()


func _take_keys() -> void:
	grab_focus()


func deal() -> void:
	stock = range(52)
	stock.shuffle()
	waste = []
	homes = [[], [], [], []]
	columns = []
	face_down = []
	for i: int in 7:
		columns.append(stock.slice(0, i + 1))
		stock = stock.slice(i + 1)
		face_down.append(i)
	_undo.clear()
	_moving = []
	is_won = false
	_say()


func undo() -> void:
	if _undo.is_empty() or is_won:
		return
	var last: Array = _undo.pop_back()
	stock = last[0]
	waste = last[1]
	homes = last[2]
	columns = last[3]
	face_down = last[4]
	_say()


## Turns the next card, or turns the pile over again.
func turn() -> void:
	if stock.is_empty() and waste.is_empty():
		return
	_remember()
	if stock.is_empty():
		stock = waste
		stock.reverse()
		waste = []
	else:
		waste.append(stock.pop_back())
	os.sound("card", -14.0, randf_range(0.92, 1.08))
	_say()


func can_go_home(card: int) -> bool:
	return (homes[card / 13] as Array).size() == card % 13


func can_stack(card: int, column: int) -> bool:
	var pile: Array = columns[column]
	if pile.is_empty():
		return card % 13 == 12
	var on: int = pile.back()
	return on % 13 == card % 13 + 1 and _is_red(on) != _is_red(card)


## Sends one card home if it may go. False if nothing moved.
func send_home(from: Array) -> bool:
	if from.is_empty() or not can_go_home(from.back()):
		return false
	_remember()
	var card: int = from.pop_back()
	(homes[card / 13] as Array).append(card)
	os.sound("card", -14.0, randf_range(1.05, 1.2))
	_settle()
	return true


## Sends cards home one after another until none can go.
func send_all_home() -> void:
	_finishing = true
	set_process(true)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.1
	if _finishing:
		for pile: Array in [waste] + columns:
			if send_home(pile):
				return
	_finishing = false
	set_process(false)


func _is_red(card: int) -> bool:
	return card / 13 % 2 == 1


func _remember() -> void:
	_undo.append([stock.duplicate(), waste.duplicate(), homes.duplicate(true), columns.duplicate(true), face_down.duplicate()])


## Turns up bare cards and looks for the end of the game.
func _settle() -> void:
	for i: int in 7:
		face_down[i] = mini(face_down[i], maxi(0, (columns[i] as Array).size() - 1))
	if not is_won and homes.all(func(home: Array) -> bool: return home.size() == 13):
		is_won = true
		memory()["won"] = int(memory().get("won", 0)) + 1
		os.sound("right", -12.0)
	_say()


func _say() -> void:
	var won := int(memory().get("won", 0))
	_words.text = "The desk is clear.  " if is_won else ""
	_words.text += "Games won: %d      Space turns a card." % won
	_face.queue_redraw()


func _place(across: int, y: float) -> Vector2:
	var wide := 7 * CARD.x + 6 * GAP
	return Vector2((_face.size.x - wide) / 2.0 + across * (CARD.x + GAP), y)


## Where a card in a column lies. Long columns close up to fit.
func _in_column(column: int, index: int) -> Vector2:
	var shut: int = face_down[column]
	var up := (columns[column] as Array).size() - shut
	var room := _face.size.y - LOWER - CARD.y - 8 - shut * 11.0
	var spread := minf(31.0, room / maxf(1.0, up - 1))
	return _place(column, LOWER + mini(index, shut) * 11.0 + maxi(0, index - shut) * spread)


func _on_table(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	_pointer = (event as InputEventMouse).position
	if event is InputEventMouseMotion:
		if not _moving.is_empty():
			_face.queue_redraw()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		if event.pressed:
			_pick_up(event.double_click)
		else:
			_put_down()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		send_all_home()


func _pick_up(twice: bool) -> void:
	if Rect2(_place(0, TOP), CARD).has_point(_pointer):
		turn()
		return
	if not waste.is_empty() and Rect2(_place(1, TOP), CARD).has_point(_pointer):
		if not (twice and send_home(waste)):
			_lift(waste, waste.size() - 1, _place(1, TOP))
		return
	for i: int in 4:
		var home: Array = homes[i]
		if not home.is_empty() and Rect2(_place(3 + i, TOP), CARD).has_point(_pointer):
			_lift(home, home.size() - 1, _place(3 + i, TOP))
			return
	for i: int in 7:
		var pile: Array = columns[i]
		for index: int in range(pile.size() - 1, face_down[i] - 1, -1):
			if Rect2(_in_column(i, index), CARD).has_point(_pointer):
				if not (twice and index == pile.size() - 1 and send_home(pile)):
					_lift(pile, index, _in_column(i, index))
				return


func _lift(pile: Array, index: int, at: Vector2) -> void:
	_moving = pile.slice(index)
	_moving_from = pile
	_hold = _pointer - at
	_face.queue_redraw()


## Drops the cards in the hand on the nearest pile that will have them.
func _put_down() -> void:
	if _moving.is_empty():
		return
	var middle := _pointer - _hold + CARD / 2.0
	var card: int = _moving[0]
	var onto: Array = _moving_from
	var nearest := 110.0
	if _moving.size() == 1 and can_go_home(card):
		var away := middle.distance_to(_place(3 + card / 13, TOP) + CARD / 2.0)
		if away < nearest:
			nearest = away
			onto = homes[card / 13]
	for i: int in 7:
		if is_same(columns[i], _moving_from) or not can_stack(card, i):
			continue
		var bottom := _in_column(i, maxi(0, (columns[i] as Array).size() - 1)) + CARD / 2.0
		var away := absf(middle.x - bottom.x) + maxf(0.0, absf(middle.y - bottom.y) - CARD.y * 0.8)
		if away < nearest:
			nearest = away
			onto = columns[i]
	if not is_same(onto, _moving_from):
		_remember()
		_moving_from.resize(_moving_from.size() - _moving.size())
		onto.append_array(_moving)
		os.sound("card", -13.0, randf_range(0.92, 1.08))
	_moving = []
	_moving_from = []
	_settle()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	match (event as InputEventKey).keycode:
		KEY_SPACE, KEY_D:
			turn()
		KEY_A, KEY_ENTER:
			send_all_home()
		KEY_U, KEY_Z, KEY_BACKSPACE:
			undo()
		KEY_N:
			deal()
		_:
			return
	accept_event()


func _paint() -> void:
	_slot(_place(0, TOP))
	if stock.is_empty():
		_face.draw_arc(_place(0, TOP) + CARD / 2.0, 20, 0.6, TAU, 32, Color(1, 1, 1, 0.3), 4.0, true)
	else:
		_back(_place(0, TOP))
	_slot(_place(1, TOP))
	var in_hand := _moving.size() if is_same(_moving_from, waste) else 0
	if waste.size() > in_hand:
		_card(waste[waste.size() - 1 - in_hand], _place(1, TOP))
	for i: int in 4:
		var at := _place(3 + i, TOP)
		_slot(at)
		var home: Array = homes[i]
		var left := home.size() - (_moving.size() if is_same(_moving_from, home) else 0)
		if left > 0:
			_card(home[left - 1], at)
		else:
			_suit(i, at + CARD / 2.0, 20, Color("2f4b46"))
	for i: int in 7:
		_slot(_place(i, LOWER))
		var pile: Array = columns[i]
		var left := pile.size() - (_moving.size() if is_same(_moving_from, pile) else 0)
		for index: int in left:
			if index < face_down[i]:
				_back(_in_column(i, index))
			else:
				_card(pile[index], _in_column(i, index))
	for index: int in _moving.size():
		_card(_moving[index], _pointer - _hold + Vector2(0, index * 31.0), true)


func _slot(at: Vector2) -> void:
	_face.draw_style_box(SkyLook.box(Color(0, 0, 0, 0.18), 8, 0, 0, Color(1, 1, 1, 0.13)), Rect2(at, CARD))


func _back(at: Vector2) -> void:
	_face.draw_style_box(SkyLook.box(SkyLook.INK, 8, 0, 0, Color("54607a")), Rect2(at, CARD))
	_face.draw_style_box(SkyLook.box(SkyLook.RAISED, 5), Rect2(at + Vector2(5, 5), CARD - Vector2(10, 10)))
	SkyOS.paint_mark(_face, at + CARD / 2.0 - Vector2(20, 26), 50)


func _card(card: int, at: Vector2, lifted := false) -> void:
	var paper := SkyLook.box(Color("fbf6ea"), 8, 0, 0, Color("8d8a80"))
	if lifted:
		paper.shadow_color = Color(0, 0, 0, 0.35)
		paper.shadow_size = 8
		paper.shadow_offset = Vector2(0, 5)
	_face.draw_style_box(paper, Rect2(at, CARD))
	var ink := RED_INK if _is_red(card) else SkyLook.PAPER_INK
	var rank := card % 13
	var suit := card / 13
	SkyLook.write(_face, RANKS[rank], at + Vector2(9, -1), 40, 30, ink, "sign")
	_suit(suit, at + Vector2(CARD.x - 19, 18), 9, ink)
	if rank > 9:
		var frame := Rect2(at + Vector2(20, 40), CARD - Vector2(40, 56))
		_face.draw_style_box(SkyLook.box(Color(SkyLook.AMBER, 0.28), 4, 0, 0, SkyLook.DEEP_AMBER), frame)
		var wide := SkyLook.text_width(RANKS[rank], 56, "deco")
		SkyLook.write(_face, RANKS[rank], frame.get_center() - Vector2(wide / 2.0, 36), 80, 56, ink, "deco")
	else:
		_suit(suit, at + Vector2(CARD.x / 2.0, 84), 25, ink)


func _suit(suit: int, at: Vector2, size_of: float, color: Color) -> void:
	var points := PackedVector2Array()
	match suit:
		0, 1: # A heart, or one upside down with a stalk.
			var way := -1.0 if suit == 0 else 1.0
			for i: int in 40:
				var turn_by := TAU * i / 40.0
				points.append(at + Vector2(pow(sin(turn_by), 3.0) * 16.0,
						-way * (13.0 * cos(turn_by) - 5.0 * cos(2 * turn_by) - 2.0 * cos(3 * turn_by) - cos(4 * turn_by)) - (2.0 if suit == 0 else 0.0)) / 16.0 * size_of)
			_face.draw_colored_polygon(points, color)
		2:
			for leaf: Vector2 in [Vector2(0, -0.5), Vector2(-0.5, 0.18), Vector2(0.5, 0.18)]:
				_face.draw_circle(at + leaf * size_of, size_of * 0.46, color, true, -1.0, true)
			_face.draw_circle(at, size_of * 0.25, color)
		3:
			for corner: Vector2 in [Vector2(0, -1.05), Vector2(0.78, 0), Vector2(0, 1.05), Vector2(-0.78, 0)]:
				points.append(at + corner * size_of)
			_face.draw_colored_polygon(points, color)
	if suit % 2 == 0:
		_face.draw_colored_polygon(PackedVector2Array([at + Vector2(0, 0.1) * size_of, at + Vector2(0.32, 1.02) * size_of,
				at + Vector2(-0.32, 1.02) * size_of]), color)
