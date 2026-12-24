extends Prop
## A sheet with a cat's paw prints across it in ink, and where she went next: over the
## stone, down, and along the floor until the ink ran out. Its origin is the stone's.

const STONE := 0.9122


func _ready() -> void:
	part(Ironwork.box(Vector3(0.3, 0.0012, 0.4), 0.0, "#e4d9bd r0.95"), Vector3(0.2, 0.9106, 0.09)).rotation.y = 0.12
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#1b1a1e r0.8"))
	var at := Vector2(0.03, -0.12)
	for i: int in 9: # Up and across the sheet, to the front edge.
		_paw(tool, Vector3(at.x, STONE, at.y), 2.45, i, 1.0)
		at += Vector2(0.036, 0.05)
	at = Vector2(0.42, 0.56)
	var way := 1.25
	for i: int in 24:
		_paw(tool, Vector3(at.x, 0.0015, at.y), PI - way, i, 1.0 - i / 30.0)
		at += Vector2(sin(way), cos(way)) * 0.13
		way = 1.25 + sin(i * 0.4) * 0.35
	var prints := part(tool.commit(), Vector3.ZERO)
	prints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var look := handle("Look at the spoiled sheet", Vector3(0.3, 0.06, 0.4), Vector3(0.2, 0.93, 0.09), func(_player: Player) -> void:
		Captions.say(self, "Tuesday's sheet, signed by the cat. In pencil: “Best hand in the building. T. W.”", 4.0))
	look.rotation.y = 0.12


## One print: a pad and four toes. `faces` is the way she walked.
func _paw(tool: SurfaceTool, at: Vector3, faces: float, i: int, size: float) -> void:
	var turned := Basis(Vector3.UP, faces)
	at += turned * Vector3(0.018 if i % 2 == 0 else -0.018, 0, 0)
	_dot(tool, at + turned * Vector3(0, 0, 0.004) * size, Vector2(0.0095, 0.008) * size)
	for toe: int in 4:
		var x := (toe - 1.5) * 0.0085
		_dot(tool, at + turned * Vector3(x, 0, -0.0115 + absf(toe - 1.5) * 0.0035) * size, Vector2(0.0034, 0.0046) * size)


func _dot(tool: SurfaceTool, at: Vector3, half: Vector2) -> void:
	for k: int in 8:
		for corner: Vector3 in [Vector3.ZERO, Vector3(cos(TAU * k / 8.0) * half.x, 0, sin(TAU * k / 8.0) * half.y), Vector3(cos(TAU * (k + 1) / 8.0) * half.x, 0, sin(TAU * (k + 1) / 8.0) * half.y)]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(at + corner)
