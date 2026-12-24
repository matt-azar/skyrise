extends Prop
## The dining room's carpet, with the family's moths and lilies.

const SIZE := Vector2(6.0, 3.4)


func _ready() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = SIZE
	var wool := StandardMaterial3D.new()
	wool.albedo_texture = load("res://art/textures/haunted_table/carpet.jpg") as Texture2D
	wool.roughness = 1.0
	sheet.material = wool
	part(sheet, Vector3(0, 0.008, 0))
	box(Vector3(SIZE.x, 0.007, SIZE.y), Vector3(0, 0.0035, 0), "#140e12 r1")
