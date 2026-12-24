class_name NightPorter
extends Control
## "The Night Porter", a silent cartoon in three reels, drawn by code. A porter
## looks after a building that has nobody else in it.
##
## `time` runs a reel. The stage sets it, and gives `marks` to show the player
## when each sound is due.

const PAPER := Color("#e6dcc4")
const DUSK := Color("#2b3558")
const NAVY := Color("#14213d")
const ORANGE := Color("#d06a28")
const MUSTARD := Color("#c79a3a")
const TEAL := Color("#2f6f73")
const CREAM := Color("#f3ead3")
const FLOOR := 214.0
const STRIP := 34.0
## Pixels a mark moves in a second.
const PACE := 84.0
const HIT_AT := 104.0

const NAMES: Array[String] = ["Shoes", "Door", "Bell", "Keys", "Water", "Thunder"]
## Each cue is [seconds, prop from 1 to 6].
const REELS: Array[Dictionary] = [
	{"title": "First Round", "length": 35.0, "cues": [
		[3.8, 1], [4.6, 1], [5.4, 1], [6.2, 1], [8.0, 3], [9.2, 2], [13.0, 6], [16.0, 3], [17.2, 2], [18.6, 1], [19.4, 1], [20.2, 1],
		[21.8, 4], [23.0, 2], [24.6, 5], [25.8, 5], [27.0, 5], [29.4, 2]]},
	{"title": "The Leak", "length": 35.0, "cues": [
		[3.6, 5], [4.8, 5], [6.0, 5], [7.6, 6], [9.4, 3], [10.2, 3], [11.8, 1], [12.6, 1], [13.4, 1], [15.0, 2], [17.0, 5], [18.8, 2],
		[20.2, 1], [21.0, 1], [21.8, 1], [24.4, 6], [26.2, 4], [28.6, 3]]},
	{"title": "Room 45", "length": 35.0, "cues": [
		[3.8, 1], [4.6, 1], [5.4, 1], [7.0, 4], [8.4, 2], [11.0, 6], [13.2, 3], [15.0, 1], [15.5, 1], [16.0, 1], [17.6, 5], [19.2, 4],
		[21.6, 2], [23.0, 1], [23.8, 1], [24.6, 1], [28.4, 3]]},
]

var reel := 0
## Below 0 the title card shows.
var time := -1.0
## Shows when to play each prop.
var guided := false
## Small words over the picture, such as "TAKE" or "PLAYBACK".
var label := ""
## [seconds, prop, landed] for each sound the player made, newest last.
var hits: Array = []

var _wobble := 0
var _font: Font
var _small: Font


func _init() -> void:
	custom_minimum_size = Vector2(480, 270)
	size = custom_minimum_size
	_font = Lettering.font("round")
	_small = Lettering.font("sign")


func _process(_delta: float) -> void:
	_wobble = int(Time.get_ticks_msec() / 125.0) # The lines breathe eight times a second.
	queue_redraw()


func _draw() -> void:
	if time < 0.0:
		_draw_title()
	else:
		draw_rect(Rect2(0, 0, 480, 270), DUSK)
		match reel:
			0:
				_draw_first_round()
			1:
				_draw_leak()
			2:
				_draw_room()
		if time < 3.0 or time > float(REELS[reel].length) - 3.4:
			_draw_card("Reel %s" % ["One", "Two", "Three"][reel] if time < 3.0 else "The End",
					REELS[reel].title if time < 3.0 else "for now",
					clampf(3.0 - time, 0.0, 0.4) / 0.4 if time < 3.0 else clampf(time - float(REELS[reel].length) + 3.4, 0.0, 0.8) / 0.8)
	_draw_film()
	if guided and time >= 0.0:
		_draw_marks()
	if not label.is_empty():
		draw_rect(Rect2(8, 9, 32 + label.length() * 8.5, 23), Color(NAVY, 0.85))
		draw_circle(Vector2(20, 20), 5, ORANGE if label != "TAKE" or _wobble % 8 < 5 else Color("#5a2c1c"))
		draw_string(_small, Vector2(31, 26), label, HORIZONTAL_ALIGNMENT_LEFT, 200, 15, CREAM)


