class_name TapePicture
extends TapeArt
## What the tape in the player shows. The player sets `tape`, `time` and `speed`.

const TALK: Dictionary[String, Array] = { # Puppet lines: start, end, who.
	"puppets": [[3.0, 8.5, 0], [9.0, 14.0, 1], [14.5, 20.5, 0], [21.0, 26.5, 1], [27.0, 33.0, 0], [33.5, 39.0, 1], [39.5, 45.0, 0]],
}

var tape := ""
var time := 0.0
## 1 is playing, 0 is a still frame, and more is winding.
var speed := 0.0

var _film: VideoStreamPlayer
var _showing := ""
var _settle := 0


func _init() -> void:
	_film = VideoStreamPlayer.new()
	_film.position = Vector2(60, 0)
	_film.size = Vector2(360, 270)
	_film.expand = true
	_film.volume = 0.0
	_film.hide()
	add_child(_film)


func _process(delta: float) -> void:
	super(delta)
	var now := TapeStock.resolve(tape, time)
	var is_film: bool = not tape.is_empty() and TapeStock.info(now[0]).has("film")
	_film.visible = is_film
	if is_film:
		_run_film(now[0], now[1])
	elif _film.is_playing():
		_film.stop()
		_showing = ""


## Keeps the film at the tape's place. It only decodes while somebody looks.
func _run_film(id: String, at: float) -> void:
	if not is_watched():
		_film.paused = true
		return
	if _showing != id:
		_film.stream = load(TapeStock.FILMS % id) as VideoStream
		_showing = id
		_film.play()
		_settle = 4
	elif not _film.is_playing():
		_film.play()
	if absf(_film.stream_position - at) > (0.6 if speed == 1.0 else 0.12) and _settle <= 0:
		_film.stream_position = at
		_settle = 4
	_settle -= 1
	_film.paused = speed != 1.0 and _settle <= 0


func _draw() -> void:
	if tape.is_empty():
		fill(Color("#10204a"))
		words("NO TAPE", Vector2(240, 146), 26, CREAM, "terminal")
		return
	var now := TapeStock.resolve(tape, time)
	var t: float = now[1]
	match String(now[0]):
		"ident": _ident(t)
		"signoff": _sign_off(t)
		"leader": _leader(t)
		"puppets": _puppets(t)
		"doors": _doors(t)
		"evening": _evening(t)
		"hearth": _hearth(t)
		"quiz": _quiz(t)
		"blank": _blank(t)
		_: fill(Color.BLACK)
	if speed != 0.0 and speed != 1.0: # Winding leaves noise bars.
		for i: int in 3:
			snow(0.8, Rect2(0, fposmod(clock * 90.0 * signf(speed) + i * 96.0, 300.0) - 30.0, 480, 22).intersection(FRAME))


func _ident(t: float) -> void:
	fill(NAVY)
	var sunk := smoothstep(0.5, 7.0, t)
	for i: int in 3:
		var reach := smoothstep(1.0 + i * 0.35, 4.0 + i * 0.35, t) * 480.0
		draw_rect(Rect2(0 if i % 2 == 0 else 480.0 - reach, 214 + i * 12, reach, 8), [ORANGE, MUSTARD, TEAL][i])
	star(Vector2(240, 128), 44, lerpf(-0.9, 0.5, sunk))
	var shown := smoothstep(6.0, 8.0, t)
	words("VESPER", Vector2(240, 172), 38, Color(CREAM, shown), "round")
	words("STAY WITH US", Vector2(240, 196), 14, Color(ORANGE, smoothstep(8.5, 10.0, t)), "sign")
	draw_rect(FRAME, Color(0, 0, 0, smoothstep(12.8, 14.0, t)))


