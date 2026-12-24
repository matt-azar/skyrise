class_name PenthouseModelKit
## Small helpers shared by the observatory and the model room.

const SEEN := "penthouse.telescope_seen"
const TALLY := "penthouse.telescope_tally"
const COUNTS := "penthouse.telescope_counts"
const STEPS := "penthouse.tiny_chair"


## True while the player is within `reach` meters of a node.
static func near(node: Node3D, reach: float) -> bool:
	var player := node.get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and player.global_position.distance_squared_to(node.global_position) < reach * reach


## Many copies of one mesh, drawn at once.
static func many(parent: Node3D, mesh: Mesh, places: Array[Transform3D], colors: Array[Color] = []) -> MultiMeshInstance3D:
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.use_colors = not colors.is_empty()
	all.mesh = mesh
	all.instance_count = places.size()
	for i: int in places.size():
		all.set_instance_transform(i, places[i])
		if all.use_colors:
			all.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = all
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


## The telescope's discoveries, in the order they were made.
static func seen() -> Array:
	return Facts.value(SEEN, [])