# Cards and film

func _draw_title() -> void:
	draw_rect(Rect2(0, 0, 480, 270), NAVY)
	for i: int in 3:
		draw_arc(Vector2(240, 176), 118.0 - i * 13.0, PI, TAU, 48, [ORANGE, MUSTARD, TEAL][i], 11.0, true)
	_porter(Vector2(240, 178), 1.0, 0.0, 1.0, 0.0)
	draw_rect(Rect2(0, 178, 480, 92), NAVY)
	draw_line(Vector2(90, 178), Vector2(390, 178), CREAM, 2.0)
	_center("The Night Porter", 214, 31, CREAM)
	_center("Reel %d.  %s" % [reel + 1, REELS[reel].title], 240, 16, Color("#e9b48a"))


func _draw_card(top: String, line: String, strength: float) -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(NAVY, strength))
	_center(top, 134, 34, Color(CREAM, strength))
	_center(line, 164, 18, Color("#e9b48a", strength))


func _center(text: String, y: float, points: int, tint: Color) -> void:
	draw_string(_font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, 480, points, tint)


func _draw_film() -> void:
	for i: int in 3: # Dust and a scratch.
		var at := _noise(_wobble * 3 + i)
		if at > 0.6:
			draw_circle(Vector2(_noise(_wobble * 7 + i) * 480.0, _noise(_wobble * 5 + i) * 270.0), 1.0 + at, Color(CREAM, 0.35))
	if _wobble % 23 < 4:
		draw_line(Vector2(330, 0), Vector2(332, 270), Color(CREAM, 0.13), 1.0)


func _draw_marks() -> void:
	var y := 270.0 - STRIP / 2.0
	draw_rect(Rect2(0, 270 - STRIP, 480, STRIP), Color(NAVY, 0.93))
	draw_line(Vector2(0, 270 - STRIP), Vector2(480, 270 - STRIP), MUSTARD, 1.5)
	draw_circle(Vector2(HIT_AT, y), 15, Color(CREAM, 0.16))
	draw_arc(Vector2(HIT_AT, y), 15, 0, TAU, 32, CREAM, 2.0, true)
	for cue: Array in REELS[reel].cues:
		var x: float = HIT_AT + (float(cue[0]) - time) * PACE
		if x < HIT_AT - 26.0 or x > 500.0:
			continue
		var past := x < HIT_AT - 14.0
		draw_circle(Vector2(x, y), 11, Color(tint_of(cue[1]), 0.35 if past else 1.0))
		draw_string(_font, Vector2(x - 12, y + 6), str(cue[1]), HORIZONTAL_ALIGNMENT_CENTER, 24, 16, Color(CREAM, 0.4 if past else 1.0))
	for hit: Array in hits.slice(-4):
		var age := time - float(hit[0])
		if age >= 0.0 and age < 0.5:
			draw_arc(Vector2(HIT_AT, y), 15 + age * 26.0, 0, TAU, 32, Color(MUSTARD if hit[2] else CREAM, 1.0 - age * 2.0), 3.0 if hit[2] else 1.0, true)
	for cue: Array in REELS[reel].cues: # What the next one is called.
		if float(cue[0]) > time - 0.1:
			draw_string(_small, Vector2(8, y + 5), NAMES[int(cue[1]) - 1], HORIZONTAL_ALIGNMENT_LEFT, 74, 14, CREAM)
			break


static func tint_of(prop: int) -> Color:
	return [ORANGE, TEAL, Color("#a8842c"), Color("#8a4a5c"), Color("#3f7fa0"), Color("#5b5e63")][prop - 1]


# The porter