func _sign_off(t: float) -> void:
	blend(Rect2(0, 0, 480, 220), DUSK)
	draw_circle(Vector2(330, 90 + t * 4.0), 15, Color("#ffd890"))
	skyline(205, 110, Color("#26233f"), 5, 0.05)
	var dark := smoothstep(6.0, 28.0, t)
	skyline(240, 130, INK, 11, 0.16 * (1.0 - dark))
	draw_rect(Rect2(0, 239, 480, 31), INK)
	words("THIS CONCLUDES OUR BROADCAST DAY", Vector2(240, 44), 17, Color(CREAM, smoothstep(1.5, 3.0, t) * (1.0 - smoothstep(11.0, 12.0, t))), "sign")
	words("STAY WITH US", Vector2(240, 44), 20, Color(CREAM, smoothstep(13.0, 14.0, t)), "sign")
	draw_rect(FRAME, Color(0, 0, 0, smoothstep(26.0, 31.0, t) * 0.96))
	if t > 26.0: # One window stays lit.
		draw_rect(Rect2(296, 150, 4, 5), Color("#ffd890"))


func _leader(t: float) -> void:
	fill(Color("#b8ae98"))
	var count := 8 - int(t)
	draw_line(Vector2(0, 135), Vector2(480, 135), INK, 2)
	draw_line(Vector2(240, 0), Vector2(240, 270), INK, 2)
	if t < 7.0:
		draw_arc(Vector2(240, 135), 150, -PI / 2.0, -PI / 2.0 + maxf(fmod(t, 1.0), 0.02) * TAU, 40, Color(0, 0, 0, 0.18), 300)
	draw_arc(Vector2(240, 135), 112, 0, TAU, 64, INK, 3)
	draw_arc(Vector2(240, 135), 98, 0, TAU, 64, INK, 3)
	words(str(maxi(count, 2)), Vector2(240, 184), 140, INK, "sign")
	if t > 7.4: # It never gets to 1.
		words("ALMOST", Vector2(240, 226), 13, INK, "typed")
	for i: int in 5:
		var at := Vector2(fposmod(sin(floorf(clock * 12.0) * (i + 3.7)) * 9000.0, 480.0), fposmod(sin(floorf(clock * 12.0) * (i + 1.3)) * 7000.0, 270.0))
		draw_line(at, at + Vector2(1, 14 + i * 4), Color(0, 0, 0, 0.35), 1)


func _puppets(t: float) -> void:
	fill(Color("#6e2a24"))
	blend(Rect2(60, 36, 360, 170), [Color("#5a86a0"), Color("#d8c890")])
	for i: int in 4: # Painted hills and a cardboard sun.
		draw_circle(Vector2(100 + i * 100, 240 + (i % 2) * 16), 76, Color("#5c7a48") if i % 2 == 0 else Color("#4c6a42"))
	draw_circle(Vector2(350, 72), 18, Color("#e8b040"))
	draw_line(Vector2(350, 36), Vector2(350, 56), INK, 1)
	var who := -1
	for line: Array in TALK.puppets:
		if t >= line[0] and t < line[1]:
			who = line[2]
	_puppet(Vector2(170, 196), Color("#c9652a"), who == 0, 0, t)
	if t < 45.2:
		_puppet(Vector2(310, 196), Color("#2f6f73"), who == 1, 1, t)
	draw_rect(Rect2(0, 200, 480, 70), Color("#8a3a30"))
	draw_rect(Rect2(0, 200, 480, 6), MUSTARD)
	words("THE BUTTON HOUR", Vector2(240, 226), 18, CREAM, "round")
	for i: int in 14: # Curtain folds.
		for side: float in [0.0, 1.0]:
			if i < 6:
				draw_rect(Rect2(side * 470.0 + (1.0 - 2.0 * side) * i * 10.0, 0, 10, 200), Color("#8a2f28") if i % 2 == 0 else Color("#752620"))
	draw_rect(Rect2(0, 0, 480, 36), Color("#8a2f28"))
	for i: int in 16:
		draw_circle(Vector2(15 + i * 30, 36), 15, Color("#752620") if i % 2 == 0 else Color("#8a2f28"))
	words("EPISODE 13 OF 12", Vector2(400, 262), 10, Color(CREAM, 0.7), "typed")


