class_name CasinoKenoDesk
extends Prop
## A place to write keno tickets: the arm of a lounge chair, or the slope of the counter. The
## numbers are marked with a black crayon by hand: draw on the paper with the mouse, or move
## with the keys and press Space. At the counter the ticket is handed in and stamped at once, and
## the camera looks up for the game. A ticket written in a chair is carried to the counter.

@export var at_counter := false
## The middle of the paper, from the prop's origin.
@export var pad: Array = [0.0, 1.03, -0.1]
@export var slope := 0.0 ## Degrees, tilted toward the player.
@export var pad_yaw := 0.0

var paper: CasinoKenoPaper
var cursor := 34
var last: Dictionary = {}

var _station: PropStation
var _crayon: Node3D
var _home := Transform3D.IDENTITY # The paper's place.
var _view := Transform3D.IDENTITY
var _drawing := false
var _watching := false
var _tween: Tween


func _ready() -> void:
	_home = Transform3D(Basis(Vector3.UP, deg_to_rad(pad_yaw)) * Basis(Vector3.RIGHT, deg_to_rad(slope)), Vector3(pad[0], pad[1], pad[2]))
	# The paper lies to the left, so that the choices beside it cover nothing.
	var eye := _home * Vector3(0.19, 0.275, 0.09)
	_station = station("Write a keno ticket", "", Vector3(0.3, 0.12, 0.3), _home.origin + Vector3(0, 0.05, 0), eye, _home * Vector3(0.19, 0, 0))
	CasinoKenoKit.face(_station, deg_to_rad(pad_yaw))
	_station.wants_mouse = true
	_station.field_of_view = 55.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)
	_view = _station.view.transform
	_crayon = pivot(Vector3.ZERO)
	var wax := lathe([Vector2(0.0001, 0), Vector2(0.0012, 0), Vector2(0.0042, 0.009), Vector2(0.0042, 0.075), Vector2(0.0001, 0.075)], Vector3.ZERO, "#1b191d r0.5", _crayon)
	cylinder(0.0045, 0.045, Vector3(0, 0.042, 0), "#c8452f r0.7", wax)
	_crayon.hide()
	remember()
	set_process(false)


func parlor() -> CasinoKenoParlor:
	return get_tree().get_first_node_in_group(CasinoKenoParlor.GROUP) as CasinoKenoParlor if is_inside_tree() else null


func capture() -> Dictionary:
	return {"last": last}


func restore(state: Dictionary) -> void:
	last = (state.get("last", {}) as Dictionary).duplicate(true)


func _begin() -> void:
	Casino.stake(self)
	_crayon.show()
	_new_paper()
	_watching = false
	_station.view.transform = _view
	var house := parlor()
	if house != null and house.is_drawing():
		watch()
	else:
		_offer()


func _end() -> void:
	Captions.offer(self, [])
	_drawing = false
	_watching = false
	set_process(false)
	_station.view.transform = _view
	if paper != null:
		paper.queue_free()
		paper = null
	_crayon.hide()


func _new_paper() -> void:
	if paper != null:
		paper.queue_free()
	paper = CasinoKenoPaper.new()
	paper.transform = _home
	add_child(paper)
	paper.cursor = cursor
	sound("page", _home.origin, -14.0, 1.2)
	_point_crayon(CasinoKenoPaper.place(cursor))


func _choices() -> Array[String]:
	var made: Array[String] = ["Hand it in,  %d chips" % paper.price if at_counter else "Take it to the counter", "Pick for me", "Bet %d instead" % _next_price()]
	var house := parlor()
	if not last.is_empty():
		made.append("Last ticket again")
	if house != null and (at_counter or not house.tickets.is_empty()):
		made.append("Start the game" + (",  %d in" % house.tickets.size() if not house.tickets.is_empty() else ""))
	return made


func _next_price() -> int:
	return CasinoKenoPaper.PRICES[(CasinoKenoPaper.PRICES.find(paper.price) + 1) % CasinoKenoPaper.PRICES.size()]


func _offer() -> void:
	if not _station.in_use():
		return
	Captions.offer(self, _choices())
	var marked := paper.strokes.size() if paper != null else 0
	if marked == 0:
		_station.say_hint("Mark 1 to 10 numbers with the mouse, or [W] [A] [S] [D] and [Space]      Chips: %d" % Casino.chips(self))
	else:
		_station.say_hint("%s      Chips: %d" % [pays_line(marked, paper.price), Casino.chips(self)])


## What a ticket with so many numbers pays, in words.
static func pays_line(marked: int, price: int) -> String:
	var pays: Dictionary = CasinoKenoPaper.PAYS.get(marked, {})
	var parts := PackedStringArray()
	for caught: int in pays:
		parts.append("%d pays %d" % [caught, CasinoKenoPaper.pays(marked, caught, price)])
	return "%d marked. Catching %s." % [marked, ", ".join(parts)]


func _on_pressed(event: InputEvent) -> void:
	if _watching:
		var house := parlor()
		if house != null and event.is_action_pressed(&"fire"):
			house.hurry()
		return
	if paper == null:
		return
	if event is InputEventMouse:
		_mouse(event as InputEventMouse)
		return
	var picked := Captions.picked(event)
	var able := _choices()
	if picked >= 0 and picked < able.size():
		choose(able[picked])
		return
	var step := Vector2i(int(event.is_action_pressed(&"right", true)) - int(event.is_action_pressed(&"left", true)), int(event.is_action_pressed(&"back", true)) - int(event.is_action_pressed(&"forward", true)))
	if step != Vector2i.ZERO:
		var column := posmod((cursor - 1) % 10 + step.x, 10)
		var row := posmod((cursor - 1) / 10 + step.y, 8)
		_move_to(row * 10 + column + 1)
	elif event.is_action_pressed(&"fire"):
		mark(cursor)