## Draws him with his feet at `at`. `step` runs through a stride of two steps,
## `way` is 1 facing right and -1 facing left, `arm` raises the near hand.
func _porter(at: Vector2, big: float, step: float, way: float, arm: float, tip := 0.0) -> void:
	var bob := absf(sin(step)) * 3.0
	draw_set_transform(at + Vector2(0, -bob * big), 0.0, Vector2(way * big, big))
	for side: float in [-1.0, 1.0]:
		var swing := sin(step) * side * 12.0
		var lift := maxf(cos(step) * side, 0.0) * 5.0 if step != 0.0 else 0.0
		draw_line(Vector2(side * 4.0, -26), Vector2(side * 3.0 + swing, bob - lift - 2.0), NAVY, 6.0, true)
		_blob(Vector2(side * 3.0 + swing + 4.0, bob - lift - 2.0), Vector2(8, 3.6), Color("#0c1424"))
	_blob(Vector2(0, -44), Vector2(17 + _jitter(1), 23), ORANGE)
	draw_rect(Rect2(-16, -36, 32, 4), NAVY)
	for i: int in 3:
		draw_circle(Vector2(6, -56 + i * 9), 1.8, MUSTARD)
	var hand := Vector2(14 + arm * 13.0, -34 - arm * 24.0) if arm > 0.0 else Vector2(3 - sin(step) * 12.0, -29)
	draw_line(Vector2(4, -56), hand, Color("#b45a20"), 6.5, true)
	draw_circle(hand, 4.4, CREAM)
	_blob(Vector2(2, -76), Vector2(12.5, 12 + _jitter(2)), CREAM) # Nobody has drawn his face.
	draw_circle(Vector2(14, -75), 3.0, Color("#e6b896"))
	var cap := Vector2(1 + tip * 10.0, -88 - tip * 9.0)
	draw_rect(Rect2(cap.x - 11, cap.y - 8, 22, 11), NAVY)
	draw_rect(Rect2(cap.x - 11, cap.y, 22, 3), MUSTARD)
	draw_set_transform(Vector2.ZERO)


func _blob(at: Vector2, radius: Vector2, tint: Color) -> void:
	var points := PackedVector2Array()
	for i: int in 24:
		points.append(at + Vector2(cos(TAU * i / 24.0) * radius.x, sin(TAU * i / 24.0) * radius.y))
	draw_colored_polygon(points, tint)


func _jitter(which: int) -> float:
	return _noise(_wobble + which * 17) - 0.5


static func _noise(seed_number: int) -> float:
	return fposmod(sin(seed_number * 12.9898) * 43758.5453, 1.0)


## A place along [[seconds, x], ...], and whether it is moving there.
func _along(keys: Array) -> float:
	for i: int in range(1, keys.size()):
		if time < float(keys[i][0]):
			return lerpf(keys[i - 1][1], keys[i][1], clampf(inverse_lerp(keys[i - 1][0], keys[i][0], time), 0.0, 1.0))
	return keys.back()[1]


## The stride at this moment. A foot lands at `first` and every 0.8 s after it.
func _stride(first: float, last: float) -> float:
	return (time - first) / 0.8 * PI + 0.0001 if time > first - 0.8 and time < last + 0.1 else 0.0


func _within(from: float, to: float) -> bool:
	return time >= from and time < to


## 1 just after a moment, fading over `seconds`.
func _since(moment: float, seconds: float) -> float:
	return 1.0 - clampf((time - moment) / seconds, 0.0, 1.0) if time >= moment else 0.0


# Places

func _hall(wall: Color, scroll := 0.0) -> void:
	draw_rect(Rect2(0, 0, 480, 270), wall)
	for i: int in 3:
		draw_rect(Rect2(0, 132 + i * 9, 480, 7), [ORANGE, MUSTARD, TEAL][i])
	draw_rect(Rect2(0, FLOOR, 480, 56), Color("#8a5a3a"))
	draw_line(Vector2(0, FLOOR), Vector2(480, FLOOR), NAVY, 2.5)
	for i: int in 12:
		var x := fposmod(i * 48.0 - scroll, 576.0) - 48.0
		draw_line(Vector2(x, 270), Vector2(x + 14, FLOOR), Color(NAVY, 0.3), 1.0)


