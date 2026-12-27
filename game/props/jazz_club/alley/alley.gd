class_name LullAlley
## What the alley's props share.


## An empty node in the prop whose children are placed by the floor's plan: [x, height, z].
static func plan(prop: Prop) -> Node3D:
	var node := Node3D.new()
	node.transform = prop.transform.affine_inverse()
	prop.add_child(node)
	return node


## What this area remembers for the night, shared by its props.
static func memory(from: Node) -> Dictionary:
	var club := Lull.of(from)
	return club.memory.get_or_add("alley", {}) as Dictionary if club != null else {}


## A short plain cylinder about its middle, for things there are many of.
static func rod(radius: float, high: float, paint: String, sides := 7) -> ArrayMesh:
	return Shapes.lathe(PackedVector2Array([Vector2(0, -high / 2.0), Vector2(radius, -high / 2.0), Vector2(radius, high / 2.0), Vector2(0, high / 2.0)]), Blocks.material(paint), sides)


## Joins meshes that share a paint into one, so they are drawn at once.
static func joined(parts: Array) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for made: Array in parts:
		var mesh := made[0] as Mesh
		var paint := mesh.surface_get_material(0)
		if not tools.has(paint):
			tools[paint] = SurfaceTool.new()
			tools[paint].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[paint].set_material(paint)
		var single := SurfaceTool.new() # Shapes with and without an index can't be added to each other.
		single.create_from(Shapes.loose(mesh), 0)
		single.deindex()
		tools[paint].append_from(Shapes.loose(single.commit()), 0, made[1] as Transform3D)
	var whole := ArrayMesh.new()
	for paint: Material in tools:
		whole = tools[paint].commit(whole)
	return whole


## Shows something and lets it be used, or neither.
static func allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0
