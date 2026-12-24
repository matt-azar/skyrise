extends Control
## The engravings in the library's books: windows, maps and plans.

const INK := Color("2a2622")
const RED := Color("8a2f22")
const LIT := Color("f0c46a")
const NIGHT := Color("26343a")

## The rooms of the lower storey, as [name, x, z, x, z] in meters. The library
## wall hides one more.
const ROOMS: Array[Array] = [
	["Foyer", -8.0, 1.3, 8.0, 4.3], ["Salon", -8.0, 4.3, 8.0, 15.0], ["Kitchen", -20.0, -5.0, -8.0, 5.0], ["Dining", -20.0, 5.0, -8.0, 15.0],
	["Games", -20.0, -15.0, -4.5, -5.0], ["Music", -4.5, -15.0, 7.5, -5.0], ["Study", 7.5, -15.0, 20.0, -5.0], ["", 8.0, -5.0, 12.0, 0.0],
	["Library", 8.0, 0.0, 20.0, 15.0],
]

var kind := ""


func wanted_size() -> Vector2:
	match kind:
		"plan", "drafts":
			return Vector2(672, 540)
		"city_full", "city_one", "route":
			return Vector2(672, 640)
	return Vector2(672, 520)


func _draw() -> void:
	match kind:
		"plan":
			_plan()
		"drafts":
			_plan()
			for i: int in 5:
				var from := _spot(16.0, 0.6)
				var way := Vector2.DOWN.rotated((i - 2) * 0.55)
				var line := PackedVector2Array()
				for step: int in 12:
					line.append(from + way * step * 13.0 + way.orthogonal() * sin(step * 0.9 + i) * 7.0)
				draw_polyline(line, RED, 3.0, true)
		"city_full":
			_city(1.0)
		"city_one":
			_city(0.0)
		"route":
			_route()
		_:
			_window()


func _spot(x: float, z: float) -> Vector2:
	return Vector2(336 + x * 16.4, 262 + z * 16.4)


