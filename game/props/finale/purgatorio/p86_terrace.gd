class_name P86Terrace
extends Prop
## Who stands before the fire: the angel that sends people in, one with his hands clasped,
## and his guide. And what grows in the cracks.


func _ready() -> void:
	var scene := P86Scene.of(self)
	var marble := FinaleFigures.stone(Color("#e6ddd0"), 0.55, 0.0, 0.2)
	marble.set_shader_parameter(&"rim", 0.22)
	marble.set_shader_parameter(&"glow", Color("#3b3c42")) # The side away from the fire is still white marble.
	marble.set_shader_parameter(&"seen", Vector2(1.0, 0.6))
	marble.set_shader_parameter(&"shine", 0.10)
	for row: Array in [["p86_angel", -9.4, 1.95, -118.0, 1.15], ["p86_dante", -11.9, -1.45, 82.0, 1.0], ["p86_virgil", -10.7, -2.55, 140.0, 1.0]]:
		var one := FinaleFigures.one(row[0], marble)
		var x: float = row[1]
		one.position = Vector3(x, 0.02, P86Scene.arc(x) + float(row[2]))
		one.rotation.y = deg_to_rad(row[3])
		one.scale = Vector3.ONE * float(row[4])
		scene.night.add_child(one)
		Blocks.add_shape(self, String(row[0]), Vector3(0.55, 1.9, 0.55), one.position + Vector3.UP * 0.95)
	_grow(scene)


## Grass, thyme and small flowers in the cracks, under the cliff and along the rim.
func _grow(scene: P86Scene) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 25
	var map := load(P86Garden.PICTURE % "ground") as Texture2D
	for kind: int in 2:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = P86Garden.tuft(11, 2, 0.013, 0.13) if kind == 0 else P86Garden.flower_mesh(true)
		many.instance_count = 230 if kind == 0 else 130
		for i: int in many.instance_count:
			var drift := dice.randi_range(0, 13) * 2.55 - 39.5 # They grow where there is a little earth.
			var x := clampf(drift + dice.randfn(0.0, 0.55), -40.0, -7.2)
			var out := dice.randf_range(-3.0, -2.3) if dice.randf() < 0.62 else dice.randf_range(2.35, 2.85)
			var turn := asin(x / P86Scene.TURN)
			var at := Vector3(sin(turn), 0, cos(turn)) * (P86Scene.TURN + out) + Vector3(0, 0.0, P86Scene.MIDDLE.y)
			var size := dice.randf_range(0.45, 0.95) if kind == 0 else 1.0
			many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * size), at))
			many.set_instance_custom_data(i, Color([1, 4, 2, 6][dice.randi() % 4], dice.randf_range(0.10, 0.22), dice.randf_range(0.04, 0.075), dice.randf()))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		var paint := P86Garden.paint("grass" if kind == 0 else "flower")
		paint.set_shader_parameter(&"ground_map", map)
		if kind == 1:
			paint.set_shader_parameter(&"heads", load(P86Garden.PICTURE % "flowers"))
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scene.night.add_child(node)
