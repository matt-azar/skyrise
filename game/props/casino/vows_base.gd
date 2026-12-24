class_name CasinoVowsProp
extends PenthouseRoom
## What the props of the chapel, the foyer and the Apogee Suite share: shapes, the
## chapel's lasting notes, and the suite's remote control.

const REMOTE := &"casino_vows_remote" ## Things the suite's control panel works.
const PANEL := &"casino_vows_panel"
const GOLD := "#d9a441 r0.35 m0.6"
const BRASS := "pent_brass"
const INK := "#17130f r0.6"
const WHITE := "#f1ebdd r0.45"
const TURQUOISE := "#2fa39b r0.45"

## The name of this thing on the control panel, if it has one.
var remote := &""


## Lasting notes: the couple, their choices and every wedding so far.
static func notes(from: Node) -> Dictionary:
	return Casino.book(from, "vows")


## Calls `action` when saved notes are ready, and again whenever they are loaded.
func when_restored(action: Callable) -> void:
	FloorManager.when_complete(func() -> void:
		var casino := Casino.of(self)
		if casino != null:
			casino.restored.connect(action)
		action.call())


func join_remote(id: StringName) -> void:
	remote = id
	add_to_group(REMOTE)


## The control panel's button for this thing was pressed.
func work() -> void:
	pass


func is_working() -> bool:
	return false


func tell_panel() -> void:
	if is_inside_tree():
		get_tree().call_group(PANEL, &"show_state")


func visitor() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## A flat slab cut to an outline of [x, z] points, its underside at `low`.
func plate(outline: PackedVector2Array, low: float, thick: float, material: String, parent: Node3D = self) -> MeshInstance3D:
	var turned := PackedVector2Array()
	for point: Vector2 in outline:
		turned.append(Vector2(point.x, -point.y))
	var made := part(Shapes.prism(turned, thick, Blocks.material(material)), Vector3(0, low + thick / 2.0, 0), parent)
	made.rotation.x = -PI / 2.0
	return made


## Joins the shapes under `root` into one mesh. Some shapes come with an index and some
## without, and joined as they are, the ones without would vanish.
static func merge_parts(root: Node3D) -> void:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var one := node as MeshInstance3D
		var placed := one.transform
		var above := one.get_parent() as Node3D
		while above != root:
			placed = above.transform * placed
			above = above.get_parent() as Node3D
		for surface: int in one.mesh.get_surface_count():
			var material := one.mesh.surface_get_material(surface)
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
				tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[material].set_material(material)
			var arrays := Shapes.arrays_of(one.mesh, surface)
			for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[extra] = null
			if arrays[Mesh.ARRAY_INDEX] == null or (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
			tools[material].append_from(LooseMesh.of(arrays), 0, placed)
		one.get_parent().remove_child(one)
		one.free()
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(merged)
	var whole := MeshInstance3D.new()
	whole.mesh = merged
	whole.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(whole)


## Solid but unseen, turned about the upright axis.
func solid(size: Vector3, at: Vector3, turn := 0.0) -> CollisionShape3D:
	var node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	node.shape = shape
	node.position = at
	node.rotation.y = turn
	add_child(node)
	return node


## Something to carry. `build` gets the node to put its shapes in.
func carried(id: StringName, title: String, size: Vector3, build: Callable, verb := "", action := Callable()) -> Held:
	var held := Held.new(id, title, size)
	build.call(held)
	held.verb = verb
	held.on_use = action
	return held


## A heart outline in x and y with its middle near the origin.
static func heart(width: float, steps := 30) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in steps:
		var t := TAU * i / steps
		points.append(Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t) + 2.0) * width / 32.0)
	return points


## A bent glass tube in the shape of an outline.
func neon(outline: PackedVector2Array, at: Vector3, radius: float, material: String, parent: Node3D = self) -> MeshInstance3D:
	var path := PackedVector3Array()
	for point: Vector2 in outline:
		path.append(Vector3(point.x, point.y, 0))
	path.append(path[0])
	return part(Shapes.tube(path, radius, Blocks.material(material), 6), at, parent)


## Small bright scraps that fall, such as rice.
func scatter(at: Vector3, colors: Array[Color], count: int, reach: Vector3, size: Vector3, seconds: float) -> CPUParticles3D:
	var falling := CPUParticles3D.new()
	var bit := BoxMesh.new()
	bit.size = size
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.7
	bit.material = paint
	falling.mesh = bit
	falling.amount = count
	falling.lifetime = seconds
	falling.one_shot = true
	falling.explosiveness = 0.72
	falling.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	falling.emission_box_extents = reach
	falling.direction = Vector3.UP
	falling.spread = 70.0
	falling.initial_velocity_min = 0.3
	falling.initial_velocity_max = 1.5
	falling.gravity = Vector3(0, -3.4, 0)
	falling.angular_velocity_max = 400.0
	falling.angle_max = 360.0
	falling.particle_flag_rotate_y = true
	var many := Gradient.new()
	many.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	many.set_color(0, colors[0])
	many.set_color(1, colors[-1])
	for i: int in range(1, colors.size() - 1):
		many.add_point(float(i) / colors.size(), colors[i])
	falling.color_initial_ramp = many
	falling.emitting = false
	falling.position = at
	falling.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	falling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(falling)
	return falling
