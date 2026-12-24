## A soup plate of consommé, as clear as it was made.


static func draw(root: Node3D, data: Dictionary) -> void:
	var good := float(data.get("quality", 1.0))
	var left := clampf(float(data.get("left", 1.0)), 0.0, 1.0)
	_add(root, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.05, 0.006), Vector2(0.088, 0.044), Vector2(0.106, 0.05), Vector2(0.106, 0.054), Vector2(0.085, 0.049), Vector2(0.044, 0.01), Vector2(0, 0.009)]), Blocks.material(RestKitchen.CHINA), 28), Vector3(0, 0.012, 0))
	_add(root, Shapes.lathe(PackedVector2Array([Vector2(0.097, 0.0505), Vector2(0.1045, 0.0542)]), Blocks.material(RestKitchen.PEACOCK), 28), Vector3(0, 0.012, 0))
	var color := Color("b8a47e").lerp(Color("dd9226"), smoothstep(0.3, 0.95, good))
	color.a = lerpf(0.97, 0.45, smoothstep(0.35, 0.95, good))
	var soup := _add(root, Blocks.cylinder_mesh(Vector3(0.152, 0.002, 0.152), RestKitchen.CHINA), Vector3(0, 0.024 + 0.028 * left, 0))
	soup.material_override = RestKitchen.wet(color, 0.06)
	soup.scale = Vector3(0.62 + 0.4 * left, 1, 0.62 + 0.4 * left)
	# Carrot cut as small as a watchmaker could, and a leaf or two of chervil.
	for i: int in ceili(11 * left):
		var at := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.017 * sqrt(float(i))
		if i % 4 == 0:
			_add(root, RestKitchen.orb(Vector3(0.013, 0.003, 0.008), "#4f8a34 r0.6", 7), at + Vector3(0, 0.0265 + 0.028 * left, 0)).rotation.y = i
		else:
			_add(root, Blocks.box_mesh(Vector3(0.004, 0.004, 0.004), "#e0782c r0.4"), at + Vector3(0, 0.0245 + 0.028 * left, 0)).rotation.y = i


static func taste(data: Dictionary) -> String:
	var good := float(data.get("quality", 1.0))
	return "The broth is clear and tastes strongly of beef." if good > 0.85 else "The broth is good, but a little cloudy." if good > 0.55 else "The broth is cloudy and tastes of egg."


static func _add(root: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	root.add_child(node)
	return node