func _window(area: Rect2, flash: float) -> void:
	draw_rect(area, Color("#46557e").lerp(CREAM, flash))
	for i: int in 7:
		var tall := 14.0 + 30.0 * _noise(i + 40)
		draw_rect(Rect2(area.position.x + i * area.size.x / 7.0, area.end.y - tall, area.size.x / 7.0 - 2.0, tall), NAVY)
	draw_rect(area, CREAM, false, 4.0)
	draw_line(area.position + Vector2(area.size.x / 2.0, 0), area.position + Vector2(area.size.x / 2.0, area.size.y), CREAM, 3.0)


func _rain(area: Rect2) -> void:
	for i: int in 16:
		var x := area.position.x + _noise(i * 3) * area.size.x
		var y := area.position.y + fposmod(_noise(i * 5) * area.size.y + time * 190.0, area.size.y - 10.0)
		draw_line(Vector2(x, y), Vector2(x - 2, y + 9), Color(CREAM, 0.45), 1.0)


## An elevator front whose two leaves part by `open`, from 0 to 1.
func _elevator(x: float, open: float) -> void:
	draw_rect(Rect2(x - 44, 88, 88, FLOOR - 88), Color("#b08a45"))
	draw_rect(Rect2(x - 36, 98, 72, FLOOR - 98), Color("#f0cf8a") if open > 0.0 else NAVY)
	for side: float in [-1.0, 1.0]:
		var left := x - 36.0 - 0.0 if side < 0.0 else x + 36.0 * open
		draw_rect(Rect2(left, 98, 36.0 * (1.0 - open), FLOOR - 98), TEAL)
		draw_line(Vector2(x + side * 36.0 * open, 98), Vector2(x + side * 36.0 * open, FLOOR), NAVY, 1.5)
	draw_arc(Vector2(x, 86), 17, PI, TAU, 20, CREAM, 2.0, true)


func _dial(x: float, turn: float) -> void:
	draw_line(Vector2(x, 86), Vector2(x, 86) + Vector2(-15, 0).rotated(PI * turn), ORANGE, 2.0, true)


func _room_door(x: float, number: String, open: float, inside: Color) -> void:
	draw_rect(Rect2(x - 28, 108, 56, FLOOR - 108), NAVY)
	draw_rect(Rect2(x - 24, 112, 48, FLOOR - 112), inside)
	var leaf := 48.0 * (1.0 - open * 0.86)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 24, 112), Vector2(x - 24 + leaf, 112 - open * 7.0), Vector2(x - 24 + leaf, FLOOR + open * 9.0), Vector2(x - 24, FLOOR)]), Color("#8a4a2c"))
	draw_circle(Vector2(x - 24 + leaf - 6, 166), 2.6, MUSTARD)
	if open < 0.5:
		draw_string(_font, Vector2(x - 24, 138), number, HORIZONTAL_ALIGNMENT_CENTER, leaf, 14, CREAM)


func _bubble(at: Vector2, text: String, strength: float, ink := Color("#7a3a16")) -> void:
	if strength > 0.0:
		draw_string(_font, at + Vector2(-60, -8.0 * (1.0 - strength)), text, HORIZONTAL_ALIGNMENT_CENTER, 120, 19, Color(ink, strength))


func _keys(at: Vector2, shake: float) -> void:
	draw_arc(at, 5, 0, TAU, 12, MUSTARD, 1.5)
	for i: int in 3:
		draw_line(at + Vector2(0, 5), at + Vector2((i - 1) * 5.0 + sin(time * 40.0 + i) * 4.0 * shake, 17), MUSTARD, 2.0)


func _opening(open_at: float, close_at: float) -> float:
	return smoothstep(open_at - 0.08, open_at + 0.5, time) * (1.0 - smoothstep(close_at - 0.5, close_at, time))


# Reel one: he goes up, and somebody has left a bath running.

