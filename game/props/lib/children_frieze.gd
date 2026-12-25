class_name LibChildrenFrieze
extends Prop
## Kate Greenaway's children, on their way round the whole room after the Piper. He is
## at the end of the west wall, and the hollow tree is just in front of him.
##
## The origin is the middle of the room's floor. The band runs clockwise from the tree.

const HIGH := 0.6
const Y := 3.27
const MARCH := "res://art/grand_library/children/frieze_march.webp"
const PIPER := "res://art/grand_library/children/frieze_piper.webp"
const PANEL := HIGH * 832.0 / 512.0
## The west and south walls, from the middle of the room.
const WEST := -5.9
const SOUTH := 4.9


func _ready() -> void:
	var at := 0.0
	var corners: Array[Vector2] = [Vector2(WEST, -4.85), Vector2(5.85, -4.85), Vector2(5.85, SOUTH), Vector2(WEST, SOUTH), Vector2(WEST, -4.85)]
	var march := SurfaceTool.new()
	march.begin(Mesh.PRIMITIVE_TRIANGLES)
	march.set_material(_paper(MARCH))
	for i: int in 4:
		var from := corners[i]
		var to := corners[i + 1]
		if i == 3:
			to = Vector2(WEST, -4.85 + 2 * PANEL)
		var long := from.distance_to(to)
		# Whole panels only, stretched by less than a hand's width
		var panels := roundi(long / PANEL)
		_band(march, from, to, at / 3.0, (at + panels) / 3.0)
		at += panels
	part(march.commit(), Vector3.ZERO).name = "March"
	var piper := SurfaceTool.new()
	piper.begin(Mesh.PRIMITIVE_TRIANGLES)
	piper.set_material(_paper(PIPER))
	_band(piper, Vector2(WEST, -4.85 + 2 * PANEL), Vector2(WEST, -4.85), 0.0, 1.0)
	part(piper.commit(), Vector3.ZERO).name = "Piper"


func _paper(path: String) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(path) as Texture2D
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paint.roughness = 0.9
	return paint


## A strip of wall whose picture runs on to the viewer's right.
func _band(tool: SurfaceTool, from: Vector2, to: Vector2, u0: float, u1: float) -> void:
	var way := (to - from).normalized()
	var inward := Vector3(-way.y, 0, way.x)
	var a := Vector3(from.x, Y, from.y) + inward * 0.012
	var b := Vector3(to.x, Y, to.y) + inward * 0.012
	var up := Vector3.UP * HIGH
	tool.set_normal(inward)
	for corner: Array in [[a + up, Vector2(u0, 0)], [b + up, Vector2(u1, 0)], [b, Vector2(u1, 1)], [a + up, Vector2(u0, 0)], [b, Vector2(u1, 1)], [a, Vector2(u0, 1)]]:
		tool.set_uv(corner[1])
		tool.add_vertex(corner[0])
