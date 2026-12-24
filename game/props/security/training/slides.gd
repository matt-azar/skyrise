class_name SecurityTrainingSlides
## The training slides, drawn by code: how to sit, tea, blinking and camera 9.

const COUNT := 8
const PAPER := Color("e6dfc8")
const INK := Color("17211f")
const RED := Color("a2402c")
const GREEN := Color("3f6b5c")
const SEA := Color("7fa595")
const AMBER := Color("e0a040")


## `seen` is how often the slide has been shown before.
static func paint(on: Control, slide: int, seen: int) -> void:
	on.draw_rect(Rect2(0, 0, 1024, 640), PAPER)
	match slide:
		0:
			on.draw_rect(Rect2(0, 0, 1024, 640), GREEN)
			_eye(on, Vector2(512, 220), 150.0, 1.0)
			_words(on, "SITTING AND LOOKING", 420, 74, PAPER)
			_words(on, "A course in one lesson", 494, 40, PAPER, "serif")
			_words(on, "Building Security, Training Office", 580, 26, AMBER, "sign_light")
		1:
			_title(on, "1.  POSTURE")
			_sitter(on, Vector2(280, 480), true)
			_sitter(on, Vector2(720, 480), false)
			_words(on, "A guard", 556, 38, GREEN, "sign", 300)
			_words(on, "A coat", 556, 38, RED, "sign", 760)
		2:
			_title(on, "2.  THE EYES")
			for i: int in 3:
				_eye(on, Vector2(200 + i * 312, 300), 110.0, [1.0, 0.55, 0.05][i])
				_words(on, ["Watching", "Resting", "Somewhere else"][i], 440, 38, INK, "sign", 200 + i * 312)
			_words(on, "Use both. Blink one at a time if you are alone.", 548, 36, INK, "serif")
		3:
			_title(on, "3.  TEA")
			on.draw_rect(Rect2(120, 250, 250, 190), INK)
			for i: int in 6:
				on.draw_rect(Rect2(138 + i % 3 * 76, 268 + i / 3 * 82, 62, 58), SEA)
			_mug(on, Vector2(800, 370))
			on.draw_line(Vector2(390, 470), Vector2(730, 470), RED, 6.0)
			for x: float in [390.0, 730.0]:
				on.draw_line(Vector2(x, 450), Vector2(x, 490), RED, 6.0)
			_words(on, "TWENTY INCHES", 508, 34, RED, "sign", 560)
			_words(on, "The equipment does not drink. It only looks as if it would like to.", 578, 33, INK, "serif")
		4:
			_title(on, "4.  THE CHAIRS")
			for i: int in 5:
				_chair(on, Vector2(150 + i * 170, 420), 1.0, INK if i != 3 else RED)
			_words(on, "Count them when you come on.", 484, 38, INK, "serif")
			_words(on, "Count them when you go off. Do not write down the difference.", 540, 34, INK, "serif")
		5, 6:
			_title(on, "5.  CAMERA 9" if slide == 5 else "5.  CAMERA 9, continued")
			on.draw_rect(Rect2(272, 120, 480, 330), INK)
			on.draw_rect(Rect2(292, 140, 440, 290), Color("33443e"))
			on.draw_line(Vector2(292, 330), Vector2(732, 330), Color("20302b"), 4.0)
			on.draw_rect(Rect2(560, 190, 90, 140), Color("20302b"))
			# It is a little nearer each time.
			var near := clampf(float(slide - 5) * 0.35 + seen * 0.18, 0.0, 1.0)
			_chair(on, Vector2(400 + 100 * near, 344 + 76 * near), 0.6 + 1.1 * near, Color("0c1412"))
			_words(on, "Look at this picture for no more than four seconds." if slide == 5 else "That was four seconds.", 500, 38, INK, "serif")
			_words(on, "It is an empty room with a chair." if slide == 5 else "The chair was always there. Next slide, please.", 560, 34, RED, "serif")
		7:
			on.draw_rect(Rect2(0, 0, 1024, 640), INK)
			_words(on, "SOMEBODY IS", 200, 92, AMBER)
			_words(on, "LOOKING AFTER YOU.", 304, 92, AMBER)
			_words(on, "It is you. Shift starts at ten.", 430, 42, PAPER, "serif")
			_words(on, "Questions may be thought quietly.", 560, 28, SEA, "sign_light")
	for i: int in 3: # Dust from a long shelf life.
		on.draw_circle(Vector2(fposmod(slide * 317.0 + i * 431.0, 1024.0), fposmod(slide * 173.0 + i * 211.0, 640.0)), 2.5, Color(0, 0, 0, 0.35))


