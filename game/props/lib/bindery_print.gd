extends Prop
## An old picture in a frame, from art/grand_library/bindery. Its origin is its middle,
## on the wall. The words about it are in data/grand_library/bindery.json.

const OUTLINE: Array[Vector2] = [Vector2(0, 0.012), Vector2(0.004, 0.018), Vector2(0.012, 0.018), Vector2(0.02, 0.024), Vector2(0.028, 0.02), Vector2(0.032, 0)]

@export var picture := "caslon"
@export var long := 0.6 ## The longer side, in meters.


func _ready() -> void:
	var sheet := load("res://art/grand_library/bindery/print_%s.webp" % picture) as Texture2D
	var shape := sheet.get_size() / maxf(sheet.get_width(), sheet.get_height()) * long
	var quad := QuadMesh.new()
	quad.size = shape
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = sheet
	paint.roughness = 0.8
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = paint
	part(quad, Vector3(0, 0, 0.011))
	part(_frame(shape / 2.0), Vector3.ZERO)
	var about: Array = LibBinderyJob.data().prints[picture]
	var away := maxf(shape.y * 0.8, shape.x * 0.48) + 0.1
	var look := station("Look at the picture", "%s     %s" % [about[0], about[1]], Vector3(shape.x + 0.06, shape.y + 0.06, 0.05), Vector3(0, 0, 0.025), Vector3(0, 0, away), Vector3.ZERO)
	look.event_name = &"item_read"


func _frame(half: Vector2) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#4a3220 r0.5"))
	for side: int in 4:
		var turned := Basis(Vector3.BACK, side * PI / 2.0)
		var reach := half if side % 2 == 0 else Vector2(half.y, half.x)
		for i: int in OUTLINE.size() - 1:
			var near := OUTLINE[i]
			var far := OUTLINE[i + 1]
			var corners: Array[Vector3] = [
				Vector3(-reach.x - near.x, reach.y + near.x, near.y), Vector3(-reach.x - far.x, reach.y + far.x, far.y),
				Vector3(reach.x + far.x, reach.y + far.x, far.y), Vector3(reach.x + near.x, reach.y + near.x, near.y)]
			var normal := (corners[3] - corners[0]).cross(corners[1] - corners[0]).normalized()
			for at: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal(turned * normal)
				tool.add_vertex(turned * corners[at])
	return tool.commit()
