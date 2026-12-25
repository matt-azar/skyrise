class_name AirportPoster
extends Prop
## A lit advertisement in a steel frame, from the sheet that tools/airport/art.py draws.

@export var picture := "ordinary"
@export var height := 1.5


func _ready() -> void:
	var size := Vector2(height * 2.0 / 3.0, height)
	var weld := Office80Weld.new()
	var steel := Blocks.material(AirportKit.STEEL)
	weld.box(Vector3(size.x + 0.08, size.y + 0.08, 0.05), Vector3(0, 0, 0.025), "#2a2c2e r0.5")
	for turn: int in 4: # Four lengths with a rounded face, cut at the corners.
		var long := (size.x if turn % 2 == 0 else size.y) / 2.0
		var away := (size.y if turn % 2 == 0 else size.x) / 2.0
		weld.place(_bar(long, steel), Transform3D(Basis(Vector3.BACK, turn * PI / 2.0), Vector3.ZERO).translated_local(Vector3(0, away, 0)))
	part(weld.done(), Vector3.ZERO)
	part(AirportKit.picture("posters", AirportKit.sheet("posters")[picture], size, 0.8), Vector3(0, 0, 0.0725))


## One side of the frame, along X. It is wider on the outside, for the miter.
func _bar(long: float, material: Material) -> ArrayMesh:
	const LINE: Array[Vector2] = [Vector2(-0.004, 0.071), Vector2(0.0, 0.079), Vector2(0.012, 0.084), Vector2(0.032, 0.084), Vector2(0.044, 0.077), Vector2(0.05, 0.062), Vector2(0.05, 0.0)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	for i: int in LINE.size() - 1:
		var a := LINE[i]
		var b := LINE[i + 1]
		var face := Vector3(0, a.y - b.y, b.x - a.x).normalized() # Out of the wall, and away from the picture.
		var normals: Array[Vector3] = [face, face, face, face]
		var corners: Array[Vector3] = [Vector3(-long - a.x, a.x, a.y), Vector3(-long - b.x, b.x, b.y), Vector3(long + b.x, b.x, b.y), Vector3(long + a.x, a.x, a.y)]
		AirportKit.quad(tool, corners, normals, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	return tool.commit()