static func _title(on: Control, text: String) -> void:
	on.draw_rect(Rect2(0, 0, 1024, 88), GREEN)
	BackRoomArt.write(on, text, Vector2(48, 44), 50, PAPER, "sign", false)


static func _words(on: Control, text: String, y: float, points: int, color: Color, font := "sign", x := 512.0) -> void:
	BackRoomArt.write(on, text, Vector2(x, y), points, color, font)


static func _eye(on: Control, at: Vector2, wide: float, open: float) -> void:
	var edge := PackedVector2Array()
	for i: int in 25:
		edge.append(at + Vector2(cos(PI * i / 24.0) * wide, -sin(PI * i / 24.0) * wide * 0.58 * open))
	for i: int in range(1, 24):
		edge.append(at + Vector2(-cos(PI * i / 24.0) * wide, sin(PI * i / 24.0) * wide * 0.58))
	on.draw_colored_polygon(edge, Color("f4efdf") if open > 0.2 else SEA)
	if open > 0.2:
		var drop := wide * 0.12 * (1.0 - open)
		on.draw_circle(at + Vector2(0, drop + wide * 0.04), wide * 0.36 * lerpf(0.75, 1.0, open), SEA)
		on.draw_circle(at + Vector2(0, drop + wide * 0.04), wide * 0.19, INK)
	edge.append(edge[0])
	on.draw_polyline(edge, INK, 6.0, true)


static func _limb(on: Control, points: PackedVector2Array, thick: float, color: Color) -> void:
	on.draw_polyline(points, color, thick)
	for at: Vector2 in points:
		on.draw_circle(at, thick / 2.0, color)


static func _chair(on: Control, foot: Vector2, grow: float, color: Color) -> void:
	_limb(on, PackedVector2Array([foot + Vector2(-30, -130) * grow, foot + Vector2(-30, 0) * grow]), 9.0 * grow, color)
	_limb(on, PackedVector2Array([foot + Vector2(-30, -62) * grow, foot + Vector2(30, -62) * grow, foot + Vector2(30, 0) * grow]), 9.0 * grow, color)
	_limb(on, PackedVector2Array([foot + Vector2(-30, -112) * grow, foot + Vector2(-30, -92) * grow]), 14.0 * grow, color)


static func _sitter(on: Control, foot: Vector2, upright: bool) -> void:
	_chair(on, foot, 1.8, Color("6b4a30"))
	var hip := foot + Vector2(-22, -138)
	if upright:
		_limb(on, PackedVector2Array([hip, hip + Vector2(4, -110)]), 44.0, INK)
		_limb(on, PackedVector2Array([hip, hip + Vector2(96, 0), hip + Vector2(100, 128)]), 30.0, INK)
		_limb(on, PackedVector2Array([hip + Vector2(6, -96), hip + Vector2(56, -44), hip + Vector2(112, -52)]), 20.0, INK)
		on.draw_circle(hip + Vector2(10, -176), 38.0, INK)
	else:
		_limb(on, PackedVector2Array([hip + Vector2(48, -4), hip + Vector2(4, -60), hip + Vector2(20, -108)]), 46.0, INK)
		_limb(on, PackedVector2Array([hip + Vector2(48, -4), hip + Vector2(130, 24), hip + Vector2(176, 128)]), 30.0, INK)
		_limb(on, PackedVector2Array([hip + Vector2(16, -90), hip + Vector2(10, 40)]), 20.0, INK)
		on.draw_circle(hip + Vector2(62, -136), 38.0, INK)


static func _mug(on: Control, at: Vector2) -> void:
	on.draw_arc(at + Vector2(66, 0), 34.0, -PI / 2.0, PI / 2.0, 24, INK, 14.0)
	on.draw_rect(Rect2(at - Vector2(64, 62), Vector2(130, 128)), AMBER)
	on.draw_rect(Rect2(at - Vector2(64, 62), Vector2(130, 14)), Color("7a4420"))
	for i: int in 3:
		var steam := PackedVector2Array()
		for step: int in 12:
			steam.append(at + Vector2(-34 + i * 34 + sin(step * 0.7) * 8.0, -78 - step * 8))
		on.draw_polyline(steam, SEA, 6.0)
