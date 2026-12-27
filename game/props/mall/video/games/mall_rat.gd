extends ArcadeGame
## A rat, a closed mall and all the crumbs on the floor. Guards ride carts.
## Eat a pretzel and they fall asleep at the wheel for a while.

const TILE := 12
const ACROSS := 19
const DOWN := 19
const TOP := 20.0
const TICKS: Array[int] = [9, 8, 7, 7, 6] # For one tile, by floor.
## The left half. # is a shop, . a crumb, o a pretzel, - bare floor.
const HALF := [
	"##########", "#........#", "#.##.###.#", "#o##.###.#", "#.........", "#.##.#.###", "#....#...#", "####.###-#",
	"####.#----", "----.-.#--", "####.#.#--", "####.#.###", "#........#", "#.##.###.#", "#o.#.....-", "##.#.#.###", "#....#...#", "#.######.#", "#.........",
]
const RAT := ["..gg....", ".gggg.pp", "gkggggg.", "Pggggggg", ".gggggg.", ".g.gg.g."]
const CART := ["..bb....", ".bNkb...", ".bbbb.Y.", "BBBBBBB.", "BwBBBwB.", ".k...k.."]
const NAPPING := ["..ww....", ".wNNw...", ".wwww...", "gggggggg", "gwgggwg.", ".k...k.."]

var _floor: Array[String] = []
var _crumbs: Dictionary[Vector2i, int] = {}
var _rat := Vector2i(9, 14)
var _from := Vector2i(9, 14)
var _way := Vector2i.ZERO
var _want := Vector2i.ZERO
var _step := 0
var _carts: Array[Dictionary] = []
var _lives := 3
var _storey := 0
var _nap := 0
var _pause := 0
var _pair := 0
var _pictures: Dictionary[String, Texture2D] = {}


func _setup() -> void:
	size = Vector2i(ACROSS * TILE, DOWN * TILE + 32)
	title = "MALL RAT"
	controls = ["W A S D  SCURRY", "EAT EVERY CRUMB", "A PRETZEL PUTS THE GUARDS TO SLEEP"]
	ink = Color("ffd86a")
	paper = Color("140a1c")
	par = 9000
	for row: String in HALF:
		_floor.append(row + row.left(9).reverse())
	_pictures = {"rat": PixelArt.texture(RAT), "cart": PixelArt.texture(CART), "nap": PixelArt.texture(NAPPING)}


func _start() -> void:
	_lives = 3
	_storey = 0
	_new_storey()


func _new_storey() -> void:
	_crumbs.clear()
	for y: int in DOWN:
		for x: int in ACROSS:
			if _floor[y][x] in [".", "o"]:
				_crumbs[Vector2i(x, y)] = 2 if _floor[y][x] == "o" else 1
	_crumbs.erase(Vector2i(9, 14))
	_place()


func _place() -> void:
	_rat = Vector2i(9, 14)
	_from = _rat
	_way = Vector2i.ZERO
	_want = Vector2i.ZERO
	_step = 0
	_nap = 0
	_pause = 60
	_carts.clear()
	for i: int in mini(2 + _storey, 4):
		var at := Vector2i(8 + i % 3, 8 + i / 3)
		_carts.append({"at": at, "from": at, "way": Vector2i.UP, "step": 0, "wait": i * 90})


func open_at(at: Vector2i) -> bool:
	at.x = posmod(at.x, ACROSS)
	return at.y >= 0 and at.y < DOWN and _floor[at.y][at.x] != "#"


func _tick() -> void:
	if stick.length() > 0.5:
		_want = Vector2i(signi(roundi(stick.x)), 0) if absf(stick.x) > absf(stick.y) else Vector2i(0, signi(roundi(stick.y)))
	if _pause > 0:
		_pause -= 1
		return
	_nap = maxi(_nap - 1, 0)
	var pace: int = TICKS[mini(_storey, TICKS.size() - 1)]
	_step += 1
	if _step >= pace:
		_step = 0
		_from = _rat
		if _want != Vector2i.ZERO and open_at(_rat + _want):
			_way = _want
		if _way != Vector2i.ZERO and open_at(_rat + _way):
			_rat = Vector2i(posmod(_rat.x + _way.x, ACROSS), _rat.y + _way.y)
			if absi(_rat.x - _from.x) > 1:
				_from = _rat
		_eat()
	for cart: Dictionary in _carts:
		_drive(cart, pace)
		if _middle(cart.from, cart.at, float(cart.step) / _pace_of(pace)).distance_to(_middle(_from, _rat, float(_step) / pace)) < 8.0:
			_meet(cart)
			if state != State.PLAYING or _pause > 0:
				return


