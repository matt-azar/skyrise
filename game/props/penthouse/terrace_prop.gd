class_name PenthouseTerraceProp
extends Prop
## What the things on the terrace, in the conservatory and in the studio share.


func someone() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## True while the player is within some meters of the prop, for things that only
## move when somebody could see them.
func near(reach: float) -> bool:
	var player := someone()
	return player != null and player.camera.global_position.distance_squared_to(global_position) < reach * reach


## A material from one of the shaders beside this script.
static func shaded(id: String, values: Dictionary[StringName, float] = {}) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://game/props/penthouse/terrace_%s.gdshader" % id) as Shader
	for key: StringName in values:
		material.set_shader_parameter(key, values[key])
	return material


## A flat round sheet of water, fine enough to ripple.
func water(radius: float, at: Vector3, material: Material, sides := 40, rings := 9) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	tool.set_normal(Vector3.UP)
	for ring: int in rings:
		for side: int in sides:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var angle := TAU * (side + step.x) / sides
				tool.add_vertex(Vector3(cos(angle), 0, sin(angle)) * radius * (ring + step.y) / rings)
	return part(tool.commit(), at)


## Slow soft puffs, for steam and breath. `rise` is meters a second.
func steam(at: Vector3, spread: float, rise: float, count: int, size: float, strength: float, parent: Node3D = self) -> GPUParticles3D:
	var puffs := GPUParticles3D.new()
	puffs.amount = count
	puffs.lifetime = 3.6
	puffs.preprocess = 3.6
	puffs.position = at
	puffs.visibility_range_end = 20.0
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motion.emission_sphere_radius = spread
	motion.direction = Vector3.UP
	motion.spread = 14.0
	motion.initial_velocity_min = rise * 0.6
	motion.initial_velocity_max = rise
	motion.gravity = Vector3(0.05, 0.02, 0.03)
	motion.scale_min = 0.6
	motion.scale_max = 1.3
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	motion.scale_curve = _curve_texture(grow)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.25, Color(1, 1, 1, 1))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	motion.color_ramp = ramp
	puffs.process_material = motion
	var card := QuadMesh.new()
	card.size = Vector2.ONE * size
	card.material = _puff(strength)
	puffs.draw_pass_1 = card
	parent.add_child(puffs)
	return puffs


static func _curve_texture(curve: Curve) -> CurveTexture:
	var texture := CurveTexture.new()
	texture.curve = curve
	return texture


static func _puff(strength: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(0.55, 0.6, 0.66, strength)
	var round_fade := Gradient.new()
	round_fade.set_color(0, Color.WHITE)
	round_fade.set_color(1, Color(1, 1, 1, 0))
	var spot := GradientTexture2D.new()
	spot.gradient = round_fade
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(1.0, 0.5)
	spot.width = 64
	spot.height = 64
	material.albedo_texture = spot
	return material


## A copy of a downloaded model, to hold or to move.
func model(id: String, at: Vector3, parent: Node3D = self, only := "") -> Node3D:
	var node := (load("res://art/models/%s/%s.gltf" % [id, id]) as PackedScene).instantiate() as Node3D
	node.position = at
	if not only.is_empty():
		for child: Node in node.get_children():
			(child as Node3D).visible = String(child.name) == only
	parent.add_child(node)
	Blocks.light_from_probes(node)
	return node
