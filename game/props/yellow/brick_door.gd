extends YellowDoor
## A door that opens on brick.


func _ready() -> void:
	super()
	add_child(_plate())
	part(_bricks(), Vector3(0, 0, -0.02))


func _plate() -> Node3D:
	var plate := Node3D.new()
	plate.position = Vector3(width / 2.0 + 0.17, 1.55, 0.102)
	piece("walls/plate", Vector3(0, 0, -0.002), plate)
	label("STORAGE", 0.022, Vector3(0, 0, 0.0024), Color("dccf9e"), "sign", plate)
	return plate


## Brick laid in from the other side, with the mortar squeezed out toward the door.
func _bricks() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dice := RandomNumberGenerator.new()
	dice.seed = 13
	var backing := BoxMesh.new()
	backing.size = Vector3(width, height, 0.02)
	var made := ArrayMesh.new()
	tool.append_from(Shapes.loose(backing), 0, Transform3D(Basis.IDENTITY, Vector3(0, height / 2.0, -0.02)))
	tool.set_material(Blocks.material("#8f8a7a r1.0"))
	tool.commit(made)
	var tones: Array[String] = ["#7a4030 r0.95", "#8a4c38 r0.95", "#6c3a30 r0.95"]
	for tone: int in 3:
		var bricks := SurfaceTool.new()
		bricks.begin(Mesh.PRIMITIVE_TRIANGLES)
		dice.seed = 13
		for row: int in ceili(height / 0.075):
			for column: int in 7:
				var pick := dice.randi() % 3
				var x := -width / 2.0 - 0.1 + column * 0.205 + (0.1 if row % 2 == 1 else 0.0)
				var left := maxf(x - 0.097, -width / 2.0)
				var right := minf(x + 0.097, width / 2.0)
				var top := minf(row * 0.075 + 0.064, height)
				var out := dice.randf_range(0.0, 0.007)
				if pick != tone or right - left < 0.02:
					continue
				var one := BoxMesh.new()
				one.size = Vector3(right - left, top - row * 0.075, 0.03)
				bricks.append_from(Shapes.loose(one), 0, Transform3D(Basis.IDENTITY, Vector3((left + right) / 2.0, (top + row * 0.075) / 2.0, out - 0.008)))
		bricks.set_material(Blocks.material(tones[tone]))
		bricks.commit(made)
	return made


func restore(state: Variant) -> void:
	super(state[0] if state is Array else state) # Older saves kept more than this.
