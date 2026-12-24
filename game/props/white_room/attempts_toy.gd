class_name WhiteRoomToy
extends RigidBody3D
## Something large and light to push about. It never blocks the player, and goes
## back where it belongs if it gets out of its room.

const LAYER := 8 # Toys only bump into the room and each other.
const NEAR := 0.34

var home := Vector3.ZERO
## The part of the floor's plan it belongs in.
var within := Rect2()
var kind := ""
var reach := 0.4

var _rolled := false
var _quiet := 0.0


func _init(new_kind := "wr_attempts_wool", new_reach := 0.4) -> void:
	kind = new_kind
	reach = new_reach


func _ready() -> void:
	mass = 1.2
	collision_layer = LAYER
	collision_mask = 1 | LAYER
	linear_damp = 0.5
	angular_damp = 0.9
	position = home
	WhiteRoomCopy.looks(self, kind, Vector3.ZERO)
	var shape := CollisionShape3D.new()
	if _is_die():
		var cube := BoxShape3D.new()
		cube.size = Vector3.ONE * reach * 2.0
		shape.shape = cube
		rotation.y = home.x
	else:
		var round_one := SphereShape3D.new()
		round_one.radius = reach
		shape.shape = round_one
	add_child(shape)
	var bouncy := PhysicsMaterial.new()
	bouncy.bounce = 0.25
	bouncy.friction = 0.7
	physics_material_override = bouncy
	var throw := Interactable.new()
	throw.prompt = "Roll the die" if _is_die() else "Push the ball"
	add_child(throw)
	Blocks.add_shape(throw, "Shape", Vector3.ONE * reach * 1.9, Vector3.ZERO)
	throw.used.connect(_throw)
	can_sleep = true
	sleeping = true


func _is_die() -> bool:
	return kind.ends_with("die")


func _throw(player: Player) -> void:
	var ahead := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
	sleeping = false
	if _is_die():
		linear_velocity = ahead * 1.6 + Vector3.UP * 3.4
		angular_velocity = Vector3(randf_range(-9, 9), randf_range(-5, 5), randf_range(-9, 9))
		_rolled = true
		_quiet = 0.0
		Sounds.play(self, "white_room_attempts_die", Vector3.ZERO, -5.0, randf_range(0.9, 1.1))
	else:
		apply_central_impulse(ahead * 3.4 * mass)
		Sounds.play(self, "white_room_attempts_wool", Vector3.ZERO, -8.0)


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var from := global_position - player.global_position
	var height := from.y
	from.y = 0.0
	if from.length() < reach + NEAR and height > -0.2 and height < 1.9 and from.length() > 0.01:
		var way := from.normalized()
		var speed := maxf(player.velocity.dot(way) * 1.15, 0.0) + (reach + NEAR - from.length()) * 1.5
		var missing := speed - linear_velocity.dot(way)
		if missing > 0.0:
			sleeping = false
			apply_impulse(way * missing * mass * 0.6, Vector3.UP * reach * 0.5)
	if sleeping:
		return
	if _rolled:
		_quiet = _quiet + delta if linear_velocity.length() < 0.06 and angular_velocity.length() < 0.15 else 0.0
		if _quiet > 0.25:
			_rolled = false
			if from.length() < 7.0:
				Captions.say(self, "%s." % ["One", "Two", "Three", "Four", "Five", "Six"][shows() - 1], 2.0)
	var here := (get_parent() as Node3D).to_global(Vector3.ZERO)
	var plan := Vector2(global_position.x, global_position.z)
	if not within.has_point(plan) or global_position.y < here.y - 0.6:
		_go_home()


## The number on top.
func shows() -> int:
	var sides: Array[Vector3] = [Vector3.UP, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN]
	var best := 0
	for i: int in sides.size():
		if (global_basis * sides[i]).y > (global_basis * sides[best]).y:
			best = i
	return best + 1


func _go_home() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	position = home