func choose(what: String) -> void:
	if what.begins_with("Hand"):
		hand_in()
	elif what.begins_with("Take"):
		take()
	elif what.begins_with("Pick"):
		paper.pick(paper.strokes.size() if not paper.strokes.is_empty() else CasinoKenoPaper.MOST)
		sound("casino_keno_crayon", _home.origin, -8.0)
		_offer()
	elif what.begins_with("Bet"):
		paper.price = _next_price()
		paper.redraw()
		sound("casino_keno_crayon", _home.origin, -12.0, 1.3)
		_offer()
	elif what.begins_with("Last"):
		paper.read(last)
		sound("casino_keno_crayon", _home.origin, -8.0)
		_offer()
	elif what.begins_with("Start"):
		var house := parlor()
		if at_counter:
			house.call_game()
			watch()
		else:
			_station.leave()
			house.call_game()


func mark(number: int, line := PackedVector2Array()) -> void:
	if not paper.mark(number, line):
		Captions.say(self, "Ten is the most a ticket can hold.", 2.5)
		return
	sound("casino_keno_crayon", _home * CasinoKenoPaper.place(number), -8.0, randf_range(0.9, 1.15))
	_offer()


func hand_in() -> bool:
	var house := parlor()
	if paper.strokes.is_empty():
		Captions.say(self, "Mark at least one number first.", 2.5)
		return false
	if house == null or not house.hand_in(paper.write_down()):
		return false
	last = paper.write_down()
	_new_paper()
	_offer()
	return true


func take() -> void:
	if paper.strokes.is_empty():
		Captions.say(self, "Mark at least one number first.", 2.5)
		return
	last = paper.write_down()
	var by := _station.player
	_station.leave()
	Hands.of(by).take(held(last))


## A written ticket to carry.
static func held(ticket: Dictionary) -> Held:
	var made := Held.new(&"casino_keno_ticket", "Keno ticket, %d marked" % (ticket.marks as Array).size(), Vector3(0.17, 0.01, 0.21))
	made.data = ticket
	made.verb = "Read"
	made.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.25, 0)), Vector3(0.17, -0.17, -0.38))
	made.mass = 0.02
	var sheet := CasinoKenoPaper.new()
	made.add_child(sheet)
	sheet.read(ticket)
	made.on_use = func(player: Player) -> void:
		Captions.say(player, "Marked: %s. %d chips. It goes in at the keno counter." % [", ".join((ticket.marks as Array).map(func(number: Variant) -> String: return str(int(number)))), int(ticket.price)], 4.0)
	return made


## Looks up at the blower and the board until the game is over.
func watch() -> void:
	_watching = true
	Captions.offer(self, [])
	_station.say_hint("[Space]  Hurry the balls      [Esc]  Step away")
	_look(parlor().watch_view(), 0.9)
	set_process(true)


func _process(_delta: float) -> void:
	var house := parlor()
	if _watching and (house == null or not house.is_busy()):
		_watching = false
		set_process(false)
		Casino.stake(self)
		_look(_station.global_transform * _view, 0.7)
		_offer()


func _look(to: Transform3D, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	var from := _station.view.global_transform
	_tween = create_tween()
	_tween.tween_method(func(share: float) -> void: _station.aim(from.interpolate_with(to, smoothstep(0.0, 1.0, share))), 0.0, 1.0, seconds)


func _mouse(event: InputEventMouse) -> void:
	var camera := get_viewport().get_camera_3d()
	var plane := Plane(global_transform.basis * _home.basis.y, global_transform * _home.origin)
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(event.position), camera.project_ray_normal(event.position))
	if hit == null:
		return
	var on: Vector3 = (global_transform * _home).affine_inverse() * (hit as Vector3)
	var at := (Vector2(on.x / CasinoKenoPaper.SIZE.x, on.z / CasinoKenoPaper.SIZE.y) + Vector2.ONE * 0.5) * Vector2(CasinoKenoPaper.PIXELS)
	draw_at(at, event)


## The crayon at a point of the paper, pressed or not.
func draw_at(at: Vector2, event: InputEvent) -> void:
	_point_crayon(CasinoKenoPaper.on_paper(at.clamp(Vector2.ZERO, Vector2(CasinoKenoPaper.PIXELS))))
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_drawing = true
			paper.live = PackedVector2Array([at])
		elif _drawing:
			_drawing = false
			_lift()
	elif _drawing and at.distance_to(paper.live[-1]) > 5.0:
		if paper.live.size() == 1:
			sound("casino_keno_crayon", _home.origin, -10.0, randf_range(0.9, 1.1))
		paper.live.append(at)
		paper.redraw()
	elif not _drawing:
		var number := CasinoKenoPaper.number_at(at)
		if number > 0 and number != cursor:
			cursor = number
			paper.cursor = number
			paper.redraw()


## The line is done: it marks whichever number most of it is on.
func _lift() -> void:
	var line := paper.live
	paper.live = PackedVector2Array()
	var counts: Dictionary[int, int] = {}
	for spot: Vector2 in line:
		var number := CasinoKenoPaper.number_at(spot)
		if number > 0:
			counts[number] = counts.get(number, 0) + 1
	if counts.is_empty():
		paper.redraw()
		return
	var best: int = counts.keys()[0]
	for number: int in counts:
		if counts[number] > counts[best]:
			best = number
	mark(best, line)


func _move_to(number: int) -> void:
	cursor = number
	paper.cursor = number
	paper.redraw()
	_point_crayon(CasinoKenoPaper.place(number))


func _point_crayon(at: Vector3) -> void:
	_crayon.transform = _home * Transform3D(Basis.from_euler(Vector3(0.75, 0, -0.55)), at)
