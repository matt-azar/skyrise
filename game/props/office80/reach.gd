extends Prop
## Keeps this crowded floor quick to draw: small parts of machines are skipped
## when they are too far away to make out. Place one anywhere on the floor.

const NEAREST := 7.0
const PER_METER := 20.0
const LARGE := 0.75


func _ready() -> void:
	# Scripts make their parts as they start or soon after, so look once they all have.
	FloorManager.when_complete(func() -> void: FloorManager.when_complete(_shorten))


func _shorten() -> void:
	if not is_inside_tree():
		return
	for node: Node in get_parent().find_children("*", "GeometryInstance3D", true, false):
		var piece := node as GeometryInstance3D
		var size := piece.get_aabb().get_longest_axis_size() * piece.global_basis.get_scale().x
		if size <= 0.0 or size >= LARGE or piece is Label3D and size > 0.4:
			continue
		var reach := NEAREST + PER_METER * size
		if piece.visibility_range_end == 0.0 or piece.visibility_range_end > reach:
			piece.visibility_range_end = reach