func _puppet(at: Vector2, coat: Color, talks: bool, kind: int, t: float) -> void:
	var bob := absf(sin(t * 9.0)) * 7.0 if talks else sin(t * 1.4 + kind) * 1.5
	var head := at + Vector2(sin(t * 1.1 + kind * 2.0) * 4.0, -62 - bob)
	draw_colored_polygon([at + Vector2(-34, 20), head + Vector2(-16, 14), head + Vector2(16, 14), at + Vector2(34, 20)], coat)
	draw_circle(head, 27, Color("#e8d0a8") if kind == 0 else Color("#b8c8a0"))
	for i: int in 9: # Wool hair.
		draw_circle(head + Vector2.UP.rotated(-1.2 + i * 0.3) * 26.0, 7, Color("#4a3020") if kind == 0 else Color("#d8d0c0"))
	for side: float in [-1.0, 1.0]: # Button eyes, four holes each.
		var eye := head + Vector2(side * 10, -3)
		draw_circle(eye, 6, INK)
		for hole: Vector2 in [Vector2(-1.8, -1.8), Vector2(1.8, -1.8), Vector2(-1.8, 1.8), Vector2(1.8, 1.8)]:
			draw_circle(eye + hole, 0.9, Color("#8a8890"))
	var mouth := 3.0 + (absf(sin(t * 13.0)) * 8.0 if talks else 0.0)
	draw_rect(Rect2(head.x - 9, head.y + 9, 18, mouth), Color("#5a1c18"))
	draw_line(at + Vector2(30, 10), at + Vector2(44, -26 - bob), coat, 11)
	draw_circle(at + Vector2(44, -30 - bob), 8, Color("#e8d0a8") if kind == 0 else Color("#b8c8a0"))


func _doors(t: float) -> void:
	fill(Color("#3c443f"))
	draw_rect(Rect2(0, 196, 480, 74), Color("#2a302d"))
	var open := smoothstep(9.0, 11.0, t) * (1.0 - smoothstep(23.0, 25.0, t))
	draw_rect(Rect2(160, 46, 160, 152), Color("#181c1a"))
	draw_rect(Rect2(170, 54, 140, 144), Color("#c4ccb8") if open > 0.0 else INK)
	draw_rect(Rect2(182, 66, 116, 132), Color("#98a090"))
	for side: float in [-1.0, 1.0]:
		draw_rect(Rect2((170 if side < 0 else 240) + side * open * 66.0, 54, 70, 144).intersection(Rect2(160, 54, 160, 144)), Color("#6c7670"))
	draw_line(Vector2(240 - open * 66.0, 54), Vector2(240 - open * 66.0, 198), INK, 1)
	draw_line(Vector2(240 + open * 66.0, 54), Vector2(240 + open * 66.0, 198), INK, 1)
	if open > 0.05:
		draw_colored_polygon([Vector2(240 - 68 * open, 198), Vector2(240 + 68 * open, 198), Vector2(240 + 130 * open, 270), Vector2(240 - 130 * open, 270)], Color(0.85, 0.9, 0.78, 0.25))
	draw_circle(Vector2(240, 36), 5, Color("#e8f0d0") if t > 8.0 and t < 25.0 else Color("#4c544f"))
	# While they stand open, the mat dips, as mats do.
	var weight := smoothstep(14.0, 14.4, t) * (1.0 - smoothstep(15.4, 15.8, t))
	draw_rect(Rect2(178, 214 + weight * 3.0, 124, 18 - weight * 3.0), Color("#1e2320"))
	draw_rect(Rect2(76, 150, 40, 48), Color("#242a27"))
	for i: int in 7:
		draw_line(Vector2(96, 150), Vector2(96, 150) + Vector2(-30 + i * 10, -46 + absf(i - 3.0) * 8.0) + Vector2(sin(t * 2.0) * weight * 4.0, 0), Color("#566a58"), 4)
	for y: int in range(0, 270, 3):
		draw_line(Vector2(0, y), Vector2(480, y), Color(0, 0, 0, 0.16), 1)
	words("CAM 04   LEVEL 45", Vector2(14, 24), 14, Color("#e8f0d0"), "terminal", HORIZONTAL_ALIGNMENT_LEFT)
	words("17:59:%02d" % (24 + int(t)), Vector2(390, 24), 14, Color("#e8f0d0"), "terminal", HORIZONTAL_ALIGNMENT_LEFT)
	words("OCCUPANTS: %d" % (1 if t > 15.6 else 0), Vector2(14, 258), 14, Color("#e8f0d0"), "terminal", HORIZONTAL_ALIGNMENT_LEFT)


