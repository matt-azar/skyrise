class_name GarageCones
extends Prop
## A line of traffic cones that a car can knock about. The sign at the end sets them
## up again.

const TALL := 0.5

## Where they stand, as [x, z] from the origin.
@export var places: Array = []

static var _mesh: ArrayMesh

var _cones: Array[RigidBody3D] = []
var _sounded := 0


func _ready() -> void:
	for spot: Array in places:
		var cone := RigidBody3D.new()
		cone.mass = 1.6
		cone.collision_layer = 16 # Cars don't stop for them.
		cone.collision_mask = 1 | 16
		cone.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		cone.center_of_mass = Vector3(0, 0.1, 0)
		cone.linear_damp = 0.3
		cone.angular_damp = 0.6
		cone.contact_monitor = true
		cone.max_contacts_reported = 1
		cone.position = Vector3(spot[0], 0.01, spot[1])
		add_child(cone)
		var node := MeshInstance3D.new()
		node.mesh = _cone_mesh()
		cone.add_child(node)
		var hull := CollisionShape3D.new()
		var points := ConvexPolygonShape3D.new()
		points.points = PackedVector3Array([Vector3(-0.16, 0, -0.16), Vector3(0.16, 0, -0.16), Vector3(0.16, 0, 0.16), Vector3(-0.16, 0, 0.16),
				Vector3(-0.02, TALL, -0.02), Vector3(0.02, TALL, -0.02), Vector3(0.02, TALL, 0.02), Vector3(-0.02, TALL, 0.02)])
		hull.shape = points
		cone.add_child(hull)
		cone.sleeping = true
		cone.body_entered.connect(_on_hit.bind(cone))
		_cones.append(cone)
	Blocks.light_from_probes(self)


static func _cone_mesh() -> ArrayMesh:
	if _mesh == null:
		_mesh = ArrayMesh.new()
		var pieces: Array = [
			[[Vector2(0.115, 0.03), Vector2(0.072, 0.21)], "#d8541a r0.6"], [[Vector2(0.072, 0.21), Vector2(0.05, 0.31)], "#e6e2d4 r0.6"],
			[[Vector2(0.05, 0.31), Vector2(0.024, TALL), Vector2(0.018, TALL), Vector2(0.018, TALL - 0.05)], "#d8541a r0.6"]]
		for piece: Array in pieces:
			var outline := PackedVector2Array(piece[0] as Array)
			var one := Shapes.lathe(outline, Blocks.material(piece[1]), 14)
			_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, one.surface_get_arrays(0))
			_mesh.surface_set_material(_mesh.get_surface_count() - 1, Blocks.material(piece[1]))
		var base := Blocks.rounded_mesh(Vector3(0.32, 0.03, 0.32), 0.01, "#241f1c r0.9")
		var arrays := base.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in points.size():
			points[i].y += 0.015
		arrays[Mesh.ARRAY_VERTEX] = points
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_mesh.surface_set_material(_mesh.get_surface_count() - 1, Blocks.material("#241f1c r0.9"))
	return _mesh


func _on_hit(_body: Node, cone: RigidBody3D) -> void:
	if cone.linear_velocity.length() > 0.8 and Time.get_ticks_msec() - _sounded > 70:
		_sounded = Time.get_ticks_msec()
		sound("garage_cone", cone.position, -4.0, randf_range(0.85, 1.2))


## How many are no longer standing where they belong.
func fallen() -> int:
	var count := 0
	for i: int in _cones.size():
		var off := _cones[i].position - Vector3(places[i][0], _cones[i].position.y, places[i][1])
		if off.length() > 0.12 or _cones[i].transform.basis.y.y < 0.8:
			count += 1
	return count


## Stands them all up where they belong, and what else cars knock about here.
func set_up() -> void:
	get_tree().call_group(GarageLoose.GROUP, &"set_up")
	for i: int in _cones.size():
		_cones[i].linear_velocity = Vector3.ZERO
		_cones[i].angular_velocity = Vector3.ZERO
		_cones[i].transform = Transform3D(Basis.IDENTITY, Vector3(places[i][0], 0.01, places[i][1]))
		_cones[i].sleeping = true
	sound("garage_cone", Vector3.ZERO, -4.0)
