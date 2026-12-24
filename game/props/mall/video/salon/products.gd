extends "res://game/props/mall/video/shop.gd"
## Shelves of hair products. Each can sprays, foams or shines.

const KINDS: Array[Array] = [
	["STAY", "Hair spray", "#d86c9c", "It would hold in a hurricane. It has."],
	["MOSTLY WATER", "Spray bottle", "#58c0c8", "Accurate."],
	["VOLUME 11", "Mousse", "#f0b040", "A cloud the size of a cat comes out."],
	["SHINE ON", "Hair oil", "#5638a8", "Everything near you is a little shinier."],
]


func _ready() -> void:
	var cans := []
	for i: int in KINDS.size():
		var x := (i - 1.5) * 0.36
		for row: int in 3:
			for copy: int in 4:
				var at := Vector3(x + (copy - 1.5) * 0.075, 0.55 + row * 0.42, 0.1)
				cans.append([at, KINDS[i][2]])
		var tag := words(KINDS[i][0], 0.032, Vector3(x, 0.505, 0.196), Color("4a2246"), "bold")
		tag.name = "Tag%d" % i
		handle("Take " + String(KINDS[i][1]).to_lower() + " (" + String(KINDS[i][0]).capitalize() + ")", Vector3(0.32, 1.1, 0.12), Vector3(x, 1.0, 0.12), func(player: Player) -> void:
			sound("mall_v_can", Vector3(x, 1, 0.1), -10.0)
			Hands.of(player).take(_can(i)))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	var tin := StandardMaterial3D.new()
	tin.vertex_color_use_as_albedo = true
	tin.vertex_color_is_srgb = true
	tin.roughness = 0.25
	many.mesh = _can_mesh(tin)
	many.instance_count = cans.size()
	for i: int in cans.size():
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, cans[i][0]))
		many.set_instance_color(i, Color(String(cans[i][1])))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)


func _can_mesh(material: Material) -> ArrayMesh:
	return Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.03, 0.17), Vector2(0.02, 0.185), Vector2(0.016, 0.19), Vector2(0.016, 0.22), Vector2(0, 0.222)]), material, 14)


func _can(kind: int) -> Held:
	var held := Held.new(StringName("can:%d" % kind), KINDS[kind][1], Vector3(0.06, 0.22, 0.06))
	Blocks.add_mesh(held, "Can", _can_mesh(Blocks.material(String(KINDS[kind][2]) + " r0.25")), Vector3.ZERO)
	var label := Label3D.new()
	label.text = KINDS[kind][0]
	label.font = Lettering.font("bold")
	label.font_size = 64
	label.pixel_size = 0.00022
	label.outline_size = 0
	label.position = Vector3(0, 0.1, 0.0315)
	held.add_child(label)
	held.pose = Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.17, -0.3, -0.42))
	held.verb = "Spray"
	var mist := GPUParticles3D.new()
	mist.amount = 40
	mist.lifetime = 0.7
	mist.one_shot = true
	mist.explosiveness = 0.5
	mist.emitting = false
	mist.local_coords = false
	mist.position = Vector3(0, 0.21, -0.02)
	var way := ParticleProcessMaterial.new()
	way.direction = Vector3(-0.1, 0.1, -1)
	way.spread = 14.0
	way.initial_velocity_min = 0.8
	way.initial_velocity_max = 1.6
	way.gravity = Vector3(0, -0.2, 0)
	way.scale_min = 0.5
	way.scale_max = 1.6
	mist.process_material = way
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * 0.03
	var fog := StandardMaterial3D.new()
	fog.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fog.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fog.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fog.albedo_color = Color(1, 1, 1, 0.12)
	puff.material = fog
	mist.draw_pass_1 = puff
	held.add_child(mist)
	held.on_use = func(player: Player) -> void:
		mist.restart()
		Sounds.play(player.camera, "mall_v_spray", Vector3(0.1, -0.1, -0.4), -8.0, 0.9 + kind * 0.08)
		if not held.data.has("said"):
			held.data["said"] = true
			Captions.say(player, KINDS[kind][3])
	return held