func _plan() -> void:
	for room: Array in ROOMS:
		var low := _spot(room[1], room[2])
		var rect := Rect2(low, _spot(room[3], room[4]) - low)
		draw_rect(rect, INK, false, 4.0)
		draw_string(Lettering.font("serif"), low + Vector2(10, 32), room[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, INK)
	var corner := _spot(12, -5)
	draw_rect(Rect2(corner, _spot(20, 0) - corner), INK, false, 4.0)
	draw_string(Lettering.font("hand"), corner + Vector2(46, 56), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 60, RED)
	var lift := _spot(-1.2, -1.4)
	draw_rect(Rect2(lift, _spot(1.2, 1.3) - lift), INK, false, 3.0)
	draw_line(lift, _spot(1.2, 1.3), INK, 1.5, true)
	draw_line(_spot(1.2, -1.4), _spot(-1.2, 1.3), INK, 1.5, true)


func _city(lit: float) -> void:
	draw_rect(Rect2(0, 0, 672, 640), NIGHT)
	var dice := RandomNumberGenerator.new()
	dice.seed = 1931
	for column: int in 12:
		for row: int in 16:
			var block := Rect2(8 + column * 55, 8 + row * 39, 46, 31)
			if column in [4, 5, 6] and row < 5: # The park.
				draw_rect(block.grow(3), Color("2f463c"))
				continue
			draw_rect(block, Color("33454b"))
			for i: int in 16:
				var at := block.position + Vector2(4 + (i % 8) * 5, 5 + floori(i / 8.0) * 14 + dice.randf() * 6)
				if dice.randf() < lit * 0.95:
					draw_rect(Rect2(at, Vector2(3, 4)), LIT)
	var here := Vector2(8 + 5 * 55 + 23, 8 + 6 * 39 + 15)
	if lit < 0.5:
		draw_rect(Rect2(here - Vector2(3, 3), Vector2(6, 6)), LIT)
	draw_arc(here, 26, 0, TAU, 40, Color("d8674a"), 3.0, true)


func _route() -> void:
	var stops: Array[Array] = [[60, 590, "Curb"], [220, 590, "Desk"], [330, 590, "Elevator"], [330, 330, "Floor 52 (wrong)"], [330, 90, "80"], [470, 90, "Coat"], [610, 90, "Table"]]
	var line := PackedVector2Array()
	for stop: Array in stops:
		line.append(Vector2(stop[0], stop[1]))
	draw_polyline(line, RED, 4.0, true)
	for i: int in 23:
		draw_line(Vector2(300, 590 - i * 23), Vector2(318, 590 - i * 23), INK, 2.0)
	for stop: Array in stops:
		draw_circle(Vector2(stop[0], stop[1]), 9.0, INK)
		draw_string(Lettering.font("serif"), Vector2(stop[0] + 12, stop[1] - 18), stop[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, INK)


## A window across the way, with what is in it.
func _window() -> void:
	draw_rect(Rect2(96, 0, 480, 520), Color("5a4a3c"))
	for row: int in 13: # Bricks.
		draw_line(Vector2(96, row * 40), Vector2(576, row * 40), Color("4a3b30"), 3.0)
		for column: int in 7:
			var x := 96 + column * 80 + (40 if row % 2 else 0)
			if x < 576:
				draw_line(Vector2(x, row * 40), Vector2(x, row * 40 + 40), Color("4a3b30"), 3.0)
	var pane := Rect2(196, 70, 280, 370)
	draw_rect(pane.grow(16), Color("d8ccb0"))
	draw_rect(pane, NIGHT if kind == "watcher" else LIT)
	match kind:
		"reader":
			draw_rect(Rect2(206, 340, 90, 100), INK)
			draw_colored_polygon(PackedVector2Array([Vector2(226, 280), Vector2(276, 280), Vector2(292, 330), Vector2(210, 330)]), Color("fff2c8"))
			draw_rect(Rect2(332, 250, 104, 190), INK)
			draw_rect(Rect2(320, 340, 130, 100), INK)
			draw_colored_polygon(PackedVector2Array([Vector2(300, 318), Vector2(346, 306), Vector2(352, 350), Vector2(306, 358)]), Color("8a2f22"))
		"supper":
			draw_rect(Rect2(256, 344, 160, 10), INK)
			draw_rect(Rect2(330, 350, 12, 90), INK)
			for x: float in [212.0, 432.0]:
				draw_rect(Rect2(x, 280, 12, 160), INK)
				draw_rect(Rect2(x + (0 if x < 300 else -30), 362, 42, 10), INK)
			draw_rect(Rect2(333, 304, 6, 40), INK)
			draw_circle(Vector2(336, 298), 6, Color("fff2c8"))
		"party":
			for i: int in 6: # Balloons, streamers and glasses. No guests in this one either.
				draw_circle(Vector2(220 + i * 46, 130 + (i % 3) * 26), 20, INK if i % 2 else Color("8a2f22"))
				draw_line(Vector2(220 + i * 46, 150 + (i % 3) * 26), Vector2(226 + i * 46, 260 + (i % 2) * 30), INK, 2.0, true)
			draw_rect(Rect2(206, 380, 260, 60), INK)
			for i: int in 5:
				draw_colored_polygon(PackedVector2Array([Vector2(230 + i * 48, 344), Vector2(254 + i * 48, 344), Vector2(242 + i * 48, 366)]), INK)
				draw_line(Vector2(242 + i * 48, 362), Vector2(242 + i * 48, 380), INK, 3.0)
		"vacant":
			draw_line(Vector2(336, 70), Vector2(336, 170), INK, 3.0)
			draw_circle(Vector2(336, 182), 15, Color("fff8e0"))
			draw_line(Vector2(196, 400), Vector2(476, 400), Color("a8803c"), 3.0)
		"watcher":
			draw_line(Vector2(290, 440), Vector2(330, 320), Color("0c1214"), 8.0, true)
			draw_line(Vector2(376, 440), Vector2(336, 320), Color("0c1214"), 8.0, true)
			draw_line(Vector2(260, 270), Vector2(400, 336), Color("0c1214"), 26.0, true)
			draw_circle(Vector2(258, 269), 15, Color("88a4ac"))
	draw_rect(Rect2(331, 70, 10, 370), Color("d8ccb0"))
	draw_rect(Rect2(196, 245, 280, 10), Color("d8ccb0"))
