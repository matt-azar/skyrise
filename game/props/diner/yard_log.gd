class_name DinerYardLog
extends Prop
## The station's board: a log of every pass that was timed, and a chart of the sky on
## which good timings draw the satellite's path.

const PIXELS := Vector2i(1040, 680)
const SIZE := Vector2(1.04, 0.68)
const ROWS := 9

var _sheet: ManagerSheet
var _station: PropStation


func _ready() -> void:
	var tilt := -12.0
	var middle := Vector3(0, 1.22, 0.02)
	_sheet = DinerYard.page(self, PIXELS, SIZE, middle + Vector3(0, 0, 0.024), Vector3(tilt, 0, 0), _paint, 0.2)
	_station = station("Read the station log", "[Esc]  Step away", Vector3(1.1, 0.8, 0.12), middle, middle + Vector3(0, 0.12, 0.98), middle)
	_station.field_of_view = 48.0
	var watch := DinerMoonwatch.of(self)
	FloorManager.when_complete(func() -> void:
		watch = DinerMoonwatch.of(self)
		if watch != null:
			watch.timed.connect(func(_result: Dictionary) -> void: _sheet.redraw())
			watch.found_star.connect(func(_star: Dictionary) -> void: _sheet.redraw())
			_sheet.redraw())
	Blocks.light_from_probes(self)


func _paint(on: Control) -> void:
	var ink := DinerYard.INK
	var red := Color("a5332b")
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color("ece3c9"))
	for i: int in 12:
		on.draw_line(Vector2(30, 150 + i * 42), Vector2(500, 150 + i * 42), Color(0.35, 0.5, 0.62, 0.35), 1.5)
	DinerYard.write(on, "MOONWATCH  STATION LOG", Vector2(32, 58), 32, ink, "typed")
	DinerYard.write(on, "Comet Drive-In.  Oct. 4, 1957.  Observers: R. Tarrant (9), W. Fenn", Vector2(32, 88), 14, ink, "typed")
	for column: Array in [["PASS", 32], ["TIME", 110], ["OFF BY", 270], ["HELD", 400]]:
		DinerYard.write(on, column[0], Vector2(column[1], 130), 19, red, "typed")
	var watch := DinerMoonwatch.of(self)
	var results: Array = watch.results if watch != null else []
	var from := maxi(results.size() - ROWS, 0)
	for i: int in range(from, results.size()):
		var one: Dictionary = results[i]
		var y := 184.0 + (i - from) * 42.0
		var off := float(one.error)
		DinerYard.write(on, str(i + 1), Vector2(44, y), 36)
		DinerYard.write(on, "10:26 PM", Vector2(108, y), 36)
		DinerYard.write(on, "%+.1f s" % off, Vector2(272, y), 36, Color("2f5a3a") if one.good else red)
		DinerYard.write(on, "%d%%" % roundi(float(one.held) * 100.0), Vector2(404, y), 36)
	if results.is_empty():
		DinerYard.write(on, "Nothing yet. They told us spring.", Vector2(40, 184), 36)
	DinerYard.write(on, "Star groups found: %d of %d" % [watch.constellations.size() if watch != null else 0, (DinerMoonwatch.stars().constellations as Array).size()], Vector2(34, 640), 34)
	# The chart. Its middle is straight up, and north is at the top.
	var middle := Vector2(778, 372)
	var radius := 236.0
	on.draw_circle(middle, radius, Color("20344c"))
	for ring: float in [30.0, 60.0]:
		on.draw_arc(middle, radius * (90.0 - ring) / 90.0, 0, TAU, 72, Color(1, 1, 1, 0.22), 1.4, true)
	for i: int in 4:
		var way := Vector2.from_angle(PI / 4.0 * i) * radius
		on.draw_line(middle - way, middle + way, Color(1, 1, 1, 0.13), 1.2, true)
	on.draw_line(middle - Vector2(0, radius), middle + Vector2(0, radius), Color(1.0, 0.5, 0.35, 0.7), 2.0, true)
	for constellation: Dictionary in DinerMoonwatch.stars().constellations:
		var is_known: bool = watch != null and constellation.name in watch.constellations
		for star: Array in constellation.stars:
			on.draw_circle(middle + _flat(DinerMoonwatch.way_of(star)) * radius, 3.6 - 0.5 * float(star[3]), Color(1, 1, 0.9, 0.95 if is_known else 0.5), true, -1.0, true)
		if is_known:
			for pair: Array in constellation.lines:
				on.draw_line(middle + _flat(DinerMoonwatch.way_of(constellation.stars[int(pair[0])])) * radius, middle + _flat(DinerMoonwatch.way_of(constellation.stars[int(pair[1])])) * radius, Color(0.6, 0.85, 1.0, 0.6), 1.5, true)
	for one: Dictionary in results:
		if one.good:
			var high := deg_to_rad(float(one.altitude))
			var line := PackedVector2Array()
			for i: int in 41:
				var angle := (i / 20.0 - 1.0) * DinerMoonwatch.SPAN
				line.append(middle + _flat(Vector3(0, sin(high), -cos(high)) * cos(angle) + Vector3.RIGHT * sin(angle)) * radius)
			on.draw_polyline(line, Color("f0c64e"), 2.4, true)
			on.draw_circle(line[20], 6.0, Color("f0c64e"), true, -1.0, true)
	for side: Array in [["N", 0, -radius - 10], ["S", 0, radius + 30], ["W", -radius - 20, 8], ["E", radius + 20, 8]]:
		DinerYard.write(on, side[0], middle + Vector2(side[1], side[2]), 24, ink, "typed", HORIZONTAL_ALIGNMENT_CENTER, 60.0)
	DinerYard.write(on, "THE SKY FROM THIS TABLE", Vector2(middle.x, 92), 19, red, "typed", HORIZONTAL_ALIGNMENT_CENTER, 420.0)


## A direction on the chart, whose edge is the horizon.
static func _flat(way: Vector3) -> Vector2:
	var out := Vector2(way.x, way.z)
	return out.normalized() * (90.0 - rad_to_deg(asin(way.y))) / 90.0 if out.length() > 0.0001 else Vector2.ZERO
