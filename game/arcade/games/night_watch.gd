extends ArcadeGame
## A maze in the dark. Light every lamp on the floor while shades hunt you and
## snuff the lamps out again. The flashlight stops a shade cold.

const TILE := 16
const GRID := Vector2i(15, 17)
const TOP := 24
const WALK := 1.35 # Dots a tick.
const STUN_SECONDS := 4.0
const WAYS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

enum Kind {HUNTER, SNUFFER, STALKER, WANDERER}

const TINTS: Array[Color] = [Color("c23b4a"), Color("7d5fd0"), Color("c9c4b4"), Color("4f9a8a")]
const GUARD := ["..bb", ".bbb", ".kkk", "..NN", "..Nk", "..NN", ".bbb", "bbbY", "N.bb", "..bb", "..b.", ".kk."]
const SHADE := ["..xx", ".xxx", ".xkk", ".xWk", ".xkk", "..xx", ".xxx", "xxxx", "x.xx", "x.xx", "..xx", "..x.", "..x.", ".x.."]

class Walker:
	var tile := Vector2i.ZERO
	var way := Vector2i.ZERO
	var moved := 0.0 # Dots from `tile` towards `tile + way`.
	var kind := Kind.HUNTER
	var stunned := 0.0
	var home := Vector2i.ZERO
	var waits := 0.0

	func place() -> Vector2:
		return Vector2(tile * TILE) + Vector2(way) * moved + Vector2(8, 8 + TOP)

var _open: Dictionary[Vector2i, bool] = {}
var _lamps: Dictionary[Vector2i, bool] = {} # Place, and whether it is lit.
var _cells: Dictionary[Vector2i, bool] = {} # Batteries on the floor.
var _guard := Walker.new()
var _facing := Vector2i.RIGHT
var _shades: Array[Walker] = []
var _battery := 1.0
var _beam: Array[Vector2i] = []
var _lives := 3
var _floor := 0
var _pause := 0.0
var _caught := false
var _cleared := false
var _streak := 0
var _next_life := 15000
var _looks: Array[ImageTexture] = []
var _guard_look: ImageTexture
var _wall_tint := Color("3a4a8a")


func _setup() -> void:
	size = Vector2i(240, 320)
	title = "NIGHT WATCH"
	controls = ["W A S D  WALK", "SPACE  FLASHLIGHT"]
	ink = Color("8fd0ff")
	paper = Color("05060d")
	par = 21000
	_guard_look = PixelArt.texture(PixelArt.mirrored(GUARD))
	for tint: Color in TINTS:
		var rows := PixelArt.mirrored(SHADE).map(func(row: String) -> String: return row.replace("x", "p"))
		var picture := PixelArt.picture(rows)
		for x: int in picture.get_width():
			for y: int in picture.get_height():
				if picture.get_pixel(x, y) == PixelArt.COLORS["p"]:
					picture.set_pixel(x, y, tint.darkened(0.25))
		_looks.append(ImageTexture.create_from_image(picture))


func _start() -> void:
	_lives = 3
	_floor = 0
	_next_life = 15000
	_next_floor()


func _next_floor() -> void:
	_floor += 1
	_battery = 1.0
	_wall_tint = Color.from_hsv(fposmod(0.5 + _floor * 0.13, 1.0), 0.5, 0.75)
	_dig()
	_scatter()
	_gather()
	sound(ArcadeSound.tune([[196, 196, 0.15], [233, 233, 0.15], [294, 294, 0.3]], ArcadeSound.Wave.TRIANGLE, 0.7))


## A random maze, mirrored left to right, with every dead end opened up.
func _dig() -> void:
	_open.clear()
	var middle := GRID.x / 2
	var start := Vector2i(1, 1)
	var stack: Array[Vector2i] = [start]
	_open[start] = true
	while not stack.is_empty():
		var here: Vector2i = stack.back()
		var ways := WAYS.filter(func(way: Vector2i) -> bool:
				var next := here + way * 2
				return next.x > 0 and next.x <= middle and next.y > 0 and next.y < GRID.y - 1 and not _open.has(next))
		if ways.is_empty():
			stack.pop_back()
			continue
		var way: Vector2i = ways.pick_random()
		_open[here + way] = true
		_open[here + way * 2] = true
		stack.append(here + way * 2)
	for tile: Vector2i in _open.keys():
		_open[Vector2i(GRID.x - 1 - tile.x, tile.y)] = true
	# The two halves always meet: column 7 is dug from both sides.
	for x: int in range(1, GRID.x, 2):
		for y: int in range(1, GRID.y, 2):
			var tile := Vector2i(x, y)
			while _exits(tile).size() < 2:
				var shut := WAYS.filter(func(way: Vector2i) -> bool:
						return not _open.has(tile + way) and _inside(tile + way * 2))
				var way: Vector2i = shut.pick_random()
				_open[tile + way] = true
				_open[Vector2i(GRID.x - 1 - tile.x - way.x, tile.y + way.y)] = true


