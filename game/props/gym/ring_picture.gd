extends Node3D
## A poster in a thin white frame, hung by its middle and facing +Z.

@export_file("*.jpg") var texture := ""
@export var size := Vector2(0.6, 0.9)
@export var frame := "#f1ece0 r0.5"


func _ready() -> void:
	for piece: Array in [[Vector3(size.x + 0.05, size.y + 0.05, 0.022), frame, 0.011], [Vector3(size.x + 0.006, size.y + 0.006, 0.0235), "#1c2b4a r0.6", 0.0118]]:
		var back := MeshInstance3D.new()
		back.mesh = Blocks.box_mesh(piece[0], piece[1])
		back.position.z = piece[2]
		add_child(back)
	var sheet := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(texture) as Texture2D
	paint.roughness = 0.5
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = paint
	sheet.mesh = quad
	sheet.position.z = 0.0245
	add_child(sheet)
