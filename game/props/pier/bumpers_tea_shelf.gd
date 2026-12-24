extends Prop
## The Tea Party's good plates, on a rail along the wall. They shiver while the ride runs.

@export var length := 5.0

var _china: Array[MultiMeshInstance3D] = []
var _ride: PierBumpersTea


func _ready() -> void:
	var count := floori(length / 0.31)
	var plates: Array[Transform3D] = []
	var hung: Array[Transform3D] = []
	for i: int in count:
		var x := (i - (count - 1) / 2.0) * length / count
		if i % 7 != 4: # Some got broken.
			plates.append(Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.16) * Basis(Vector3.UP, i * 1.3), Vector3(x, 0.165, 0.05)))
		if i % 5 != 2:
			hung.append(Transform3D(Basis.from_euler(Vector3(0, PI / 2.0 + 0.2 * sin(i * 3.0), 0.0)) * Basis(Vector3.RIGHT, -PI / 2.0 - 0.25), Vector3(x + 0.1, -0.1, 0.09)))
	_fill(PierBumpersChina.plate(0.132), plates)
	_fill(PierBumpersChina.cup(0.052), hung)
	FloorManager.when_complete(_find)


func _fill(mesh: Mesh, places: Array[Transform3D]) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_custom_data = true
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = places.size()
	for i: int in places.size():
		node.multimesh.set_instance_transform(i, places[i])
		node.multimesh.set_instance_custom_data(i, Color((i * 5 + 1) % 8 / 8.0, 0, 0))
	node.set_instance_shader_parameter(&"broken", 0.6)
	node.set_instance_shader_parameter(&"mend", 0.37)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 22.0
	add_child(node)
	_china.append(node)


func _find() -> void:
	_ride = get_tree().get_first_node_in_group(PierBumpersTea.GROUP) as PierBumpersTea
	if _ride != null:
		_ride.moved.connect(_shake)


func _shake(pace: float) -> void:
	for node: MultiMeshInstance3D in _china:
		node.set_instance_shader_parameter(&"rattle", 0.0012 * pace)
