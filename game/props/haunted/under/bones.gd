class_name HauntedBones
extends Prop
## The bones laid in a stretch of the catacombs' walls, from
## data/haunted_under_maze.json. Drawn together, because there are hundreds.

const PLACES := "res://data/haunted_under_maze.json"
const REACH := 11.0

@export var chunk := ""

static var _places: Dictionary = {}


func _ready() -> void:
	lay(self, chunk)


## Lays a chunk's skulls and bones in a prop's space.
static func lay(prop: Node3D, id: String) -> void:
	if _places.is_empty():
		_places = Building.read_json(PLACES)
	var found: Dictionary = _places.get(id, {})
	for kind: String in found:
		_many(prop, HauntedUnder.sculpted("skull_front" if kind == "skulls" else "bone_end"), found[kind])


static func _many(prop: Node3D, mesh: Mesh, places: Array) -> void:
	if places.is_empty():
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		var at: Array = places[i]
		var size := 0.94 + 0.1 * absf(sin(i * 12.9))
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, deg_to_rad(at[3])).scaled(Vector3.ONE * size), Vector3(at[0], at[1], at[2])))
		many.set_instance_color(i, Color.WHITE.darkened(0.42 * absf(sin(i * 7.7))))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = bone()
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = REACH
	prop.add_child(node)


static var _material: StandardMaterial3D


static func bone() -> StandardMaterial3D:
	if _material == null:
		_material = (Blocks.material("haunted_bone") as StandardMaterial3D).duplicate() as StandardMaterial3D
		_material.vertex_color_use_as_albedo = true
	return _material
