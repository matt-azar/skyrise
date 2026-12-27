class_name LibMapsEyepiece
extends Control
## The writing in the sextant's eyepiece: a compass along its foot, the names of the
## lights in view, and at its rim an arrow toward each one that is out of view.

const EDGE := 0.415 ## The radius of the view, in heights of the picture.
const POINTS: Dictionary[int, String] = {-45: "NW", 0: "N", 45: "NE", 90: "E"}
const SPAN := 30.0 ## Degrees on the compass each way.
const HALF := 0.26 ## Its width each way, in heights.
const LABELS: Array[String] = ["North Star", "Roof"]
const COLORS: Array[Color] = [Color("dfe8ff"), Color("ff7a62")]
const BRASS := Color("f0c478")
const LINED := Color("8cf0a4")

var _heading := 0.0 # From true north.
var _spots: Array[Vector2] = []
var _middle := -1
var _lined_up := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_state(heading: float, spots: Array[Vector2], middle: int, lined_up: bool) -> void:
	_heading = heading
	_spots = spots
	_middle = middle
	_lined_up = lined_up
	queue_redraw()


func _draw() -> void:
	var tall := size.y
	var center := size / 2.0
	var font := Lettering.font("serif_bold")
	var letters := maxi(int(tall * 0.023), 13)
	for i: int in _spots.size():
		var spot := _spots[i]
		if spot.length() < EDGE - 0.02:
			var ink := LINED if _lined_up and i == _middle else COLORS[i]
			draw_string(font, center + (spot + Vector2(0.022, -0.014)) * tall, LABELS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, letters, ink)
		else:
			_arrow(center, spot.normalized(), tall, i, font, letters)
	_compass(center + Vector2(0, 0.3 * tall), tall, font, letters)


func _arrow(center: Vector2, way: Vector2, tall: float, i: int, font: Font, letters: int) -> void:
	var tip := center + way * (EDGE - 0.012) * tall
	var side := way.orthogonal()
	draw_colored_polygon(PackedVector2Array([tip, tip - way * 0.022 * tall + side * 0.011 * tall, tip - way * 0.022 * tall - side * 0.011 * tall]), COLORS[i])
	var wide := font.get_string_size(LABELS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, letters)
	var at := tip - way * (0.034 * tall + absf(way.x) * wide.x / 2.0) + Vector2(-wide.x / 2.0, letters * 0.35)
	draw_string(font, at, LABELS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, letters, COLORS[i])


func _compass(at: Vector2, tall: float, font: Font, letters: int) -> void:
	var thin := maxf(tall * 0.0018, 1.5)
	draw_line(at - Vector2(HALF * tall, 0), at + Vector2(HALF * tall, 0), Color(BRASS, 0.5), thin, true)
	for degree: int in range(ceili((_heading - SPAN) / 5.0) * 5, floori((_heading + SPAN) / 5.0) * 5 + 1, 5):
		var x := (degree - _heading) / SPAN
		var ink := Color(BRASS, clampf((1.0 - absf(x)) * 4.0, 0.0, 1.0))
		var foot := at + Vector2(x * HALF * tall, 0)
		draw_line(foot, foot - Vector2(0, (0.016 if degree % 15 == 0 else 0.008) * tall), ink, thin, true)
		if POINTS.has(degree):
			var wide := font.get_string_size(POINTS[degree], HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
			draw_string(font, foot + Vector2(-wide / 2.0, letters * 1.1), POINTS[degree], HORIZONTAL_ALIGNMENT_LEFT, -1, letters, ink)
	draw_colored_polygon(PackedVector2Array([at - Vector2(0, 0.018 * tall), at - Vector2(0.007, 0.03) * tall, at - Vector2(-0.007, 0.03) * tall]), BRASS)
