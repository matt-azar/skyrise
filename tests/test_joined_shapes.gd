extends FinaleSuite
## Shapes joined with `SurfaceTool` keep all of their parts. Godot drops a shape whose corners aren't
## numbered if another one in the same surface has numbers. `LooseMesh` numbers them, so join through
## `Shapes.loose()`.

## These cut a downloaded model in pieces that share its corners, or grow plants and fish with a few to spare.
const WITH_SPARES: Array[String] = ["LibraryBarberChair", "CounterDesserts", "GrillChop", "Palm", "Vine", "Ivy", "GreatTree", "Tank", "83_purgatorio_4"]


## One part for each floor, the finale's included.
func parts(_test: String) -> Array[String]:
	var made: Array[String] = []
	for stop: Dictionary in Building.levels():
		if int(stop.get("storey", 0)) == 0:
			made.append("%d_%s" % [stop.level, stop.floor])
	return made


func test_no_floor_loses_parts_of_its_props(part: String) -> void:
	var level := part.get_slice("_", 0).to_int()
	if Finale.includes(level):
		await start_finale(level)
	else:
		await start_on(level)
	var seen := {}
	var lost: Dictionary[String, int] = {}
	for node: Node in game.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = null
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
		elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
			mesh = (node as MultiMeshInstance3D).multimesh.mesh
		if mesh is not ArrayMesh or seen.has(mesh):
			continue
		seen[mesh] = true
		for i: int in mesh.get_surface_count():
			var missing := _unused(mesh as ArrayMesh, i)
			if missing > 2:
				var of := _owner_of(node)
				lost[of] = lost.get(of, 0) + missing
	for prop: String in lost:
		if WITH_SPARES.any(func(known: String) -> bool: return known in part + prop):
			continue
		check(false, "%s: %d corners of %s are never drawn" % [part, lost[prop], prop])


## Corners that no triangle uses.
func _unused(mesh: ArrayMesh, surface: int) -> int:
	var numbers := mesh.surface_get_array_index_len(surface)
	var corners := mesh.surface_get_array_len(surface)
	if numbers <= 0 or mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
		return 0
	var used := PackedByteArray()
	used.resize(corners)
	for number: int in mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array:
		used[number] = 1
	return used.count(0)


func _owner_of(node: Node) -> String:
	while node.get_parent() != null and node.get_parent().name != &"Props":
		if node.get_parent() == game:
			break
		node = node.get_parent()
	return String(node.name)