func _evening(t: float) -> void:
	blend(Rect2(0, 0, 480, 180), DUSK)
	skyline(180, 100, Color("#1c1c34"), 21, 0.1)
	draw_rect(Rect2(0, 176, 480, 94), Color("#101a30"))
	for x: float in [168.0, 312.0]: # Two chairs, still turning a little.
		var wide := 26.0 + 7.0 * sin(t * 0.8 + x) * maxf(1.0 - t / 18.0, 0.0)
		draw_rect(Rect2(x - wide, 104, wide * 2.0, 76), Color("#4a2c20"))
		draw_rect(Rect2(x - wide * 0.8, 112, wide * 1.6, 60), Color("#5c3828"))
	draw_colored_polygon([Vector2(70, 178), Vector2(410, 178), Vector2(436, 252), Vector2(44, 252)], Color("#8a5a34"))
	draw_rect(Rect2(62, 172, 356, 9), Color("#a87044"))
	for i: int in 3:
		draw_rect(Rect2(54 - i * 3, 204 + i * 14, 372 + i * 6, 8), [ORANGE, MUSTARD, TEAL][i])
	for x: float in [168.0, 312.0]:
		draw_colored_polygon([Vector2(x - 20, 170), Vector2(x + 14, 170), Vector2(x + 18, 176), Vector2(x - 24, 176)], CREAM)
	draw_line(Vector2(228, 172), Vector2(222, 146), INK, 3) # A microphone.
	draw_circle(Vector2(221, 143), 5, INK)
	draw_rect(Rect2(258, 158, 12, 14), Color("#e8e0d0")) # Tea, steaming.
	for i: int in 3:
		draw_circle(Vector2(264 + sin(t * 1.3 + i) * 3.0, 152 - fposmod(t * 7.0 + i * 9.0, 27.0)), 2.5, Color(1, 1, 1, 0.14))
	dial(Vector2(240, 50), 22)
	if t > 2.0 and t < 38.0:
		draw_rect(Rect2(34, 214, 190, 38), Color(NAVY, 0.92))
		draw_rect(Rect2(34, 214, 5, 38), ORANGE)
		words("EVENING EDITION", Vector2(48, 231), 15, CREAM, "bold", HORIZONTAL_ALIGNMENT_LEFT)
		words("Undated" if t < 23.0 else "Tonight, as ever", Vector2(48, 246), 11, Color("#e9b48a"), "sign", HORIZONTAL_ALIGNMENT_LEFT)
	if t < 1.5:
		snow(1.0 - t / 1.5)


func _hearth(t: float) -> void:
	fill(Color("#5a3426"))
	for row: int in 12:
		for column: int in 11:
			draw_rect(Rect2(column * 50 - (row % 2) * 25, row * 23, 47, 20), Color("#7a4630").darkened(fposmod(row * 7.3 + column * 3.1, 1.0) * 0.25))
	draw_rect(Rect2(110, 70, 260, 200), Color("#160c0a"))
	draw_rect(Rect2(70, 48, 340, 20), Color("#8a5a34"))
	for i: int in 3:
		var stocking := Vector2(150 + i * 80, 68)
		draw_rect(Rect2(stocking, Vector2(18, 36)), [ORANGE, TEAL, MUSTARD][i])
		draw_rect(Rect2(stocking + Vector2(0, 30), Vector2(30, 14)), [ORANGE, TEAL, MUSTARD][i])
		draw_rect(Rect2(stocking - Vector2(2, 0), Vector2(22, 9)), CREAM)
	words("IVY", Vector2(319, 77), 9, INK, "typed")
	for layer: int in 3:
		var flame := PackedVector2Array([Vector2(330 - layer * 26, 236)])
		flame.append(Vector2(150 + layer * 26, 236))
		for i: int in 15:
			var x := lerpf(150 + layer * 26, 330 - layer * 26, i / 14.0)
			var high := (92.0 - layer * 24.0) * sin(PI * i / 14.0) * (0.72 + 0.28 * sin(t * (5.0 + i % 3) + i * 1.9 + layer)) + 2.0
			flame.append(Vector2(x, 235.5 - high - (i % 2) * 11.0 * sin(PI * i / 14.0)))
		draw_colored_polygon(flame, [Color("#c84018"), Color("#f08828"), Color("#ffd870")][layer])
	for log_at: Vector2 in [Vector2(146, 226), Vector2(166, 212)]:
		draw_rect(Rect2(log_at, Vector2(480 - 2.0 * log_at.x, 15)), Color("#3a2018"))
		draw_circle(log_at + Vector2(0, 7.5), 7.5, Color("#a06a40"))
	draw_rect(Rect2(110, 240, 260, 30), Color("#241410"))


