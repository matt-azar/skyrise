class_name SecurityIntakeChart
extends Prop
## The painted height chart. `paint` also draws it on the photographs.

const PIXELS := Vector2i(640, 900)


func _ready() -> void:
	BackRoomArt.add(self, PIXELS, Vector2(1.6, 2.25), Vector3(0, 1.175, 0.012), func(canvas: Control) -> void: paint(canvas, Rect2(0, 0, 640, 900)), 0.06)


## 3 ft at the bottom of the part shown, 7 ft 4 in at its top.
static func paint(canvas: Control, area: Rect2) -> void:
	canvas.draw_rect(area, Color("cfc8ae"))
	var grow := area.size.y / 900.0
	for inch: int in 89:
		var y := area.end.y - inch * area.size.y / 89.0
		var feet := inch % 12 == 0
		var wide := area.size.x if feet else (area.size.x * 0.1 if inch % 6 else area.size.x * 0.2)
		var ink := Color("23302c") if feet else Color("5d6a60")
		canvas.draw_line(Vector2(area.position.x, y), Vector2(area.position.x + wide, y), ink, (5.0 if feet else 2.5) * grow)
		canvas.draw_line(Vector2(area.end.x - wide, y), Vector2(area.end.x, y), ink, (5.0 if feet else 2.5) * grow)
		if feet and inch > 0:
			for x: float in [0.1, 0.9]:
				BackRoomArt.write(canvas, "%d'" % (inch / 12), Vector2(area.position.x + area.size.x * x, y - 34 * grow), roundi(52 * grow), ink, "sign")
