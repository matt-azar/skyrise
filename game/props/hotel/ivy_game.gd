class_name HotelIvyGame
extends ArcadeGame
## The game on Ivy's portable set, which is on no machine downstairs. Find the
## elevator on each floor before the lamp goes out. From the fourth floor on
## there is a second lamp, which always gets there first.

const GRID := Vector2i(15, 11)
const CELL := 14
const TOP := Vector2(7, 40)
const FULL := 60.0
const SPEED := 5.2 # Cells a second.

var _open: Dictionary = {} # Cell to an array of ways out.
var _floor := 0
var _lamp := FULL
var _cell := Vector2i.ZERO
var _next := Vector2i.ZERO
var _along := 0.0
var _bulbs: Array[Vector2i] = []
var _exit := Vector2i.ZERO
var _friend := Vector2i(-1, -1)
var _path: Array[Vector2i] = []
var _friend_clock := 0.0
var _words := ""
var _words_left := 0.0


func _setup() -> void:
	size = Vector2i(224, 210)
	title = "UPSTAIRS"
	controls = ["W A S D  WALK", "FIND THE ELEVATOR"]
	ink = Color("ffd27a")
	paper = Color("0c0a12")
	par = 0


func _start() -> void:
	_floor = 0
	_lamp = FULL
	_climb()


func _climb() -> void:
	_floor += 1
	_lamp = minf(_lamp + 22.0, FULL)
	_open.clear()
	var stack: Array[Vector2i] = [Vector2i(0, GRID.y - 1)]
	_open[stack[0]] = []
	while not stack.is_empty():
		var here := stack[-1]
		var ways: Array[Vector2i] = []
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var there := here + way
			if there.x >= 0 and there.y >= 0 and there.x < GRID.x and there.y < GRID.y and not _open.has(there):
				ways.append(way)
		if ways.is_empty():
			stack.pop_back()
			continue
		var chosen: Vector2i = ways.pick_random()
		_join(here, here + chosen)
		stack.append(here + chosen)
	for i: int in 9: # A few loops, so there is more than one way round.
		var here := Vector2i(randi_range(0, GRID.x - 2), randi_range(0, GRID.y - 1))
		_join(here, here + Vector2i.RIGHT)
	_cell = Vector2i(0, GRID.y - 1)
	_next = _cell
	_along = 0.0
	_exit = Vector2i(GRID.x - 1, randi_range(0, GRID.y / 2))
	_bulbs.clear()
	for i: int in 3:
		_bulbs.append(Vector2i(randi_range(2, GRID.x - 2), randi_range(0, GRID.y - 2)))
	_friend = Vector2i(-1, -1)
	if _floor >= 4:
		_friend = Vector2i(GRID.x / 2, GRID.y / 2)
		_path = _way_between(_friend, _exit)
	_words = "FLOOR %d" % _floor
	if _floor == 4:
		_words = "SOMEBODY IS HERE"
	_words_left = 1.6


## It has no table of scores on the wall, but it does remember.
func bank_score() -> void:
	if score <= 0:
		return
	scores.append(score)
	scores.sort()
	scores.reverse()
	scores.resize(mini(scores.size(), KEPT))
	scores_changed.emit(scores)


func _join(a: Vector2i, b: Vector2i) -> void:
	for pair: Array in [[a, b - a], [b, a - b]]:
		var ways: Array = _open.get_or_add(pair[0], [])
		if not ways.has(pair[1]):
			ways.append(pair[1])