func _inside(tile: Vector2i) -> bool:
	return tile.x > 0 and tile.y > 0 and tile.x < GRID.x - 1 and tile.y < GRID.y - 1


func _exits(tile: Vector2i) -> Array[Vector2i]:
	return WAYS.filter(func(way: Vector2i) -> bool: return _open.has(tile + way))


func _scatter() -> void:
	_lamps.clear()
	_cells.clear()
	var spots: Array[Vector2i] = []
	for x: int in range(1, GRID.x, 2):
		for y: int in range(1, GRID.y, 2):
			spots.append(Vector2i(x, y))
	spots.shuffle()
	var door := Vector2i(7, 15)
	spots.erase(door)
	for i: int in mini(12 + _floor * 2, 26):
		_lamps[spots.pop_back()] = false
	for i: int in 3:
		_cells[spots.pop_back()] = true


func _gather() -> void:
	_pause = 1.6
	_caught = false
	_cleared = false
	_guard.tile = Vector2i(7, 15)
	_guard.way = Vector2i.ZERO
	_guard.moved = 0.0
	_facing = Vector2i.UP
	_beam.clear()
	_shades.clear()
	var corners: Array[Vector2i] = [Vector2i(1, 1), Vector2i(13, 1), Vector2i(7, 1), Vector2i(1, 7), Vector2i(13, 7), Vector2i(7, 7)]
	var kinds: Array[Kind] = [Kind.HUNTER, Kind.SNUFFER, Kind.STALKER, Kind.WANDERER, Kind.HUNTER, Kind.SNUFFER]
	for i: int in mini(2 + (_floor + 1) / 2, 6):
		var shade := Walker.new()
		shade.tile = corners[i]
		shade.home = corners[i]
		shade.kind = kinds[i]
		shade.waits = i * 1.2
		_shades.append(shade)


func _tick() -> void:
	if _pause > 0.0:
		_pause -= TICK
		if _pause <= 0.0:
			if _caught:
				if _lives <= 0:
					finish_game()
				else:
					_gather()
			elif _cleared:
				_next_floor()
		return
	_walk_guard()
	_shine()
	for shade: Walker in _shades:
		_walk_shade(shade)
		if shade.place().distance_to(_guard.place()) < 11:
			if shade.stunned > 0.0:
				_send_home(shade)
			else:
				_get_caught()
				return
	if score >= _next_life:
		_next_life += 20000
		_lives += 1
		sound(ArcadeSound.tune([[660, 660, 0.08], [880, 880, 0.08], [1320, 1320, 0.2]]))
	if _lamps.values().all(func(lit: bool) -> bool: return lit):
		_cleared = true
		_pause = 2.0
		score += 1000 + int(_battery * 1000)
		sound(ArcadeSound.tune([[392, 392, 0.12], [494, 494, 0.12], [587, 587, 0.12], [784, 784, 0.4]], ArcadeSound.Wave.TRIANGLE, 0.7))


func _walk_guard() -> void:
	var wanted := Vector2i.ZERO
	if absf(stick.x) > absf(stick.y):
		wanted = Vector2i(int(signf(stick.x)), 0)
	elif stick.y != 0.0:
		wanted = Vector2i(0, int(signf(stick.y)))
	if wanted != Vector2i.ZERO:
		if _guard.way == Vector2i.ZERO:
			_facing = wanted
			if _open.has(_guard.tile + wanted):
				_guard.way = wanted
		elif wanted == -_guard.way: # Turning back works anywhere.
			_guard.tile += _guard.way
			_guard.moved = TILE - _guard.moved
			_guard.way = wanted
			_facing = wanted
	if _guard.way == Vector2i.ZERO:
		return
	_guard.moved += WALK
	if _guard.moved < TILE:
		return
	_guard.tile += _guard.way
	_guard.moved -= TILE
	_arrive(_guard.tile)
	if wanted != Vector2i.ZERO and _open.has(_guard.tile + wanted):
		_guard.way = wanted
		_facing = wanted
	elif wanted == Vector2i.ZERO or not _open.has(_guard.tile + _guard.way):
		_guard.way = Vector2i.ZERO
		_guard.moved = 0.0


