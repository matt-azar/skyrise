class_name LibStacksCeiling
extends Prop
## The glass floor of the upper stacks as the lower ones see it.

const UP := 4.085


func _ready() -> void:
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/lib/stacks_lens.gdshader") as Shader
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(look)
	# All of the room but the stair.
	for rect: Rect2 in [Rect2(-19.86, -14.86, 10.56, 16.07), Rect2(-9.3, -14.86, 1.21, 8.64), Rect2(-9.3, 0.2, 1.21, 1.01)]:
		var corners: Array[Vector2] = [rect.position, Vector2(rect.position.x, rect.end.y), rect.end, Vector2(rect.end.x, rect.position.y)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			tool.set_normal(Vector3.DOWN)
			tool.add_vertex(Vector3(corners[i].x - position.x, UP, corners[i].y - position.z))
	var pane := part(tool.commit(), Vector3.ZERO)
	pane.name = "Lenses"
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
