class_name BlueprintSheet
extends Control
## Draws the framed blueprints: the tower's front, the mezzanine's plan and a
## cut through the hall.

const PAPER := Color("17375c")
const INK := Color("d6e4f0")
const FAINT := Color("d6e4f055")

var kind := "plan"

var _light: Font = Lettering.font("sign_light")
var _bold: Font = Lettering.font("sign")


func _init(new_kind: String, new_size: Vector2) -> void:
	kind = new_kind
	size = new_size


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	for i: int in ceili(size.x / 31.0):
		draw_line(Vector2(i * 31, 0), Vector2(i * 31, size.y), Color("ffffff0a"), 1)
	for i: int in ceili(size.y / 31.0):
		draw_line(Vector2(0, i * 31), Vector2(size.x, i * 31), Color("ffffff0a"), 1)
	draw_rect(Rect2(Vector2(16, 16), size - Vector2(32, 32)), INK, false, 3)
	call("_draw_" + kind)


func _title(sheet: String, title: String, note: String) -> void:
	var corner := size - Vector2(16, 16) - Vector2(270, 92)
	draw_rect(Rect2(corner, Vector2(270, 92)), PAPER)
	draw_rect(Rect2(corner, Vector2(270, 92)), INK, false, 2)
	_words(title, corner + Vector2(12, 30), 21, _bold)
	_words(note, corner + Vector2(12, 54), 14)
	_words("Corwin Hale, Architect        %s" % sheet, corner + Vector2(12, 78), 14)


func _words(text: String, at: Vector2, points: int, font: Font = _light, ink := INK) -> void:
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink)


## The front of the tower, with every stop the elevator has.
func _draw_elevation() -> void:
	const COUNT := 88 # The drawing has four more floors than the model.
	var ground := size.y - 126.0
	var high := (ground - 60.0) / COUNT
	var wide := 40.0 / 4.0 * high
	var left := size.x * 0.36 - wide / 2.0
	for i: int in COUNT + 1:
		draw_line(Vector2(left, ground - i * high), Vector2(left + wide, ground - i * high), INK if i % 10 == 0 or i == COUNT else FAINT, 1.5)
	for i: int in 11:
		draw_line(Vector2(left + i * wide / 10.0, ground), Vector2(left + i * wide / 10.0, ground - COUNT * high), INK if i % 10 == 0 else FAINT, 2 if i % 10 == 0 else 1)
	draw_line(Vector2(40, ground), Vector2(size.x - 40, ground), INK, 3)
	draw_line(Vector2(left + wide / 2.0, ground - COUNT * high), Vector2(left + wide / 2.0, ground - COUNT * high - 26), INK, 2)
	var last := INF
	for stop: Dictionary in Building.stops_above_ground():
		var y: float = ground - (int(stop.level) - 0.5) * high
		draw_rect(Rect2(left, y - high / 2.0, wide, high), Color("d6e4f0aa"))
		var text_y := minf(y, last - 17.0)
		last = text_y
		draw_line(Vector2(left + wide, y), Vector2(left + wide + 26, text_y), FAINT, 1)
		_words("%s  %s" % [stop.label, Visited.name_of(stop)], Vector2(left + wide + 32, text_y + 5), 15)
	for i: int in range(10, COUNT, 10):
		_words(str(i), Vector2(left - 26, ground - i * high + 5), 13)
	_words("88 storeys", Vector2(34, 56), 22, _bold)
	_words("Service floors not shown.", Vector2(34, 80), 14)
	_title("A-3", "South Elevation", "Rev. 6   Approved 9 Feb 1969")