func _arrive(tile: Vector2i) -> void:
	if _lamps.has(tile) and not _lamps[tile]:
		_lamps[tile] = true
		score += 100
		sound(ArcadeSound.tune([[620, 620, 0.05], [930, 930, 0.12]], ArcadeSound.Wave.TRIANGLE, 0.6))
	if _cells.has(tile):
		_cells.erase(tile)
		_battery = 1.0
		score += 250
		sound(ArcadeSound.tone(300, 1200, 0.25, ArcadeSound.Wave.SQUARE, 0.35))


func _shine() -> void:
	_beam.clear()
	if not fire or _battery <= 0.0:
		_battery = minf(_battery + TICK * 0.012, 1.0)
		if _shades.all(func(shade: Walker) -> bool: return shade.stunned <= 0.0):
			_streak = 0
		return
	_battery = maxf(_battery - TICK * 0.28, 0.0)
	var tile := _guard.tile
	for i: int in 6:
		_beam.append(tile)
		tile += _facing
		if not _open.has(tile):
			break
	for shade: Walker in _shades:
		if shade.tile in _beam or shade.tile + shade.way in _beam:
			if shade.stunned <= 0.0:
				sound(ArcadeSound.tone(1500, 300, 0.3, ArcadeSound.Wave.SAW, 0.3))
			shade.stunned = STUN_SECONDS


func _walk_shade(shade: Walker) -> void:
	if shade.waits > 0.0:
		shade.waits -= TICK
		return
	if shade.stunned > 0.0:
		shade.stunned -= TICK
		return
	if shade.way == Vector2i.ZERO:
		shade.way = _choose_way(shade)
	var speed := minf(0.85 + _floor * 0.06, 1.3)
	if shade.kind == Kind.SNUFFER:
		speed *= 0.8
	shade.moved += speed
	if shade.moved >= TILE:
		shade.tile += shade.way
		shade.moved -= TILE
		if shade.kind == Kind.SNUFFER and _lamps.get(shade.tile, false):
			_lamps[shade.tile] = false
			sound(ArcadeSound.tone(400, 120, 0.25, ArcadeSound.Wave.TRIANGLE, 0.5))
		shade.way = _choose_way(shade)


func _choose_way(shade: Walker) -> Vector2i:
	var ways := _exits(shade.tile)
	if ways.size() > 1:
		ways.erase(-shade.way) # Shades only turn back when there is no other way.
	var goal := _guard.tile
	match shade.kind:
		Kind.WANDERER:
			return ways.pick_random()
		Kind.STALKER:
			goal = _guard.tile + _facing * 4
			while not _open.has(goal):
				goal -= _facing
		Kind.SNUFFER:
			var lit := _lamps.keys().filter(func(at: Vector2i) -> bool: return _lamps[at])
			if lit.is_empty():
				return ways.pick_random()
			lit.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
					return (a - shade.tile).length_squared() < (b - shade.tile).length_squared())
			goal = lit[0]
	var steps := _steps_to(goal)
	var best := ways[0]
	for way: Vector2i in ways:
		if steps.get(shade.tile + way, 999) < steps.get(shade.tile + best, 999):
			best = way
	return best


## How many steps every tile is from a goal.
func _steps_to(goal: Vector2i) -> Dictionary[Vector2i, int]:
	var steps: Dictionary[Vector2i, int] = {goal: 0}
	var queue: Array[Vector2i] = [goal]
	var next := 0
	while next < queue.size():
		var tile := queue[next]
		next += 1
		for way: Vector2i in WAYS:
			if _open.has(tile + way) and not steps.has(tile + way):
				steps[tile + way] = steps[tile] + 1
				queue.append(tile + way)
	return steps


func _send_home(shade: Walker) -> void:
	_streak += 1
	score += 200 * int(2 ** mini(_streak - 1, 4))
	shade.tile = shade.home
	shade.way = Vector2i.ZERO
	shade.moved = 0.0
	shade.stunned = 0.0
	shade.waits = 3.0
	sound(ArcadeSound.tone(200, 1600, 0.35, ArcadeSound.Wave.SQUARE, 0.35))


func _get_caught() -> void:
	_lives -= 1
	_caught = true
	_pause = 1.8
	_beam.clear()
	sound(ArcadeSound.tone(600, 50, 1.2, ArcadeSound.Wave.SAW, 0.5))


func _light_at(tile: Vector2i, guard_at: Vector2) -> float:
	var light := 0.3
	light += maxf(0.0, 1.0 - guard_at.distance_to(Vector2(tile * TILE) + Vector2(8, 8 + TOP)) / 52.0) * 0.6
	for lamp: Vector2i in _lamps:
		if _lamps[lamp]:
			light += maxf(0.0, 1.0 - (lamp - tile).length() / 2.8) * 0.55
	if tile in _beam:
		light += 0.9
	return minf(light, 1.0)


