class_name DinerFountainFood
## Draws dishes on their plates, from a DinerDish's `data`: see `draw`.


## The origin is on the table under the middle of the plate or glass. `data` has "item",
## "quality" (0 to 1), "bites" (0 to DinerDish.BITES) and "eaten".
static func draw(root: Node3D, data: Dictionary) -> void:
	Blocks.add_mesh(root, "Plate", Blocks.cylinder_mesh(Vector3(0.2, 0.012, 0.2), "#f4f1e8 r0.4"), Vector3(0, 0.006, 0))
	if not data.get("eaten", false):
		Blocks.add_mesh(root, "Food", Blocks.cylinder_mesh(Vector3(0.1, 0.05, 0.1), "#a5613c r0.85"), Vector3(0, 0.037, 0))
