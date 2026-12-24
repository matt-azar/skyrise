class_name SkyMap
extends TapeArt
## The console's chart: where the dish points, what has been found, and faint
## hints of what has not.

var bearing := 0.0
var height := 40.0
var strength := 0.0
var found: Array[String] = []
var note := ""


## Where a point in the sky is on the chart.
static func place(at_bearing: float, at_height: float) -> Vector2:
	return Vector2(240 + at_bearing * 2.45, 236 - at_height * 2.55)


func _draw() -> void:
	fill(Color("#04140e"))
	const LINE := Color("#2a6a48")
	const BRIGHT := Color("#7affa8")
	for i: int in 9:
		var x := place(-80 + i * 20, 0).x
		draw_line(Vector2(x, 20), Vector2(x, 236), Color(LINE, 0.45), 1)
		words("%d" % posmod(-80 + i * 20, 360), Vector2(x, 249), 10, LINE, "terminal")
	for i: int in 5:
		var y := place(0, i * 20).y
		draw_line(Vector2(24, y), Vector2(456, y), Color(LINE, 0.45), 1)
	var dice := RandomNumberGenerator.new()
	dice.seed = 45
	for i: int in 70:
		draw_circle(Vector2(dice.randf_range(24, 456), dice.randf_range(20, 232)), dice.randf_range(0.5, 1.4), Color(BRIGHT, dice.randf_range(0.15, 0.5)))
	var points := PackedVector2Array()
	for id: String in DishPicture.SIGNALS:
		var signal_info: Dictionary = DishPicture.SIGNALS[id]
		var at := place(signal_info.at[0], signal_info.at[1])
		if id in found:
			points.append(at)
			draw_arc(at, 6, 0, TAU, 16, BRIGHT, 1.5)
			words(signal_info.short, at + Vector2(0, -10), 11, BRIGHT, "terminal")
		elif fmod(clock + signal_info.at[0] * 0.13, 5.0) < 0.25: # A blink now and then.
			draw_circle(at, 2.5, Color(BRIGHT, 0.8))
	if points.size() == DishPicture.SIGNALS.size():
		points.append(points[0])
		draw_polyline(points, Color(ORANGE, 0.7), 1.5)
	var cross := place(bearing, height)
	var reach := 15.0 + 4.0 * sin(clock * 3.0) * (1.0 - strength)
	draw_arc(cross, reach, 0, TAU, 32, Color("#ffb050"), 1.5)
	for i: int in 4:
		var way := Vector2.RIGHT.rotated(PI / 2.0 * i)
		draw_line(cross + way * (reach - 5), cross + way * (reach + 6), Color("#ffb050"), 1.5)
	words("AZ %03d  EL %02d" % [posmod(roundi(bearing), 360), roundi(height)], Vector2(28, 16), 13, Color("#ffb050"), "terminal", HORIZONTAL_ALIGNMENT_LEFT)
	words("FOUND %d OF %d" % [found.size(), DishPicture.SIGNALS.size()], Vector2(350, 16), 13, BRIGHT, "terminal", HORIZONTAL_ALIGNMENT_LEFT)
	words(note, Vector2(240, 264), 13, BRIGHT, "terminal")
