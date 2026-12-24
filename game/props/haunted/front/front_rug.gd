class_name HauntedFrontRug
extends HauntedProp
## The hall's rug: a moth over a lily. Its corner is always turned up.

@export var size := Vector2(3.0, 2.25)


func _ready() -> void:
	var weave := StandardMaterial3D.new()
	weave.albedo_texture = load("res://art/textures/haunted_front/rug.jpg") as Texture2D
	weave.roughness = 1.0
	weave.metallic_specular = 0.1
	weave.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var plane := PlaneMesh.new()
	plane.size = size
	plane.material = weave
	part(plane, Vector3(0, 0.012, 0))
	box(Vector3(size.x, 0.011, size.y), Vector3(0, 0.0055, 0), "#1c0e16 r1")
	for side: float in [-1.0, 1.0]:
		var fringe: Array[Vector3] = []
		for i: int in 121:
			fringe.append(Vector3(side * (size.x / 2.0 + (0.045 if i % 2 == 0 else 0.0)), 0.006, (i / 120.0 - 0.5) * size.y))
		tube(fringe, 0.004, "#8a7a5a r1")
