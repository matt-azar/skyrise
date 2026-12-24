class_name HotelFlames
## The flames of an open fire, drawn on three sheets one behind the other.


## Adds them to `parent`. `at` is the middle of their foot, and `size` is the
## front view of a big fire. Set each material's `strength` to raise or lower it.
static func lay(parent: Node3D, at: Vector3, size: Vector2) -> Array[ShaderMaterial]:
	var looks: Array[ShaderMaterial] = []
	for i: int in 3:
		var look := ShaderMaterial.new()
		look.shader = load("res://game/props/hotel/hearth_flame.gdshader") as Shader
		look.set_shader_parameter(&"seed", i * 7.31 + at.x)
		look.set_shader_parameter(&"tongues", 6.0 - i)
		var sheet := QuadMesh.new()
		sheet.size = size * Vector2(1.0 - i * 0.07, 1.0 - i * 0.14)
		sheet.material = look
		var flames := MeshInstance3D.new()
		flames.name = "Flames%d" % i
		flames.mesh = sheet
		flames.position = at + Vector3((i - 1) * 0.02, sheet.size.y / 2.0, (i - 1) * 0.07)
		flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(flames)
		looks.append(look)
	return looks


## Makes the glowing parts of a fireplace's own model look like hot coals.
static func kindle(prop: Node3D) -> void:
	var ember := ShaderMaterial.new()
	ember.shader = load("res://game/props/hotel/ember.gdshader") as Shader
	for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
		var model := node as MeshInstance3D
		for i: int in model.mesh.get_surface_count():
			var paint := model.get_active_material(i) as BaseMaterial3D
			if paint != null and paint.emission_enabled:
				model.set_surface_override_material(i, ember)