func _quiz(t: float) -> void:
	fill(NAVY)
	for i: int in 16:
		var way := Vector2.RIGHT.rotated(TAU * i / 16.0 + t * 0.1) * 400.0
		draw_colored_polygon([Vector2(240, 90), Vector2(240, 90) + way, Vector2(240, 90) + way.rotated(TAU / 32.0)], Color(ORANGE, 0.2))
	const ROOMS: Array[Array] = [["It has one door.", "It opens in, then out."], ["It is warm.", "Someone just left it."], ["It is never", "on the same floor twice."], ["The contestant", "is standing in it."]]
	var round_number := mini(int(t / 8.0), 3)
	var into := fmod(t, 8.0) if t < 32.0 else 7.0
	words("NAME THAT ROOM", Vector2(240, 46), 30, CREAM, "round")
	draw_rect(Rect2(90, 66, 300, 96), INK)
	draw_rect(Rect2(90, 66, 300, 96), MUSTARD, false, 4)
	words(ROOMS[round_number][0], Vector2(240, 104), 20, CREAM, "sign")
	if into > 2.0:
		words(ROOMS[round_number][1], Vector2(240, 134), 20, CREAM, "sign")
	for i: int in 3:
		var x := 90.0 + i * 110.0
		draw_rect(Rect2(x, 186, 80, 84), [ORANGE, MUSTARD, TEAL][i])
		draw_rect(Rect2(x + 8, 196, 64, 26), INK)
		var score := (round_number + (1 if into > 4.0 else 0)) * 45 if i == 1 else 0
		words(str(score), Vector2(x + 40, 217), 19, Color("#ffb050"), "terminal")
		if i == 1 and into > 4.0: # The middle desk always buzzes. Nobody is at it.
			draw_circle(Vector2(x + 40, 178), 9, Color("#ff5030") if fmod(clock, 0.4) < 0.25 else Color("#6a2018"))
	if into > 5.0:
		words(["THE ELEVATOR", "THE GREEN ROOM", "THIS ONE", "CORRECT"][round_number], Vector2(240, 258), 24, CREAM, "bold")


func _blank(t: float) -> void:
	fill(INK)
	# For a few seconds there is a window, a sill, and a low orange star.
	var clear := smoothstep(17.0, 20.0, t) * (1.0 - smoothstep(27.0, 28.0, t))
	if clear > 0.0:
		blend(Rect2(120, 30, 240, 170), DUSK)
		skyline(200, 70, Color("#1c1c34"), 46, 0.0)
		draw_rect(Rect2(0, 0, 120, 270), Color("#17130f"))
		draw_rect(Rect2(360, 0, 120, 270), Color("#17130f"))
		draw_rect(Rect2(0, 200, 480, 70), Color("#201812"))
		draw_rect(Rect2(0, 0, 480, 30), Color("#17130f"))
		draw_line(Vector2(240, 30), Vector2(240, 200), Color("#17130f"), 6)
		draw_circle(Vector2(292, 128), 8, ORANGE)
		words("I V Y", Vector2(180, 150), 34, Color(1, 1, 1, 0.3 * smoothstep(22.0, 24.0, t)), "hand") # On the breath on the glass.
	snow(1.0 - clear * 0.9)
