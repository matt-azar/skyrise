class_name PlantKit
## Small helpers the machine halls share: gauges, puffs of steam, and the board
## game of taking things from a hook and hanging them up again.

const BRASS := "#b8893e r0.28 m0.85"
const STEEL := "#a5a9a8 r0.3 m0.8"
const GREEN := "#1d4537 r0.32"
const BLACK := "#151716 r0.42"
const CREAM := "#d6c9a2 r0.45"
const FACE := "#efe6cc r0.5"
const RED := "#8a2d1c r0.55"
const LAMP_ON := "#ffb14a r0.4 g3"
const LAMP_OFF := "#4a3518 r0.3"

const WORKS := "res://art/models/works_things/works_things.gltf"

static var _works: Dictionary[String, Mesh] = {}
static var _puff: QuadMesh


## A gauge facing +Z whose needle can be set with `show_value`.
static func dial(parent: Node3D, at: Vector3, radius: float, title: String, marks: Array = [], green := Vector2.ZERO) -> PlantDial:
	var made := PlantDial.new()
	made.build(radius, title, marks, green)
	made.position = at
	parent.add_child(made)
	return made


## Steam that can be switched on. `way` is where it blows.
static func steam(parent: Node3D, at: Vector3, way := Vector3.UP, amount := 26, speed := 2.2) -> CPUParticles3D:
	if _puff == null:
		_puff = QuadMesh.new()
		_puff.size = Vector2.ONE * 0.34
		var look := StandardMaterial3D.new()
		look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.vertex_color_use_as_albedo = true
		var soft := GradientTexture2D.new()
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(0.5, 0.0)
		soft.width = 64
		soft.height = 64
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0.5))
		fade.set_color(1, Color(1, 1, 1, 0))
		soft.gradient = fade
		look.albedo_texture = soft
		_puff.material = look
	var made := CPUParticles3D.new()
	made.mesh = _puff
	made.position = at
	made.emitting = false
	made.amount = amount
	made.lifetime = 1.3
	made.direction = way
	made.spread = 14.0
	made.gravity = Vector3(0, 0.7, 0)
	made.initial_velocity_min = speed * 0.6
	made.initial_velocity_max = speed
	made.damping_min = 0.8
	made.damping_max = 1.6
	made.scale_amount_min = 0.7
	made.scale_amount_max = 1.6
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(1, 1))
	made.scale_amount_curve = grow
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.75, 0.74, 0.7, 0.5))
	ramp.set_color(1, Color(0.6, 0.6, 0.58, 0))
	made.color_ramp = ramp
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.visibility_range_end = 40.0
	parent.add_child(made)
	return made


## A tapering square box from an outline, as a lathe would make a round one. The
## outline's distances are to its flat sides.
static func square(outline: Array[Vector2]) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for side: int in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		for i: int in outline.size() - 1:
			var low := outline[i]
			var high := outline[i + 1]
			var corners: Array[Vector3] = [Vector3(-low.x, low.y, low.x), Vector3(-high.x, high.y, high.x), Vector3(low.x, low.y, low.x), Vector3(high.x, high.y, high.x)]
			for corner: int in [0, 1, 2, 2, 1, 3]:
				tool.add_vertex(turn * corners[corner])
	tool.generate_normals()
	return tool.commit()


## Bright bits thrown off by a tool or a switch.
static func sparks(parent: Node3D, at: Vector3, way: Vector3) -> CPUParticles3D:
	var made := CPUParticles3D.new()
	var bit := BoxMesh.new()
	bit.size = Vector3(0.004, 0.004, 0.03)
	bit.material = Blocks.material("#ffc860 g6")
	made.mesh = bit
	made.position = at
	made.emitting = false
	made.amount = 60
	made.lifetime = 0.55
	made.direction = way
	made.spread = 16.0
	made.initial_velocity_min = 2.0
	made.initial_velocity_max = 4.6
	made.particle_flag_align_y = false
	made.gravity = Vector3(0, -7, 0)
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(made)
	return made


static func is_near(prop: Node3D, reach: float) -> bool:
	var player := prop.get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and player.global_position.distance_squared_to(prop.global_position) < reach * reach


static func elevator(node: Node) -> Elevator:
	return (FloorManager.containing(node).get_parent() as Game).elevator


## A thing from tools/assets/works_things.py as one mesh, with a surface for each finish.
static func works(name: String) -> Mesh:
	if not _works.has(name):
		var whole := (load(WORKS) as PackedScene).instantiate()
		var made := ArrayMesh.new()
		for node: Node in whole.find_children("*", "MeshInstance3D", true, false):
			if String(node.name).get_slice("__", 0) != name:
				continue
			var mesh := (node as MeshInstance3D).mesh
			made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(0))
			made.surface_set_material(made.get_surface_count() - 1, mesh.surface_get_material(0))
		whole.free()
		_works[name] = made
	return _works[name]