func _draw_first_round() -> void:
	if time < 10.6:
		_hall(Color("#d8c9a4"))
		_window(Rect2(40, 52, 74, 60), 0.0)
		_elevator(350, _opening(9.2, 10.6))
		_dial(350, 0.0)
		var x := _along([[3.0, 40.0], [7.0, 300.0], [9.6, 300.0], [10.3, 350.0]])
		_porter(Vector2(x, FLOOR + 12), 1.0, _stride(3.8, 6.9) if time < 7.1 else 0.0, 1.0, clampf(1.0 - absf(time - 7.9) * 1.6, 0.0, 1.0))
		_bubble(Vector2(350, 60), "ding", _since(8.0, 0.9))
	elif time < 16.8: # Up the outside of the shaft.
		var flash := _since(13.0, 0.5) * (0.4 + 0.6 * float(_wobble % 2))
		draw_rect(Rect2(0, 0, 480, 270), DUSK.lerp(CREAM, flash * 0.8))
		var climb := (time - 10.6) * 70.0
		for i: int in 9:
			var y := fposmod(i * 44.0 + climb, 396.0) - 60.0
			draw_rect(Rect2(130, y, 60, 34), Color("#46557e").lerp(CREAM, flash))
			draw_rect(Rect2(290, y, 60, 34), Color("#f0cf8a") if i == 4 else Color("#3a4668"))
			draw_line(Vector2(100, y + 39), Vector2(380, y + 39), NAVY, 3.0)
		draw_rect(Rect2(200, 0, 80, 270), NAVY)
		draw_line(Vector2(240, 0), Vector2(240, 84), CREAM, 1.5)
		draw_rect(Rect2(207, 84, 66, 112), Color("#f0cf8a"))
		draw_rect(Rect2(207, 84, 66, 112), Color("#b08a45"), false, 4.0)
		_porter(Vector2(238, 194), 1.0, 0.0, 1.0, 0.0, 0.0)
		if flash > 0.0:
			draw_polyline(PackedVector2Array([Vector2(60, 0), Vector2(80, 40), Vector2(62, 52), Vector2(92, 110)]), CREAM, 3.0)
		_bubble(Vector2(240, 70), "ding", _since(16.0, 0.8), CREAM)
	elif time < 23.4:
		_hall(Color("#c8c4ac"))
		_elevator(70, _opening(17.2, 18.6))
		_dial(70, 0.7)
		_room_door(200, "31", 0.0, NAVY)
		_room_door(390, "32", smoothstep(23.0, 23.4, time), Color("#a8d4d8"))
		var x := _along([[17.6, 70.0], [18.1, 80.0], [20.9, 340.0]])
		draw_colored_polygon(PackedVector2Array([Vector2(362, FLOOR), Vector2(418, FLOOR), Vector2(440 + sin(time * 2.0) * 4.0, 240), Vector2(336, 240)]), Color("#5f98a4", 0.75))
		_porter(Vector2(x, FLOOR + 12), 1.0, _stride(18.6, 20.8) if time > 17.9 and time < 21.0 else 0.0, 1.0, smoothstep(21.2, 21.6, time) * 0.7)
		if time > 21.2:
			_keys(Vector2(364, 172), _since(21.8, 0.9))
	else:
		draw_rect(Rect2(0, 0, 480, 270), Color("#a8d4d8"))
		for i: int in 9:
			for j: int in 5:
				draw_rect(Rect2(i * 56 + 2, j * 46 + 2, 52, 42), Color("#bfe0e0"))
		var level := 1.0 - smoothstep(27.0, 28.6, time)
		draw_rect(Rect2(0, 226 - level * 14.0, 480, 60), Color("#5f98a4"))
		_blob(Vector2(330, 196), Vector2(86, 30), CREAM)
		draw_rect(Rect2(244, 166, 172, 30), CREAM)
		draw_rect(Rect2(236, 160, 188, 9), Color("#d9cfb8"))
		draw_line(Vector2(400, 160), Vector2(400, 126), MUSTARD, 6.0)
		draw_line(Vector2(400, 128), Vector2(376, 128), MUSTARD, 6.0)
		if time < 27.0:
			draw_line(Vector2(378, 130), Vector2(378, 162), Color("#5f98a4"), 5.0)
			for i: int in 5:
				var fall := fposmod(time * 1.4 + i * 0.2, 1.0)
				draw_circle(Vector2(246 + i * 42, 168 + fall * 46.0), 3.0, Color("#5f98a4"))
		var duck := Vector2(300 + sin(time * 1.3) * 16.0, 156 + sin(time * 3.0) * 2.0)
		_blob(duck, Vector2(12, 7), MUSTARD)
		draw_circle(duck + Vector2(9, -9), 6, MUSTARD)
		draw_line(duck + Vector2(14, -9), duck + Vector2(20, -8), ORANGE, 3.0)
		for moment: float in [24.6, 25.8, 27.0]:
			var up := _since(moment, 0.7)
			if up > 0.0:
				for i: int in 7:
					var way := (i - 3.0) * 9.0
					draw_circle(Vector2(180 + (moment - 24.6) * 56.0 + way * (1.6 - up), 214 - sin((1.0 - up) * PI) * (34.0 - absf(way))), 3.4, CREAM)
		var x := _along([[23.4, 60.0], [24.4, 170.0], [24.9, 170.0], [25.6, 236.0], [26.1, 236.0], [26.8, 330.0], [27.8, 330.0], [29.0, -40.0]])
		_porter(Vector2(x, 232), 1.0, time * 7.0 if time < 24.4 or _within(24.9, 25.6) or _within(26.1, 26.8) or time > 27.8 else 0.0, -1.0 if time > 27.8 else 1.0, _since(26.8, 1.2))
		if time > 29.3:
			draw_rect(Rect2(0, 0, 480, 270), NAVY)
			draw_rect(Rect2(0, 236, 480, 3), Color("#a8d4d8", 1.0 - smoothstep(30.0, 31.5, time)))


