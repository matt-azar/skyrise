class_name Office80Drawing
extends Control
## A control that lets a prop paint its own labels: `paint` gets the control.

var paint: Callable


static func of(new_paint: Callable) -> Office80Drawing:
	var made := Office80Drawing.new()
	made.paint = new_paint
	return made


func _draw() -> void:
	paint.call(self)


## Words centered on a point, shrunk to fit `width`.
func center(text: String, font_id: String, points: int, at: Vector2, tint: Color, width := 0.0) -> void:
	var font := Office80Breaks.font(font_id)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	if width > 0.0 and wide > width:
		points = int(points * width / wide)
		wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	draw_string(font, at + Vector2(-wide / 2.0, points * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, tint)


## The evening star of Vesper Mutual over its three stripes.
func badge(at: Vector2, size_px: float) -> void:
	var points := PackedVector2Array()
	for i: int in 16:
		points.append(at + Vector2(0, -size_px * 0.2) + Vector2.from_angle(TAU * i / 16.0 - PI / 2.0) * size_px * (0.09 if i % 2 else (0.4 if i % 4 == 0 else 0.2)))
	draw_colored_polygon(points, Color("e8c060"))
	for i: int in 3:
		draw_rect(Rect2(at.x - size_px * 0.4, at.y + size_px * (0.2 + i * 0.09), size_px * 0.8, size_px * 0.06), Color(["b5562a", "c79a34", "2f6a66"][i]))