## The floor you stand on, from the same data it is built from.
func _draw_plan() -> void:
	var data := Building.read_json("res://data/floors/lobby.json")
	var scale_by := minf((size.x - 110.0) / 41.0, (size.y - 150.0) / 31.0)
	var middle := Vector2(size.x / 2.0, 44.0 + 15.3 * scale_by)
	var spot := func(at: Array) -> Vector2: return middle + Vector2(at[0], at[1]) * scale_by
	for room: Dictionary in data.rooms:
		if int(room.get("storey", 0)) != 1:
			continue
		var from: Vector2 = spot.call([room.rect[0], room.rect[1]])
		var to: Vector2 = spot.call([room.rect[2], room.rect[3]])
		draw_rect(Rect2(from, to - from), Color("d6e4f014"))
		draw_rect(Rect2(from, to - from), FAINT, false, 1)
		if to.x - from.x > 150.0:
			_words(String(room.id).replace("_", " ").capitalize(), Vector2((from.x + to.x) / 2.0 - 44, (from.y + to.y) / 2.0 + 5), 17, _bold)
	for wall: Dictionary in data.walls:
		if float(wall.get("height", 7.0)) > 5.0 or int(wall.get("storey", 0)) == 1:
			draw_line(spot.call(wall.from), spot.call(wall.to), INK, 6)
			for opening: Dictionary in wall.get("openings", []):
				if float(opening.get("sill", 0.0)) > 3.0 or int(wall.get("storey", 0)) == 1:
					var along := (Vector2(wall.to[0], wall.to[1]) - Vector2(wall.from[0], wall.from[1])).normalized()
					var at: Vector2 = Vector2(wall.from[0], wall.from[1]) + along * opening.at
					var half: Vector2 = along * opening.width / 2.0
					draw_line(spot.call([at.x - half.x, at.y - half.y]), spot.call([at.x + half.x, at.y + half.y]), PAPER, 8)
					if opening.kind == "window":
						draw_line(spot.call([at.x - half.x, at.y - half.y]), spot.call([at.x + half.x, at.y + half.y]), INK, 1.5)
	for flight: Dictionary in data.get("stairs", []):
		for i: int in 20:
			var z: float = flight.at[1] - flight.run * i / 19.0
			draw_line(spot.call([flight.at[0] - flight.width / 2.0, z]), spot.call([flight.at[0] + flight.width / 2.0, z]), FAINT, 1.5)
		_words("DN", spot.call([flight.at[0] - 0.4, 4.9]), 14)
	for i: int in 6: # Six shafts. There are five pairs of doors.
		var x := -7.0 + i * 2.8
		draw_rect(Rect2(spot.call([x - 1.1, -1.1]), Vector2(2.2, 2.2) * scale_by), INK, false, 1.5)
		draw_line(spot.call([x - 1.1, -1.1]), spot.call([x + 1.1, 1.1]), FAINT, 1)
		draw_line(spot.call([x + 1.1, -1.1]), spot.call([x - 1.1, 1.1]), FAINT, 1)
	_words("OPEN TO HALL", spot.call([-2.4, 9.5]), 16)
	_words("N", Vector2(size.x - 60, 60), 24, _bold)
	draw_line(Vector2(size.x - 52, 100), Vector2(size.x - 52, 68), INK, 2)
	_title("A-7", "Mezzanine Plan", "Rev. 2   Approved 30 June 1970")


## A cut from north to south through the hall. The shaft does not stop.
func _draw_section() -> void:
	var by := minf((size.x - 120.0) / 32.0, 46.0)
	var ground := size.y * 0.56
	var spot := func(z: float, y: float) -> Vector2: return Vector2(size.x / 2.0 + z * by, ground - y * by)
	var thick := func(z0: float, y0: float, z1: float, y1: float) -> void:
		draw_rect(Rect2(spot.call(z0, y1), Vector2(z1 - z0, y1 - y0) * by), Color("d6e4f0cc"))
	thick.call(-15.3, -0.3, 15.3, 0.0)
	thick.call(-15.3, 7.0, 15.3, 7.3)
	thick.call(-15.0, 3.4, -5.0, 3.6)
	thick.call(1.3, 3.4, 4.0, 3.6)
	for z: float in [-15.0, -5.0, 1.3, 15.0]:
		thick.call(z - 0.1, 0.0, z + 0.1, 7.0)
	for i: int in 20:
		draw_line(spot.call(9.3 - 5.3 * i / 19.0, i * 0.18), spot.call(9.3 - 5.3 * i / 19.0, (i + 1) * 0.18), INK, 2)
		draw_line(spot.call(9.3 - 5.3 * i / 19.0, (i + 1) * 0.18), spot.call(9.3 - 5.3 * mini(i + 1, 19) / 19.0, (i + 1) * 0.18), INK, 2)
	for z: float in [4.5, 10.5]:
		draw_rect(Rect2(spot.call(z - 0.45, 7.0), Vector2(0.9, 7.0) * by), FAINT, false, 1.5)
	for side: float in [-1.15, 1.15]: # Down past the bottom of the sheet.
		draw_dashed_line(spot.call(side, 7.0), Vector2(size.x / 2.0 + side * by, size.y - 18), INK, 2, 9)
	draw_rect(Rect2(spot.call(-1.0, 2.6), Vector2(2.0, 2.6) * by), INK, false, 2)
	_words("Hall", spot.call(11.4, 4.6), 18, _bold)
	_words("Reading room", spot.call(-12.4, 5.0), 18, _bold)
	_words("Service", spot.call(-11.4, 1.5), 18, _bold)
	_words("Bridge", spot.call(1.7, 3.95), 14)
	_words("7.0 m", spot.call(12.6, 6.5), 14)
	_words("+3.6", spot.call(-14.6, 3.85), 14)
	for i: int in 3:
		_words(["B1", "B2", "B3"][i], spot.call(1.5, -1.6 - i * 1.5), 14)
	_words("Shaft continues. See sheet A-0.", Vector2(34, size.y - 60), 15)
	_words("Sheet A-0 was never issued.   - C.H.", Vector2(34, size.y - 38), 24, Lettering.font("hand"))
	_title("A-9", "Section Through Hall", "Rev. 2   Approved 30 June 1970")