# Reel two: rain comes in at the desk, and an umbrella comes up by itself.

func _draw_leak() -> void:
	var lamp_on := time < 27.0
	var flash := (_since(7.6, 0.6) + _since(24.4, 0.6)) * (0.4 + 0.6 * float(_wobble % 2))
	_hall(Color("#d8c9a4") if lamp_on else Color("#59607c"))
	_window(Rect2(34, 44, 96, 72), flash)
	_rain(Rect2(36, 46, 92, 68))
	var cab := _opening(15.0, 18.8)
	_elevator(400, cab)
	_dial(400, clampf((time - 7.0) / 2.4, 0.0, 1.0) * 0.6)
	if cab > 0.2 and time < 16.6: # Nobody in it.
		_umbrella(Vector2(404, 206), false)
	# The clock says one minute to six throughout.
	draw_circle(Vector2(240, 66), 19, CREAM)
	draw_arc(Vector2(240, 66), 19, 0, TAU, 32, NAVY, 2.5, true)
	draw_line(Vector2(240, 66), Vector2(240, 66) + Vector2(0, 10).rotated(0.01), NAVY, 3.0)
	draw_line(Vector2(240, 66), Vector2(240, 66) + Vector2(0, -15).rotated(-0.105), NAVY, 2.0)
	# Desk, lamp, bell and hook.
	draw_rect(Rect2(120, 166, 112, 50), Color("#6b3f24"))
	draw_rect(Rect2(114, 160, 124, 8), Color("#8a5a3a"))
	draw_line(Vector2(218, 160), Vector2(218, 138), MUSTARD, 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(208, 140), Vector2(228, 140), Vector2(223, 126), Vector2(213, 126)]), TEAL)
	if lamp_on:
		draw_colored_polygon(PackedVector2Array([Vector2(208, 140), Vector2(228, 140), Vector2(246, 160), Vector2(190, 160)]), Color("#ffdf9a", 0.5))
	var ring := maxf(maxf(_since(9.4, 0.5), _since(10.2, 0.5)), _since(28.6, 1.2))
	_blob(Vector2(140 + sin(time * 60.0) * ring * 2.0, 157), Vector2(9, 6), MUSTARD)
	_bubble(Vector2(140, 128), "ding", ring)
	# The leak, and the bucket under it.
	draw_rect(Rect2(268, 194, 30, 24), Color("#5b5e63"))
	_blob(Vector2(283, 194), Vector2(15, 3.5), Color("#5f98a4"))
	var covered := time > 22.8
	for i: int in 3 if not covered else 0:
		var due: float = [3.6, 4.8, 6.0][i]
		if _within(due - 0.6, due):
			draw_circle(Vector2(283, lerpf(8.0, 190.0, pow((time - due + 0.6) / 0.6, 2.0))), 4.0, Color("#5f98a4"))
		var ripple := _since(due, 0.5)
		if ripple > 0.0:
			for side: float in [-1.0, 1.0]:
				draw_circle(Vector2(283 + side * 14.0 * (1.2 - ripple), 192 - sin((1.0 - ripple) * PI) * 18.0), 2.6, CREAM)
	if _within(16.6, 17.6):
		draw_circle(Vector2(372, lerpf(170.0, 222.0, clampf((time - 16.6) / 0.4, 0.0, 1.0))), 3.6, Color("#5f98a4"))
	var x := _along([[11.0, 176.0], [14.2, 352.0], [19.4, 352.0], [22.6, 250.0], [25.4, 250.0], [26.4, 176.0]])
	var walking := _stride(11.8, 13.7) if time > 11.0 and time < 14.3 else _stride(20.2, 22.4) if _within(19.4, 22.7) else 0.0
	var carries := time > 16.6
	var arm := smoothstep(16.2, 16.7, time) if time < 25.4 else 0.0
	_porter(Vector2(x, FLOOR + (0.0 if time < 11.0 or time > 26.2 else 12.0)), 1.0, walking, -1.0 if time > 19.2 and time < 26.4 else 1.0, arm, _since(15.6, 0.8))
	if time < 11.0 or time > 26.2: # He sits behind the desk.
		draw_rect(Rect2(120, 168, 112, 48), Color("#6b3f24"))
		draw_rect(Rect2(114, 160, 124, 8), Color("#8a5a3a"))
	if carries:
		_umbrella(Vector2(x + (27.0 if time < 19.2 else -27.0), 150.0) if time < 22.8 else Vector2(283, 154), time > 22.8)
	if time > 25.6:
		draw_circle(Vector2(154, 104), 3.0, MUSTARD) # A hook behind the desk.
		_keys(Vector2(154, 111), _since(26.2, 1.0))
	if not lamp_on:
		draw_rect(Rect2(0, 0, 480, 270), Color(NAVY, 0.45))