func _eat() -> void:
	var found: int = _crumbs.get(_rat, 0)
	if found == 0:
		return
	_crumbs.erase(_rat)
	score += 10 if found == 1 else 50
	if found == 2:
		_nap = 360 - _storey * 40
		_pair = 0
		sound(ArcadeSound.tune([[220, 440, 0.1], [440, 660, 0.1]], ArcadeSound.Wave.TRIANGLE))
	else:
		sound(ArcadeSound.tone(520 if _crumbs.size() % 2 == 0 else 440, 480, 0.04, ArcadeSound.Wave.TRIANGLE, 0.35))
	if _crumbs.is_empty():
		score += 500
		_storey += 1
		sound(ArcadeSound.tune([[392, 392, 0.1], [523, 523, 0.1], [659, 659, 0.1], [784, 784, 0.25]]))
		_new_storey()


func _pace_of(pace: int) -> int:
	return pace * 2 if _nap > 0 else pace + (1 if _storey < 3 else 0)


func _drive(cart: Dictionary, pace: int) -> void:
	if cart.wait > 0:
		cart.wait -= 1
		return
	cart.step += 1
	if cart.step < _pace_of(pace):
		return
	cart.step = 0
	cart.from = cart.at
	var best := Vector2i.ZERO
	var least := INF
	var index := _carts.find(cart)
	for way: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]:
		if way == -(cart.way as Vector2i) or not open_at(cart.at + way):
			continue
		var goal := _rat + _way * (index * 2) # Each guard cuts the corner a bit more.
		var far := Vector2(cart.at + way - goal).length() * (-1.0 if _nap > 0 else 1.0) + randf() * (2.0 + index * 2.0)
		if far < least:
			least = far
			best = way
	if best == Vector2i.ZERO:
		best = -(cart.way as Vector2i)
	cart.way = best
	cart.at = Vector2i(posmod(cart.at.x + best.x, ACROSS), cart.at.y + best.y)
	if absi(cart.at.x - cart.from.x) > 1:
		cart.from = cart.at


func _meet(cart: Dictionary) -> void:
	if _nap > 0:
		_pair += 1
		score += 100 * (1 << _pair)
		sound(ArcadeSound.tone(700, 1400, 0.2))
		cart.at = Vector2i(9, 8)
		cart.from = cart.at
		cart.step = 0
		cart.wait = 150
		return
	_lives -= 1
	sound(ArcadeSound.tone(500, 60, 0.6, ArcadeSound.Wave.SAW))
	if _lives <= 0:
		finish_game()
	else:
		_place()


func _middle(from: Vector2i, to: Vector2i, along: float) -> Vector2:
	return (Vector2(from).lerp(Vector2(to), clampf(along, 0, 1)) + Vector2.ONE * 0.5) * TILE + Vector2(0, TOP)


func _paint() -> void:
	var colors: Array[Color] = [Color("1f8a86"), Color("c85a8c"), Color("b07820"), Color("5a5ac0")]
	var shop := colors[_storey % colors.size()]
	for y: int in DOWN:
		for x: int in ACROSS:
			var corner := Vector2(x, y) * TILE + Vector2(0, TOP)
			if _floor[y][x] == "#":
				draw_rect(Rect2(corner, Vector2.ONE * TILE), shop.darkened(0.45))
				if y + 1 < DOWN and _floor[y + 1][x] != "#": # A shop front.
					draw_rect(Rect2(corner + Vector2(0, 7), Vector2(TILE, 5)), shop)
					draw_rect(Rect2(corner + Vector2(2, 9), Vector2(8, 3)), Color("ffe8b0"))
			else:
				draw_rect(Rect2(corner, Vector2.ONE * TILE), Color("241430") if (x + y) % 2 == 0 else Color("2a1838"))
			match _crumbs.get(Vector2i(x, y), 0):
				1:
					draw_rect(Rect2(corner + Vector2(5, 5), Vector2(2, 2)), Color("ffd8a0"))
				2:
					if fmod(clock, 0.5) < 0.35:
						draw_arc(corner + Vector2(6, 6), 3.5, 0, TAU, 12, Color("e89a40"), 2.0)
	for cart: Dictionary in _carts:
		_put("nap" if _nap > 90 or (_nap > 0 and _nap % 20 < 10) else "cart", _middle(cart.from, cart.at, float(cart.step) / _pace_of(TICKS[mini(_storey, 4)])), cart.way.x < 0)
	if _pause == 0 or _pause % 16 < 10:
		_put("rat", _middle(_from, _rat, float(_step) / TICKS[mini(_storey, 4)]), _way.x > 0)
	text(str(score), Vector2(4, 6), Color.WHITE)
	text("FLOOR %d" % (_storey + 1), Vector2(size.x / 2.0, 6), ink, 1.0, 0.5)
	text("BEST %d" % maxi(table()[0][1], score), Vector2(4, size.y - 10), Color("ff6fd0"))
	for i: int in _lives - 1:
		_put("rat", Vector2(size.x - 10 - i * 12, 10), false)


func _put(id: String, at: Vector2, flip: bool) -> void:
	var one := Vector2(8, 6) * 1.5
	draw_texture_rect(_pictures[id], Rect2(at - one / 2.0 + Vector2(one.x if flip else 0.0, 0), Vector2(-one.x if flip else one.x, one.y)), false)
