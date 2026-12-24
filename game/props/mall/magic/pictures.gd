extends Prop
## Posters or boxes from one printed sheet, drawn together. Each entry of `list`
## is [x, y, z, width, height, cell] and may end with a tilt in degrees.

const Kit := preload("res://game/props/mall/magic/kit.gd")

@export var sheet := "posters"
@export var columns := 3
@export var rows := 2
## The frame's paint, or nothing for bare paper.
@export var frame := ""
@export var glow := 0.1
@export var list: Array = []


func _ready() -> void:
	var join := Kit.Join.new()
	for item: Array in list:
		var at := Vector3(item[0], item[1], item[2])
		var size := Vector2(item[3], item[4])
		var tilt := deg_to_rad(float(item[6])) if item.size() > 6 else 0.0
		join.paste(size, Kit.paper(sheet, glow), Vector2i(columns, rows), int(item[5]), at + Vector3(0, 0, 0.004), Vector3(0, 0, tilt))
		if not frame.is_empty():
			for side: float in [-1.0, 1.0]:
				join.box(Vector3(0.04, size.y + 0.08, 0.03), at + Vector3(side * (size.x / 2.0 + 0.02), 0, 0.012), frame)
				join.box(Vector3(size.x, 0.04, 0.03), at + Vector3(0, side * (size.y / 2.0 + 0.02), 0.012), frame)
	var made := part(join.done(), Vector3.ZERO)
	made.visibility_range_end = 0.0
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
