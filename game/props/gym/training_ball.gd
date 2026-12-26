class_name GymMedicineBall
extends RigidBody3D
## A medicine ball in flight. F throws it, and E catches it on the way back up.

const SPEED := 6.2

var item: Held

var _handle: Interactable
var _shape: BoxShape3D
var _bounces := 0
var _quiet := 0.0


static func held(pounds: float, id: String, title: String) -> Held:
	var radius := 0.105 + pounds * 0.0022
	var made := Held.new(StringName(id), title, Vector3.ONE * radius * 2.0)
	var node := MeshInstance3D.new()
	node.mesh = GymIron.bell("ball", pounds)
	node.position.y = 0.0
	made.add_child(node)
	made.verb = "Throw"
	made.own_throw = true
	made.mass = pounds * GymIron.POUND
	made.data["radius"] = radius
	made.data["catches"] = 0
	made.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0, 0)), Vector3(0, -0.36, -0.5))
	made.on_use = func(player: Player) -> void:
		var ball := GymMedicineBall.new()
		var hands := Hands.of(player)
		var floors := FloorManager.containing(player.target) if player.target != null else null
		var home: Node = floors.floor_root if floors != null else _home(player)
		ball.item = hands.give()
		home.add_child(ball)
		var ahead := -player.camera.global_basis.z
		ball.global_position = player.camera.global_position + ahead * 0.35 - Vector3.UP * 0.12
		ball.linear_velocity = ahead * SPEED + Vector3.UP * 1.2 + player.velocity * 0.6
		ball.angular_velocity = player.camera.global_basis.x * -5.0
		Sounds.play(player.camera, "gym_training_breath", Vector3(0, -0.2, -0.2), -14.0)
	return made


static func _home(player: Player) -> Node:
	return (player.get_tree().root.find_children("*", "FloorManager", true, false)[0] as FloorManager).floor_root


func _ready() -> void:
	var radius: float = item.data.radius
	mass = item.mass
	collision_layer = 0
	collision_mask = 1
	continuous_cd = true
	angular_damp = 1.2
	contact_monitor = true
	max_contacts_reported = 1
	var rubber := PhysicsMaterial.new()
	rubber.bounce = 0.66
	rubber.friction = 0.8
	physics_material_override = rubber
	var ball := SphereShape3D.new()
	ball.radius = radius
	var shape := CollisionShape3D.new()
	shape.shape = ball
	add_child(shape)
	item.transform = Transform3D(Basis.IDENTITY, Vector3.DOWN * radius)
	add_child(item)
	_handle = Interactable.new()
	_handle.top_level = true
	_shape = BoxShape3D.new()
	var reach := CollisionShape3D.new()
	reach.shape = _shape
	_handle.add_child(reach)
	add_child(_handle)
	_handle.used.connect(_catch)
	body_entered.connect(_on_hit)


func _physics_process(delta: float) -> void:
	_quiet -= delta
	_handle.global_position = global_position
	var flying := linear_velocity.length() > 1.0
	_handle.prompt = "Catch it" if flying else "Pick up the " + item.title
	# Generous while it moves: a ball is caught with two arms.
	_shape.size = Vector3.ONE * (float(item.data.radius) * 2.0 + (0.7 if flying else 0.04))


func _on_hit(_body: Node) -> void:
	var hard := linear_velocity.length()
	if _quiet > 0.0 or hard < 0.5:
		return
	_quiet = 0.12
	_bounces += 1
	Sounds.play(get_parent() as Node3D, "gym_training_thud", (get_parent() as Node3D).to_local(global_position), linear_to_db(clampf(hard / 6.0, 0.1, 1.0)) - 3.0, randf_range(0.92, 1.05))


func _catch(player: Player) -> void:
	if linear_velocity.length() > 1.0 and _bounces > 0:
		item.data.catches = int(item.data.catches) + 1
		if int(item.data.catches) % 5 == 0:
			Captions.say(player, "%d catches." % item.data.catches, 1.6)
	Sounds.play(player.camera, "gym_training_catch", Vector3(0, -0.2, -0.3), -6.0)
	remove_child(item)
	item.position = Vector3.ZERO
	Hands.of(player).take(item)
	queue_free()
