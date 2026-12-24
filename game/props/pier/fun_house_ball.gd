class_name PierFunHouseBall
extends RigidBody3D
## A wooden ball that rolls wherever the floor really falls.

const RADIUS := 0.05
const MOST := 6 # Loose balls at a time. The oldest goes first.
const GROUP := &"fun_house_balls"
const KEPT_IN := 1 << 7 # A layer for what stops balls and nothing else.
const PAINTS: Array[String] = ["#a8503f r0.5", "#4b7f79 r0.5", "#c9a05a r0.5", "#cfc0a0 r0.5"]

var paint := PAINTS[0]


static func let_go(on_floor: Node3D, at: Vector3, speed: Vector3, color: String) -> PierFunHouseBall:
	var loose := on_floor.get_tree().get_nodes_in_group(GROUP)
	if loose.size() >= MOST:
		loose[0].remove_from_group(GROUP)
		loose[0].queue_free()
	var made := PierFunHouseBall.new()
	made.paint = color
	on_floor.add_child(made)
	made.global_position = at
	made.linear_velocity = speed
	return made


## One to carry. It rolls when it is used or put down.
static func to_carry(on_floor: Node3D, color: String) -> Held:
	var held := Held.new(&"fun_house_ball", "Wooden ball", Vector3.ONE * RADIUS * 2.0)
	held.verb = "Roll it"
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.17, -0.24, -0.45))
	held.add_child(make_look(color, Vector3.UP * RADIUS))
	held.on_use = func(player: Player) -> void:
		var ahead := -player.camera.global_basis.z
		var from := player.camera.global_position
		var query := PhysicsRayQueryParameters3D.create(from, from + ahead * 0.6, 1, [player.get_rid()])
		var clear := 0.45 if player.get_world_3d().direct_space_state.intersect_ray(query).is_empty() else 0.1
		Hands.of(player).discard()
		PierFunHouseBall.let_go(on_floor, from + ahead * clear + Vector3.DOWN * 0.2, ahead * 1.2 + player.velocity, color)
	held.tree_entered.connect(func() -> void:
		var dropped := held.get_parent() as Hands.Dropped
		if dropped != null:
			_swap.call_deferred(on_floor, dropped, color))
	return held


static func _swap(on_floor: Node3D, dropped: Hands.Dropped, color: String) -> void:
	if is_instance_valid(dropped) and dropped.is_inside_tree():
		let_go(on_floor, dropped.global_position + Vector3.UP * RADIUS, dropped.linear_velocity, color)
		dropped.queue_free()


static func make_look(color: String, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.sphere(Vector3.ONE * RADIUS * 2.0, Blocks.material(color), 16)
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	# A stripe, so that people can see it turn.
	var band := MeshInstance3D.new()
	band.mesh = Shapes.lathe(PackedVector2Array([Vector2(RADIUS * 0.98, -0.007), Vector2(RADIUS * 1.02, 0.0), Vector2(RADIUS * 0.98, 0.007)]), Blocks.material("#2a211b r0.6"), 16)
	band.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.add_child(band)
	return node


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = 0 # Never in the way of walking.
	collision_mask = 1 | KEPT_IN
	continuous_cd = true
	mass = 0.4
	angular_damp = 0.15
	linear_damp = 0.05
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	(shape.shape as SphereShape3D).radius = RADIUS
	add_child(shape)
	add_child(make_look(paint, Vector3.ZERO))
	var use := Interactable.new()
	use.prompt = "Pick up the ball"
	add_child(use)
	Blocks.add_shape(use, "Shape", Vector3.ONE * 0.16, Vector3.ZERO)
	use.used.connect(func(player: Player) -> void:
		Hands.of(player).take(to_carry(get_parent() as Node3D, paint))
		queue_free())