func _umbrella(at: Vector2, open: bool) -> void:
	draw_line(at + Vector2(0, -30), at + Vector2(0, 28 if open else 10), Color("#6b3f24"), 2.5)
	if open:
		var top := PackedVector2Array()
		for i: int in 17:
			top.append(at + Vector2(-cos(PI * i / 16.0) * 46.0, -30.0 - sin(PI * i / 16.0) * 26.0))
		draw_colored_polygon(top, TEAL)
	else:
		draw_colored_polygon(PackedVector2Array([at + Vector2(-6, 0), at + Vector2(6, 0), at + Vector2(0, -36)]), TEAL)


# Reel three: a set left on in room 45, and what is on it.

func _draw_room() -> void:
	if time < 9.0 or time > 21.0:
		_hall(Color("#b9bca8"))
		_room_door(110, "44", 0.0, NAVY)
		var glow := Color("#a8c4e0").lerp(CREAM, _noise(_wobble) * 0.4)
		_room_door(330, "45", smoothstep(8.4, 8.8, time) if time < 9.0 else 1.0 - smoothstep(21.2, 21.6, time), glow)
		if time > 21.6: # Someone left it on.
			draw_rect(Rect2(306, FLOOR - 3, 48, 3), glow)
			draw_colored_polygon(PackedVector2Array([Vector2(306, FLOOR), Vector2(354, FLOOR), Vector2(368, 232), Vector2(292, 232)]), Color(glow, 0.35))
		var x := _along([[3.0, 30.0], [6.0, 290.0], [21.8, 290.0], [25.4, -30.0]])
		_porter(Vector2(x, FLOOR + 12), 1.0, _stride(3.8, 6.0) if time < 6.1 else _stride(23.0, 25.3) if time > 21.9 else 0.0, 1.0 if time < 21.8 else -1.0, smoothstep(6.3, 6.8, time) * 0.7 if time < 9.0 else 0.0, _since(21.8, 0.7))
		if _within(6.4, 9.0):
			_keys(Vector2(314, 172), _since(7.0, 0.9))
		_bubble(Vector2(330, 92), "ding", _since(28.4, 1.2))
		return
	var flash := _since(11.0, 0.5) * float(_wobble % 2)
	draw_rect(Rect2(0, 0, 480, 270), Color("#232c4a").lerp(CREAM, flash))
	draw_rect(Rect2(0, 222, 480, 48), Color("#1a2036"))
	# A television, and on it a table of six things with nobody behind it.
	draw_rect(Rect2(150, 58, 236, 152), Color("#6b3f24"))
	draw_rect(Rect2(162, 68, 180, 130), Color("#a8c4e0").lerp(CREAM, _noise(_wobble) * 0.25))
	for i: int in 3:
		draw_circle(Vector2(364, 92 + i * 26), 7, MUSTARD)
	draw_line(Vector2(230, 58), Vector2(204, 20), CREAM, 2.0)
	draw_line(Vector2(260, 58), Vector2(292, 16), CREAM, 2.0)
	for x: float in [176.0, 356.0]:
		draw_line(Vector2(x, 210), Vector2(x, 232), Color("#6b3f24"), 6.0)
	draw_rect(Rect2(172, 160, 160, 7), Color("#7a4a2c"))
	draw_rect(Rect2(180, 167, 6, 26), Color("#7a4a2c"))
	draw_rect(Rect2(318, 167, 6, 26), Color("#7a4a2c"))
	draw_circle(Vector2(312, 88), 9, Color("#5f7fa4"))
	var hop := 0.0
	for moment: float in [15.0, 15.5, 16.0]:
		hop = maxf(hop, sin(_since(moment, 0.4) * PI) * 9.0)
	_blob(Vector2(188, 156 - hop), Vector2(8, 4), NAVY)
	_blob(Vector2(200, 156 - (9.0 - hop if hop > 0.0 else 0.0)), Vector2(8, 4), NAVY)
	draw_rect(Rect2(216, 134, 14, 26), TEAL)
	_blob(Vector2(246 + sin(time * 60.0) * _since(13.2, 0.7) * 2.0, 156), Vector2(8, 6), MUSTARD)
	_keys(Vector2(268, 140), _since(19.2, 0.9))
	_blob(Vector2(292, 157), Vector2(11, 4), CREAM)
	var drop := _since(17.6, 0.6)
	for side: float in [-1.0, 1.0]:
		if drop > 0.0:
			draw_circle(Vector2(292 + side * 10.0 * (1.3 - drop), 152 - sin((1.0 - drop) * PI) * 18.0), 2.5, Color("#3f7fa0"))
	draw_rect(Rect2(310, 136, 14, 22), Color("#8a929a").lerp(CREAM, _since(11.0, 0.6)))
	_bubble(Vector2(246, 128), "ding", _since(13.2, 0.8), NAVY)
	_porter(Vector2(_along([[9.0, 20.0], [10.4, 84.0]]), 250), 1.25, time * 7.0 if time < 10.4 else 0.0, 1.0, _since(20.0, 0.9), _since(20.6, 0.5))
