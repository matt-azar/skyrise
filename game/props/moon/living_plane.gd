class_name MoonLivingPlane
extends Held
## A paper plane. There is air in here, and a sixth of the weight, so it takes its time.

const G := 1.62
const TRIM := 2.0 # Meters a second at which it holds itself up.


func _init() -> void:
	super(&"moon_plane", "Paper plane", Vector3(0.19, 0.06, 0.28))
	verb = "Throw"
	mass = 0.02
	on_use = _throw
	pose = Transform3D(Basis.from_euler(Vector3(0.12, 0.1, 0)), Vector3(0.17, -0.12, -0.42))
	var paper := MeshInstance3D.new()
	paper.mesh = MoonLivingKit.plane()
	paper.position.y = 0.045
	paper.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(paper)


func _throw(player: Player) -> void:
	var from := global_transform
	var way := -player.camera.global_basis.z
	Hands.of(player).give()
	var flight := Flight.new(self, way)
	FloorManager.containing(player.get_tree().get_first_node_in_group(MoonBase.GROUP)).floor_root.add_child(flight)
	flight.global_transform = Transform3D(Basis.looking_at(way), from.origin + way * 0.1)
	Sounds.play(flight, "moon_living_whoosh", Vector3.ZERO, -8.0)


## The plane on its way. When it touches anything it becomes something to pick up.
class Flight extends Node3D:
	var item: Held
	var speed := 3.0
	var climb := 0.0
	var heading := 0.0
	var roll := 0.0
	var crooked := randf_range(-0.25, 0.25)
	var clock := 0.0

	func _init(plane: Held, way: Vector3) -> void:
		name = "PlaneFlight"
		item = plane
		item.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.045, 0))
		add_child(item)
		climb = asin(way.y)
		heading = atan2(way.x, way.z)

	func _physics_process(delta: float) -> void:
		clock += delta
		var lift := speed * speed / (TRIM * TRIM) * G
		speed = maxf(speed + (-G * sin(climb) - lift / 8.0) * delta, 0.25)
		climb = clampf(climb + (lift * cos(roll) - G * cos(climb)) / maxf(speed, 0.6) * delta, -1.4, 1.4)
		roll = lerpf(roll, crooked + sin(clock * 1.7) * 0.12, delta)
		heading -= sin(roll) * G / maxf(speed, 1.0) * delta
		var way := Vector3(sin(heading) * cos(climb), sin(climb), cos(heading) * cos(climb))
		var here := global_position
		var next := here + way * speed * delta
		var query := PhysicsRayQueryParameters3D.create(here, next + way * 0.12, 1)
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player != null:
			query.exclude = [player.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() or clock > 40.0:
			_come_down(here)
			return
		global_transform = Transform3D(Basis.looking_at(way).rotated(way, -roll), next)

	func _come_down(at: Vector3) -> void:
		var turned := global_basis
		remove_child(item)
		var dropped := Hands.Dropped.new(item)
		get_parent().add_child(dropped)
		dropped.global_transform = Transform3D(turned, at)
		dropped.gravity_scale = 0.35 # Paper.
		dropped.linear_velocity = -global_basis.z * -0.2
		dropped.angular_damp = 4.0
		var far := Vector2(at.x - _start.x, at.z - _start.z).length()
		if far > 1.5:
			Captions.say(self, "%d feet, and it isn't in any hurry." % roundi(far * 3.281))
		queue_free()

	var _start := Vector3.ZERO

	func _ready() -> void:
		(func() -> void: _start = global_position).call_deferred()
