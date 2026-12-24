class_name TvCard
extends Control
## Vesper Television's test card, for whenever nothing else is on.

const NAVY := Color("#14213d")
const ORANGE := Color("#e07a2c")
const CREAM := Color("#f3ead3")
const BARS: Array[Color] = [
	Color("#c8c4b4"), Color("#c4b22c"), Color("#2cb0a8"), Color("#3a9a3c"), Color("#a83c9c"), Color("#b03028"), Color("#2c3c9c"),
]


func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), NAVY)
	for i: int in BARS.size():
		draw_rect(Rect2(480.0 / 7.0 * i, 0, 480.0 / 7.0 + 1.0, 180), BARS[i])
	for i: int in 9:
		draw_rect(Rect2(480.0 / 9.0 * i, 212, 480.0 / 9.0 + 1.0, 58), Color.from_hsv(0, 0, i / 8.0))
	draw_circle(Vector2(240, 128), 96, NAVY)
	draw_arc(Vector2(240, 128), 96, 0, TAU, 96, CREAM, 3)
	# The evening star, sinking.
	draw_circle(Vector2(240, 104), 26, ORANGE)
	draw_rect(Rect2(152, 118, 176, 20), NAVY)
	draw_line(Vector2(158, 118), Vector2(322, 118), CREAM, 2)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(140, 152), "VESPER", HORIZONTAL_ALIGNMENT_CENTER, 200, 30, CREAM)
	draw_string(font, Vector2(140, 174), "CHANNEL 45   NEW YORK", HORIZONTAL_ALIGNMENT_CENTER, 200, 12, ORANGE)
