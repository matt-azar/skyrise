extends Prop
## The sign on the house's front, which its painter hung in two goes.


func _ready() -> void:
	rounded(Vector3(2.36, 0.66, 0.06), 0.02, Vector3(0, 3.18, 0.12), "pier_iron_cream")
	rounded(Vector3(2.28, 0.58, 0.04), 0.012, Vector3(0, 3.18, 0.14), "pier_wall_navy")
	var ink := Color("e2d2aa")
	for half: int in 2:
		var label := words(["TOPSY", "TURVY"][half], 0.27, Vector3(-0.54 + half * 1.08, 3.27, 0.165), ink, "sign")
		label.pixel_size *= minf(1.0, 0.98 / label.get_aabb().size.x)
		label.rotation.z = PI * half
	words("HOUSE", 0.13, Vector3(0, 2.985, 0.165), Color("c9a05a"), "sign")
	var edge := PackedVector3Array([Vector3(-1.155, 3.485, 0.165), Vector3(1.155, 3.485, 0.165), Vector3(1.155, 2.875, 0.165), Vector3(-1.155, 2.875, 0.165)])
	PierBulbs.along(self, edge, 0.115, Color("ffb860"), 2.0, 0.016, true)
