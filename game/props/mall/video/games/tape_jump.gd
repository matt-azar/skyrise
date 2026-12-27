extends ArcadeGame
## A runner made of tape. When it trips, holding Q winds the last few seconds
## back, for as long as there is tape on the reel.

const GROUND := 142.0
const X := 62.0
const FULL := 240.0
const KEPT_STEPS := 300
const EARLY := 7 # Ticks before landing that a press still counts.

var _far := 0.0 # How far along, in dots.
var _y := 0.0
var _fall := 0.0
var _pace := 2.0
var _tape := FULL
var _things: Array[Dictionary] = [] # {x, kind, taken}
var _past: Array[Vector3] = [] # Distance, height and speed of falling, a step each.
var _tripped := 0
var _made := 0.0
var _best := 0.0
var _winding := false
var _picked := 0
var _asked := 0 # Ticks left of the last press to jump.


func _setup() -> void:
	size = Vector2i(320, 180)
	title = "TAPE JUMP"
	controls = ["SPACE  JUMP, HOLD TO FLOAT", "HOLD Q  REWIND"]
	ink = Color("58e0d8")
	paper = Color("160a26")
	par = 3000


func _start() -> void:
	_far = 0.0
	_y = 0.0
	_fall = 0.0
	_pace = 2.0
	_tape = FULL
	_things.clear()
	_past.clear()
	_tripped = 0
	_made = 260.0
	_best = 0.0
	_picked = 0
	_asked = 0


func _tick() -> void:
	while _made < _far + 420.0:
		_make()
	while not _things.is_empty() and _things[0].x < _far - 700.0:
		_things.pop_front()
	_winding = _tape > 0.0 and not _past.is_empty() and Input.is_action_pressed(&"extra")
	if _winding:
		_tape -= 1.0
		_tripped = 0
		for i: int in 2: # Twice as fast as it happened.
			if not _past.is_empty():
				var was: Vector3 = _past.pop_back()
				_far = was.x
				_y = was.y
				_fall = was.z
		if int(clock * 60.0) % 6 == 0:
			sound(ArcadeSound.tone(1500 - _tape * 2.0, 1900 - _tape * 2.0, 0.05, ArcadeSound.Wave.SAW, 0.2))
		return
	if _tripped > 0:
		_tripped -= 1
		if _tripped == 0:
			finish_game()
		return
	_asked = EARLY if fire_tapped else maxi(_asked - 1, 0)
	_past.append(Vector3(_far, _y, _fall))
	if _past.size() > KEPT_STEPS:
		_past.pop_front()
	_pace = minf(2.0 + _far / 5200.0, 4.4)
	_far += _pace
	if _y <= 0.0:
		_y = 0.0
		_fall = 0.0
		if _asked > 0:
			_asked = 0
			_fall = 4.1
			sound(ArcadeSound.tone(300, 620, 0.12))
	_y = maxf(_y + _fall, 0.0)
	if _y > 0.0:
		_fall -= 0.16 if fire and _fall > 0.0 else 0.3
	_best = maxf(_best, _far)
	score = int(_best / 10.0) * 5 + _picked * 50
	for thing: Dictionary in _things:
		var x: float = thing.x - _far + X
		if thing.kind == 3:
			if not thing.taken and absf(x - X) < 13.0 and absf(_y + 9.0 - thing.y) < 15.0:
				thing.taken = true
				_picked += 1
				_tape = minf(_tape + 45.0, FULL)
				sound(ArcadeSound.tune([[660, 660, 0.05], [990, 990, 0.09]], ArcadeSound.Wave.TRIANGLE))
			continue
		var half: float = [7.0, 12.0, 8.0][thing.kind]
		var tall: float = [15.0, 11.0, 30.0][thing.kind]
		if absf(x - X) < half + 5.0 and _y < tall - 2.0:
			sound(ArcadeSound.tone(200, 50, 0.4, ArcadeSound.Wave.NOISE))
			_tripped = 100 if _tape > 20.0 else 1
			return


func _make() -> void:
	var kind := randi() % (2 if _made < 1200.0 else 3)
	_things.append({"x": _made, "kind": kind, "taken": false, "y": 0.0})
	if randf() < 0.45:
		_things.append({"x": _made + randf_range(-10, 60), "kind": 3, "taken": false, "y": randf_range(28, 52)})
	_made += randf_range(120, 210) * (1.0 + _made / 16000.0)


