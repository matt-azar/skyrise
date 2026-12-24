class_name Lobby
## Colors, words and helpers the lobby's props share.

const BRASS := "#b09468 r0.3 m1"
const BRASS_DARK := "#6b5a40 r0.42 m1"
const STEEL := "#a4a6a8 r0.32 m1"
const GREEN := "#123f2d r0.35"
const GREEN_FELT := "#1a4a36 r0.95"
const COGNAC := "#6e3c22 r0.5"
const WALNUT := "#4a2e1c r0.45" # For moving parts, where the wood texture would swim.
const BLACK := "#121212 r0.4"
const PAPER := "#ece5d2 r0.9"
const KRAFT := "#a27c50 r0.9"
const CARD := "#9a7448 r0.95"

const MONTHS: Array[String] = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json("res://data/lobby.json")
	return _data


## Today, such as "DEC 23 2026".
static func today() -> String:
	var now := Time.get_date_dict_from_system()
	return "%s %d %d" % [MONTHS[int(now.month) - 1], now.day, now.year]


static func pounds(kilos: float) -> String:
	var ounces := roundi(kilos * 35.274)
	return "%d lb %d oz" % [ounces / 16, ounces % 16]


## Draws a node's own still meshes as one, with a surface for each material.
## Call it before adding parts that move.
static func merge(root: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "Merged"
	node.mesh = merged_mesh(root)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(node)
	return node


## The same as a mesh. The parts it was made from are freed.
static func merged_mesh(root: Node3D) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for child: Node in root.get_children():
		var part := child as MeshInstance3D
		if part == null or part.name == "Model":
			continue
		add_to(tools, part.mesh, part.transform)
		root.remove_child(part)
		part.free()
	var mesh := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(mesh)
	return mesh


static func add_to(tools: Dictionary[Material, SurfaceTool], mesh: Mesh, at: Transform3D) -> void:
	var material := mesh.surface_get_material(0)
	if not tools.has(material):
		tools[material] = SurfaceTool.new()
		tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[material].set_material(material)
	# Shapes differ in what they store, so keep only what all of them have.
	var arrays := mesh.surface_get_arrays(0)
	for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		arrays[extra] = null
	if arrays[Mesh.ARRAY_INDEX] == null: # Turned shapes have none, and would be left out beside those that do.
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
	var plain := ArrayMesh.new()
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	tools[material].append_from(plain, 0, at)


## Something to hold in the hand, built with a prop's part makers.
static func parcel(prop: Prop, title: String, box: Vector3, kilos: float, address := "") -> Held:
	var held := Held.new(&"parcel", title, box)
	prop.rounded(box, 0.006, Vector3(0, box.y / 2.0, 0), KRAFT, held)
	prop.box(Vector3(box.x + 0.002, box.y + 0.002, 0.004), Vector3(0, box.y / 2.0, 0), "#d8cba8 r0.9", held)
	prop.box(Vector3(0.004, box.y + 0.002, box.z + 0.002), Vector3(0, box.y / 2.0, 0), "#d8cba8 r0.9", held)
	merge(held)
	if not address.is_empty():
		var label := prop.box(Vector3(minf(box.x * 0.7, 0.13), 0.001, minf(box.z * 0.55, 0.07)), Vector3(0, box.y + 0.002, box.z * 0.12), PAPER, held)
		label.name = "Label"
		var text := prop.words(address, 0.011, Vector3(0, box.y + 0.0035, box.z * 0.12), Color("25356b"), "hand", held)
		text.rotation.x = -PI / 2.0
	held.mass = kilos
	held.data["stampable"] = true
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0.12, -0.3, -0.5))
	return held


## True once a second at most, when the player is within `reach` metres.
static func player_near(from: Node3D, reach: float) -> bool:
	var player := from.get_tree().get_first_node_in_group(&"player") as Player
	return player != null and player.global_position.distance_to(from.global_position) < reach