func _way_between(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var came: Dictionary = {to: to}
	var edge: Array[Vector2i] = [to]
	while not edge.is_empty() and not came.has(from):
		var here: Vector2i = edge.pop_front()
		for way: Vector2i in _open[here]:
			if not came.has(here + way):
				came[here + way] = here
				edge.append(here + way)
	var path: Array[Vector2i] = []
	var at := from
	while at != to and came.has(at):
		at = came[at]
		path.append(at)
	return path


func _tick() -> void:
	_words_left -= TICK
	_lamp -= TICK * (1.0 + _floor * 0.12)
	if _lamp <= 0.0:
		sound(ArcadeSound.tone(300, 60, 0.7, ArcadeSound.Wave.SAW))
		finish_game()
		return
	if _along > 0.0:
		_along += TICK * SPEED
		if _along >= 1.0:
			_cell = _next
			_along = 0.0
			_arrive()
	if _along == 0.0 and stick.length() > 0.4:
		var way := Vector2i(int(signf(stick.x)), 0) if absf(stick.x) > absf(stick.y) else Vector2i(0, int(signf(stick.y)))
		if (_open[_cell] as Array).has(way):
			_next = _cell + way
			_along = 0.001
	_friend_clock -= TICK
	if _friend_clock <= 0.0 and not _path.is_empty():
		_friend_clock = 0.42
		# It waits at a corner until you are near enough to follow.
		if Vector2(_friend - _cell).length() < 6.5 or _path.size() > 14:
			_friend = _path.pop_front()


func _arrive() -> void:
	if _bulbs.has(_cell):
		_bulbs.erase(_cell)
		_lamp = minf(_lamp + 14.0, FULL)
		score += 50
		sound(ArcadeSound.tone(520, 780, 0.12))
	if _cell == _exit:
		score += 100 * _floor + int(_lamp)
		sound(ArcadeSound.tone(390, 1040, 0.3))
		_climb()


func _spot(cell: Vector2) -> Vector2:
	return TOP + (cell + Vector2.ONE * 0.5) * CELL


func _paint() -> void:
	var me := _spot(Vector2(_cell).lerp(Vector2(_next), _along))
	var reach := lerpf(26.0, 74.0, _lamp / FULL)
	for cell: Vector2i in _open:
		var middle := _spot(cell)
		var light := clampf(1.0 - middle.distance_to(me) / reach, 0.0, 1.0)
		if _friend.x >= 0:
			light = maxf(light, clampf(1.0 - middle.distance_to(_spot(_friend)) / 30.0, 0.0, 1.0) * 0.8)
		if light <= 0.0:
			continue
		var wall := Color("ffb45c") * Color(1, 1, 1, light)
		draw_rect(Rect2(middle - Vector2.ONE * CELL / 2.0, Vector2.ONE * CELL), Color(0.25, 0.13, 0.12, light * 0.7))
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not (_open[cell] as Array).has(way):
				var side := middle + Vector2(way) * CELL / 2.0
				var along := Vector2(way.y, way.x) * CELL / 2.0
				draw_line(side - along, side + along, wall, 1.0)
		if _bulbs.has(cell):
			draw_circle(middle, 2.0, Color(1, 1, 0.7, light))
	var pulse := 0.55 + 0.45 * sin(clock * 4.0)
	draw_rect(Rect2(_spot(_exit) - Vector2(4, 5), Vector2(8, 10)), Color(0.4, 0.9, 0.8, pulse), false, 1.0)
	draw_circle(me, 3.0, Color("fff2c0"))
	if _friend.x >= 0:
		draw_circle(_spot(_friend), 3.0, Color("ff8ab0"))
	text("FLOOR %d" % _floor, Vector2(8, 10), ink)
	text(str(score), Vector2(size.x - 8, 10), Color.WHITE, 1.0, 1.0)
	draw_rect(Rect2(8, 24, (size.x - 16) * _lamp / FULL, 3), ink)
	if _words_left > 0.0:
		draw_rect(Rect2(0, 96, size.x, 20), Color(0, 0, 0, 0.7))
		text(_words, Vector2(size.x / 2.0, 102), ink, 1.0, 0.5)


func _paint_title() -> void:
	for i: int in 9: # Lit windows, one going out at a time.
		var on := fmod(clock * 0.5 + i * 0.37, 3.0) < 2.4
		draw_rect(Rect2(40 + (i % 9) * 17, 74, 8, 12), Color("ffd27a") if on else Color("2a2230"))
	text("NOBODY HAS PLAYED" if scores.is_empty() else "YOUR BEST  %d" % scores[0], Vector2(size.x / 2.0, 104), Color("a9b0c0"), 1.0, 0.5)
	if not scores.is_empty():
		text("IVY WAS WATCHING", Vector2(size.x / 2.0, 118), Color("ff8ab0"), 1.0, 0.5)