func _paint() -> void:
	draw_rect(Rect2(0, 0, 320, 96), Color("2a1050"))
	draw_rect(Rect2(0, 60, 320, 40), Color("5a1c6a"))
	for i: int in 6:
		draw_rect(Rect2(196 - i * 2, 40 + i * 9, 68 + i * 4 if i < 3 else 76 - (i - 3) * 6, 5), Color("ff8a6a"))
	for i: int in 14: # Shelves of tapes going by.
		var x := fposmod(i * 47.0 - _far * 0.3, 658.0) - 60.0
		var tall := 34.0 + (i * 37 % 30)
		draw_rect(Rect2(x, GROUND - tall, 40, tall), Color("1c0c34"))
		for j: int in 8:
			draw_rect(Rect2(x + 3 + j * 4.5, GROUND - tall + 4, 3, 9), [Color("ff4fa0"), Color("58e0d8"), Color("f0b040")][(i + j) % 3].darkened(0.35))
			draw_rect(Rect2(x + 3 + j * 4.5, GROUND - tall + 17, 3, 9), [Color("f0b040"), Color("ff4fa0"), Color("58e0d8")][(i * 2 + j) % 3].darkened(0.45))
	draw_rect(Rect2(0, GROUND, 320, 38), Color("0c0616"))
	draw_rect(Rect2(0, GROUND, 320, 3), Color("6a4030")) # The ground is tape too.
	for i: int in 20:
		draw_rect(Rect2(fposmod(i * 17.0 - _far, 340.0) - 10, GROUND + 8 + (i % 3) * 8, 8, 1), Color("3a2250"))
	for thing: Dictionary in _things:
		var x: float = thing.x - _far + X
		if x < -20 or x > 340:
			continue
		match int(thing.kind):
			0: # A plug.
				draw_rect(Rect2(x - 5, GROUND - 11, 10, 11), Color("e8e0d0"))
				draw_rect(Rect2(x - 4, GROUND - 15, 2, 4), Color("a9b0c0"))
				draw_rect(Rect2(x + 2, GROUND - 15, 2, 4), Color("a9b0c0"))
			1: # A tape lying down.
				draw_rect(Rect2(x - 12, GROUND - 11, 24, 11), Color("ff4fa0"))
				draw_circle(Vector2(x - 5, GROUND - 5.5), 3, Color("160a26"))
				draw_circle(Vector2(x + 5, GROUND - 5.5), 3, Color("160a26"))
			2: # A stack of bills.
				for i: int in 6:
					draw_rect(Rect2(x - 7 + (i % 2) * 2, GROUND - 5 - i * 5, 13, 4), Color("f0b040") if i % 2 else Color("ffd86a"))
			3:
				if not thing.taken:
					draw_circle(Vector2(x, GROUND - thing.y), 6, Color("58e0d8"))
					for i: int in 3:
						draw_circle(Vector2(x, GROUND - thing.y) + Vector2.from_angle(clock * 5 + TAU * i / 3) * 3, 1.3, Color("160a26"))
	var at := Vector2(X, GROUND - 10 - _y)
	var turn := _far * 0.09
	for i: int in 5: # A tail of loose tape.
		draw_line(at + Vector2(-6 - i * 6, sin(clock * 12 + i) * 2 + i), at + Vector2(-12 - i * 6, sin(clock * 12 + i + 1) * 2 + i + 1), Color("8b5a3a"), 2.0)
	draw_circle(at, 9, Color("ffe16b"))
	draw_circle(at, 6.5, Color("6a4030"))
	for i: int in 3:
		draw_line(at, at + Vector2.from_angle(turn + TAU * i / 3) * 7, Color("ffe16b"), 2.0)
	if _y <= 0.0 and _tripped == 0:
		for side: float in [-1.0, 1.0]:
			draw_line(at + Vector2(side * 2, 7), at + Vector2(side * 2 + sin(turn * 2 + side) * 5, 11), Color.WHITE, 2.0)
	text(str(score), Vector2(6, 6))
	text("BEST %d" % maxi(table()[0][1], score), Vector2(6, 17), Color("ff6fd0"))
	text("TAPE", Vector2(208, 6), ink)
	draw_rect(Rect2(236, 6, 78, 7), Color("3a2250"))
	draw_rect(Rect2(237, 7, 76 * _tape / FULL, 5), ink if _tape > 60 else Color("ff4d5e"))
	if _winding:
		for i: int in 14:
			draw_rect(Rect2(0, randf() * 180, 320, 1), Color(1, 1, 1, 0.4))
		text("<< REWIND", Vector2(160, 30), Color.WHITE, 2.0, 0.5)
	elif _tripped > 0 and _tripped % 20 < 14:
		text("HOLD Q TO REWIND", Vector2(160, 30), Color("ff4d5e"), 2.0, 0.5)
