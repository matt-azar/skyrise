class_name RomeCampKit
extends RefCounted
## Meshes that several things in the camp share, and a few ways of working that
## all its stations use.

const CLOTH := "res://art/models/rome_camp/%s.glb"
const BRONZE := "#7a5a30 r0.42 m0.85"
const IRON := "#34322f r0.6 m0.6"
const STEEL := "#8d9294 r0.3 m0.85"
const WOOD := "rome_timber_moving"
const DARKWOOD := "rome_oak"

var _merged: Dictionary[String, Mesh] = {}


## A sheet made by tools/rome/camp_cloth.py.
static func cloth(parent: Node3D, id: String, at := Vector3.ZERO) -> MeshInstance3D:
	var scene := (load(CLOTH % id) as PackedScene).instantiate()
	var found := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var node := MeshInstance3D.new()
	node.mesh = found.mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	scene.free()
	return node


## One mesh out of several, each given as [mesh, place].
static func merge(parts: Array) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for part: Array in parts:
		var mesh := part[0] as Mesh
		var material := mesh.surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(material)
		var arrays := mesh.surface_get_arrays(0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		if arrays[Mesh.ARRAY_INDEX] == null:
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[material].append_from(Shapes.loose(plain), 0, part[1])
	var made := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(made)
	return made


static func put(at: Vector3, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn * PI / 180.0), at)


## The key a press is, or 0.
static func key(event: InputEvent) -> int:
	var press := event as InputEventKey
	return int(press.physical_keycode) if press != null and press.pressed and not press.echo else 0


## True for a fresh press of Space, Enter or E.
static func fire(event: InputEvent) -> bool:
	return event.is_action_pressed(&"fire") and not event.is_echo()


## Verse on one line, for the list of answers.
static func one_line(words: String) -> String:
	return words.replace("\n", " ")


func helmet() -> Mesh:
	if not _merged.has("helmet"):
		var dome := PackedVector2Array([Vector2(0.112, 0), Vector2(0.12, 0.03), Vector2(0.118, 0.08), Vector2(0.095, 0.15), Vector2(0.05, 0.19), Vector2(0, 0.2)])
		var brim := PackedVector2Array([Vector2(0.158, -0.004), Vector2(0.165, 0.006), Vector2(0.118, 0.034)])
		var cheek := PackedVector2Array([Vector2(-0.045, 0), Vector2(0.04, 0), Vector2(0.05, -0.05), Vector2(0.02, -0.13), Vector2(-0.03, -0.1)])
		var crest := PackedVector2Array([Vector2(-0.15, 0.06), Vector2(-0.13, 0.2), Vector2(-0.03, 0.28), Vector2(0.08, 0.26), Vector2(0.15, 0.15), Vector2(0.1, 0.15), Vector2(0.02, 0.2), Vector2(-0.07, 0.17), Vector2(-0.11, 0.06)])
		var bronze := Blocks.material(BRONZE)
		var parts: Array = [[Shapes.lathe(dome, bronze, 16), put(Vector3.ZERO)], [Shapes.lathe(brim, bronze, 16), put(Vector3(0, 0, -0.012))],
				[Shapes.sphere(Vector3(0.2, 0.2, 0.2), Blocks.material("#080706 r1"), 12), put(Vector3(0, 0.03, 0))],
				[Shapes.prism(crest, 0.035, Blocks.material("#5a1014 r1")), put(Vector3.ZERO, Vector3(0, 90, 0))]]
		for side: float in [-1.0, 1.0]:
			parts.append([Shapes.prism(cheek, 0.008, bronze), put(Vector3(side * 0.105, 0.01, 0.035), Vector3(0, side * 80, 0))])
		_merged.helmet = merge(parts)
	return _merged.helmet


func spear() -> Mesh:
	if not _merged.has("spear"):
		var point := PackedVector2Array([Vector2(0.012, 0), Vector2(0.03, 0.07), Vector2(0, 0.26)])
		var butt := PackedVector2Array([Vector2(0, 0), Vector2(0.016, 0.1), Vector2(0.013, 0.12)])
		_merged.spear = merge([[Shapes.tube(PackedVector3Array([Vector3(0, 0.05, 0), Vector3(0, 1.95, 0)]), 0.013, Blocks.material(WOOD), 6), put(Vector3.ZERO)],
				[Shapes.lathe(point, Blocks.material(IRON), 6), put(Vector3(0, 1.93, 0))], [Shapes.lathe(butt, Blocks.material(IRON), 6), put(Vector3.ZERO)]])
	return _merged.spear


## The post that stands in for a man.
func frame() -> Mesh:
	if not _merged.has("frame"):
		var wood := Blocks.material("#43331f r1")
		_merged.frame = merge([[Shapes.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 1.62, 0)]), 0.035, wood, 7), put(Vector3.ZERO)],
				[Shapes.tube(PackedVector3Array([Vector3(-0.27, 1.35, 0), Vector3(0.27, 1.37, 0)]), 0.026, wood, 6), put(Vector3.ZERO)],
				[Shapes.tube(PackedVector3Array([Vector3(-0.16, 1.3, 0.14), Vector3(0, 1.05, 0.17), Vector3(0.17, 0.86, 0.12)]), 0.016, Blocks.material("#4a2f1e r0.7"), 5), put(Vector3.ZERO)]])
	return _merged.frame