func _paint() -> void:
	var guard_at := _guard.place()
	for y: int in GRID.y:
		for x: int in GRID.x:
			var tile := Vector2i(x, y)
			var light := _light_at(tile, guard_at)
			var at := Vector2(tile * TILE) + Vector2(0, TOP)
			if _open.has(tile):
				var warm := Color("d8b878") if tile in _beam else Color("6a5a48")
				draw_rect(Rect2(at, Vector2(TILE, TILE)), Color("07080f").lerp(warm, light * light * 0.6))
			else:
				draw_rect(Rect2(at, Vector2(TILE, TILE)), Color("07080f").lerp(_wall_tint, light * 0.75))
				if not _open.has(tile + Vector2i.DOWN):
					continue
				draw_rect(Rect2(at + Vector2(0, 11), Vector2(TILE, 5)), Color("07080f").lerp(_wall_tint, light * 0.4))
	for lamp: Vector2i in _lamps:
		var at := Vector2(lamp * TILE) + Vector2(8, 8 + TOP)
		draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 5)), Color("ffe9a0") if _lamps[lamp] else Color("5a6274"))
		draw_rect(Rect2(at + Vector2(-3, 3), Vector2(6, 1)), Color("a9b0c0"))
	for cell: Vector2i in _cells:
		var at := Vector2(cell * TILE) + Vector2(8, 8 + TOP)
		draw_rect(Rect2(at - Vector2(2, 4), Vector2(5, 8)), Color("6bea7a"))
		draw_rect(Rect2(at - Vector2(1, 5), Vector2(3, 1)), Color.WHITE)
	for shade: Walker in _shades:
		var near := maxf(_light_at(shade.tile, guard_at), 0.65)
		var look := Color(near, near, near)
		if shade.stunned > 0.0:
			look = Color(2, 2, 2) if shade.stunned > 1.0 or fmod(shade.stunned, 0.25) < 0.12 else Color.WHITE
		draw_texture(_looks[shade.kind], (shade.place() - Vector2(4, 8 + sin(clock * 6 + shade.home.x))).round(), look)
	if not _caught or fmod(_pause, 0.2) < 0.1:
		var bob := 1.0 if _guard.way != Vector2i.ZERO and fmod(clock, 0.24) < 0.12 else 0.0
		draw_texture(_guard_look, (guard_at - Vector2(4, 7 + bob)).round())
	text(str(score), Vector2(6, 8))
	text("BEST %d" % maxi(table()[0][1], score), Vector2(234, 8), Color("ff6fd0"), 1, 1.0)
	text("FLOOR %d" % _floor, Vector2(120, 301), Color("a9b0c0"), 1, 0.5)
	text("LAMPS %d/%d" % [_lamps.values().count(true), _lamps.size()], Vector2(120, 311), Color("ffe9a0"), 1, 0.5)
	for i: int in mini(_lives - 1, 5):
		draw_texture(_guard_look, Vector2(6 + i * 11, 303))
	draw_rect(Rect2(174, 305, 60, 7), Color("20243a"))
	draw_rect(Rect2(175, 306, roundf(58 * _battery), 5), Color("6bea7a") if _battery > 0.25 else Color("ff4d5e"))
	if _pause > 0.0 and not _caught:
		draw_rect(Rect2(0, 148, 240, 42 if _floor == 1 and not _cleared else 26), Color(0.02, 0.02, 0.05, 0.75))
		text("FLOOR CLEAR" if _cleared else "LIGHTS OUT", Vector2(120, 154), ink, 2, 0.5)
		if _floor == 1 and not _cleared:
			text("LIGHT EVERY LAMP", Vector2(120, 176), Color.WHITE, 1, 0.5)


func _paint_title() -> void:
	for i: int in 7:
		var lit := fmod(clock * 0.8 + i * 0.37, 2.0) < 1.4
		draw_circle(Vector2(24 + i * 32, 92), 11, Color(1, 0.9, 0.6, 0.12 if lit else 0.0))
		draw_rect(Rect2(22 + i * 32, 90, 4, 5), Color("ffe9a0") if lit else Color("5a6274"))
	draw_texture_rect(_guard_look, Rect2(70, 238, 16, 24), false)
	for i: int in 4:
		draw_texture_rect(_looks[i], Rect2(112 + i * 22, 234, 16, 28), false)
