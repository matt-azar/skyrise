class_name MobyTownSnowball
extends Node3D
## A thrown snowball. It flies and falls, bursts on whatever it meets, and tells it: anything with
## `struck(at, speed)` swings, rings or complains.

const RADIUS := 0.045
const GRAVITY := 9.8
const SPEED := 11.0
const SECONDS := 6.0

var speed := Vector3.ZERO

var _age := 0.0
var _by: Player


## Three snowballs to carry. F throws one.
static func hold(player: Player, count := 3) -> void:
	var held := Held.new(&"snowball", "Snowball", Vector3.ONE * 0.1)
	var ball_mesh := mesh()
	for i: int in count:
		var one := MeshInstance3D.new()
		one.mesh = ball_mesh
		one.position = [Vector3(0, 0.045, 0), Vector3(0.075, 0.04, 0.03), Vector3(-0.06, 0.04, 0.05)][i]
		held.add_child(one)
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.24, -0.45))
	held.verb = "Throw"
	held.own_throw = true
	held.data = {"left": count}
	held.on_use = func(by: Player) -> void:
		launch(by)
		held.data["left"] = int(held.data["left"]) - 1
		if int(held.data["left"]) <= 0:
			Hands.of(by).discard()
		else:
			held.get_child(int(held.data["left"])).queue_free()
	Hands.of(player).take(held)


static func mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.ball(Vector3.ONE * RADIUS * 2.0, Vector3.ZERO, "moby_snow_loose", Vector3.ZERO, 10)
	made.ball(Vector3.ONE * RADIUS * 1.7, Vector3(0.008, 0.006, 0.005), "moby_snow_loose", Vector3(30, 40, 0), 8)
	return made.build()


static func launch(by: Player) -> MobyTownSnowball:
	var floors := FloorManager.containing(by)
	var home: Node = by.get_parent() if floors == null else floors
	var ball := MobyTownSnowball.new()
	ball._by = by
	home.add_child(ball)
	ball.global_position = by.camera.global_transform * Vector3(0.12, -0.08, -0.35)
	var aim := by.camera.global_transform * Vector3(0, 0, -7.0)
	ball.speed = (aim - ball.global_position).normalized() * SPEED + Vector3.UP * 1.6
	Sounds.play(by.camera, "moby_town_throw", Vector3.ZERO, -12.0, randf_range(0.95, 1.1))
	return ball


func _ready() -> void:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh()
	add_child(shown)
	Blocks.light_from_probes(self)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > SECONDS:
		queue_free()
		return
	speed.y -= GRAVITY * delta
	var next := global_position + speed * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, next, 1, [_by.get_rid()] if is_instance_valid(_by) else [])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_position = next
		rotate_x(9.0 * delta)
		return
	_burst(hit.position as Vector3, hit.normal as Vector3)
	var node := hit.collider as Node
	while node != null and not node.has_method(&"struck"):
		node = node.get_parent()
	if node != null:
		node.call(&"struck", hit.position, speed)
	queue_free()


## Bits of snow fly off, and a white mark stays on the wall for a while.
func _burst(at: Vector3, normal: Vector3) -> void:
	var where := Node3D.new()
	get_parent().add_child(where)
	where.global_position = at
	Sounds.play(where, "moby_town_splat", Vector3.ZERO, -4.0, randf_range(0.9, 1.1))
	var mark := MeshInstance3D.new()
	mark.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.05, 0.006), Vector2(0.02, 0.018), Vector2(0, 0.02)]), Blocks.material("moby_snow_loose"), 9)
	where.add_child(mark)
	mark.basis = Basis(Quaternion(Vector3.UP, normal)) if normal.dot(Vector3.UP) > -0.99 else Basis(Vector3.RIGHT, PI)
	var bits := CPUParticles3D.new()
	var bit := SphereMesh.new()
	bit.radius = 0.009
	bit.height = 0.016
	bit.radial_segments = 6
	bit.rings = 3
	bit.material = Blocks.material("moby_snow_loose")
	bits.mesh = bit
	bits.amount = 18
	bits.one_shot = true
	bits.explosiveness = 1.0
	bits.lifetime = 0.7
	bits.direction = normal
	bits.spread = 60.0
	bits.initial_velocity_min = 0.6
	bits.initial_velocity_max = 2.2
	where.add_child(bits)
	bits.emitting = true
	Blocks.light_from_probes(where)
	var timer := Timer.new()
	timer.one_shot = true
	timer.autostart = true
	timer.wait_time = 25.0
	timer.timeout.connect(where.queue_free)
	where.add_child(timer)
