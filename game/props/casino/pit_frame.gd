class_name CasinoPitFrame
extends MultiMeshInstance3D
## Glowing outlines on a table top, for the places the cursor means.

const THICK := 0.005


func _init() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = Blocks.box_mesh(Vector3.ONE, "#ffe09a g2.2")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED


## Outlines rectangles given in x and z.
func outline(rects: Array[Rect2]) -> void:
	multimesh.instance_count = rects.size() * 4
	var next := 0
	for rect: Rect2 in rects:
		var middle := rect.get_center()
		for side: float in [-0.5, 0.5]:
			for size: Array in [[Vector3(rect.size.x + THICK, 0.002, THICK), Vector3(0, 0, side * rect.size.y)], [Vector3(THICK, 0.002, rect.size.y + THICK), Vector3(side * rect.size.x, 0, 0)]]:
				multimesh.set_instance_transform(next, Transform3D(Basis.from_scale(size[0]), Vector3(middle.x, 0.0015, middle.y) + size[1]))
				next += 1
