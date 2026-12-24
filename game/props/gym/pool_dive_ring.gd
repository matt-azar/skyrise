class_name GymPoolDiveRing
extends RigidBody3D
## One of five rings on the bottom of the pool. Swim down and take them all.

const COLORS: Array[String] = [GymClub.ORANGE, GymClub.YELLOW, GymClub.SKY, GymClub.WHITE, GymClub.GREEN]
const GROUP := &"gym_pool_rings"

static var _thrown := 0 # Milliseconds.

var _pool: GymPool
var _wet := false


## Throws all five the way the player looks.
static func scatter(pool: GymPool, player: Player) -> void:
	Hands.of(player).discard()
	_thrown = Time.get_ticks_msec()
	Sounds.play(player, "gym_pool_towel", Vector3.ZERO, -14.0, 1.5)
	for i: int in 5:
		var ring := GymPoolDiveRing.new()
		ring._pool = pool
		var node := MeshInstance3D.new()
		node.mesh = GymPoolGear.one_ring(COLORS[i])
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		ring.add_child(node)
		pool.things.add_child(ring)
		var ahead := -player.camera.global_basis.z
		ring.global_position = player.camera.global_position + ahead * 0.6
		ring.linear_velocity = (ahead + Vector3.UP * 0.35).rotated(Vector3.UP, (i - 2) * 0.17 + randf_range(-0.05, 0.05)) * randf_range(4.0, 7.5)
		ring.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-2, 2), randf_range(-6, 6))


func _init() -> void:
	mass = 0.15
	collision_layer = 0
	collision_mask = 1
	continuous_cd = true
	add_to_group(GROUP)
	Blocks.add_shape(self, "Shape", Vector3(0.17, 0.02, 0.17), Vector3.ZERO)
	var handle := Interactable.new()
	handle.prompt = "Take the ring"
	add_child(handle)
	Blocks.add_shape(handle, "Shape", Vector3(0.32, 0.2, 0.32), Vector3.ZERO)
	handle.used.connect(take)


func take(player: Player) -> void:
	remove_from_group(GROUP)
	var left := get_tree().get_nodes_in_group(GROUP).size()
	Sounds.play(player, "gym_pool_clink", Vector3.ZERO, -8.0, 1.0 + (5 - left) * 0.1)
	if left == 0:
		Captions.say(player, "All five, in %d seconds." % roundi((Time.get_ticks_msec() - _thrown) / 1000.0), 4.0)
		Sounds.play(player, "gym_pool_chime", Vector3.ZERO, -8.0)
		Hands.of(player).take(GymPoolGear.dive_rings())
		GymClub.tell(player, &"dive_rings", {})
	else:
		Captions.say(player, "%d of 5." % (5 - left), 1.6)
	queue_free()


func _physics_process(delta: float) -> void:
	var at := _pool.to_local(global_position)
	var inside := _pool.is_in_water(at)
	if inside and not _wet:
		_wet = true
		_pool.splash(at, 0.18)
	if inside:
		linear_velocity = linear_velocity.lerp(Vector3(sin(at.z * 7.0 + at.y * 5.0) * 0.16, -0.75, cos(at.x * 7.0 + at.y * 4.0) * 0.16), 1.0 - exp(-4.0 * delta))
		angular_velocity *= exp(-1.5 * delta)
	if sleeping or (inside and at.y < 3.0 and get_contact_count() > 0):
		pass
