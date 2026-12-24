class_name GymPoolThings
extends Node3D
## Whatever is dropped or thrown in the pool floats or sinks. An item says how
## heavy it is for its size in `data["density"]`, where 1 is water. Anything
## else is judged by its mass.

const DRAG := 2.4
const HARD_FALL := 1.2

var pool: GymPool

var _bodies: Array[Hands.Dropped] = []
var _wet: Dictionary[Hands.Dropped, bool] = {}
var _floor: Node


func _ready() -> void:
	set_physics_process(false)
	var floors := FloorManager.containing(self)
	_floor = floors.floor_root if floors != null else null
	if _floor != null:
		_floor.child_entered_tree.connect(_on_child)
	leave(GymPoolGear.duck(), Vector3(12.4, GymPool.WATER_Y - 0.04, 5.2), 2.0)
	leave(GymPoolGear.kickboard(1), Vector3(17.3, GymPool.WATER_Y - 0.02, -4.4), 0.7)


func _on_child(node: Node) -> void:
	if node is Hands.Dropped:
		add(node as Hands.Dropped)


func add(body: Hands.Dropped) -> void:
	if not body in _bodies:
		_bodies.append(body)
		body.tree_exiting.connect(_forget.bind(body))
		set_physics_process(true)


func _forget(body: Hands.Dropped) -> void:
	_bodies.erase(body)
	_wet.erase(body)


## Puts something in the pool or beside it from the start.
func leave(item: Held, at: Vector3, turn := 0.0) -> Hands.Dropped:
	var body := Hands.Dropped.new(item)
	add_child(body)
	body.position = at
	body.rotation.y = turn
	add(body)
	return body


## Throws what the player carries, the way they look.
static func throw(player: Player, speed: float) -> Hands.Dropped:
	var ahead := -player.camera.global_basis.z
	var body := Hands.of(player).put_down()
	if body != null:
		body.global_position = player.camera.global_position + ahead * 0.5
		body.linear_velocity = ahead * speed + Vector3.UP * speed * 0.22 + player.velocity * 0.5
		body.angular_velocity = Vector3(randf_range(-2, 2), randf_range(-3, 3), randf_range(-2, 2))
	return body


static func density_of(item: Held) -> float:
	if item.data.has("density"):
		return float(item.data["density"])
	return clampf(item.mass / maxf(item.size.x * item.size.y * item.size.z * 600.0, 0.0001), 0.2, 3.0)


func bodies() -> Array[Hands.Dropped]:
	return _bodies


func _physics_process(delta: float) -> void:
	if _bodies.is_empty():
		set_physics_process(false)
		return
	var swimmer := pool.swimmer()
	for body: Hands.Dropped in _bodies:
		if body.sleeping or body.freeze:
			continue
		var at := pool.to_local(body.global_position)
		var top := pool.surface_at(at)
		var inside := at.x > GymPool.LOW.x and at.x < GymPool.HIGH.x and absf(at.z) < GymPool.HIGH.z and at.y < top and at.y > 0.0
		if inside != _wet.get(body, false):
			_wet[body] = inside
			if inside and -body.linear_velocity.y > 0.7:
				pool.splash(Vector3(at.x, top, at.z), clampf(-body.linear_velocity.y * 0.055 + body.mass * 0.12, 0.12, 0.7))
		if not inside:
			continue
		_buoy(body, top - at.y, delta)
		if swimmer != null:
			var off := body.global_position - swimmer.global_position
			off.y = 0.0
			if off.length() < 0.55 and at.y > GymPool.WATER_Y - 0.6: # Pushed along by the swimmer.
				body.apply_central_impulse(off.normalized() * body.mass * 3.0 * delta)


func _buoy(body: Hands.Dropped, deep: float, delta: float) -> void:
	var density := density_of(body.item)
	var tall := maxf(body.item.size.y, 0.04)
	var wet := clampf(deep / tall, 0.0, 1.0)
	var weight := 9.8 * body.mass
	var speed := body.linear_velocity
	body.apply_central_force(Vector3.UP * weight * minf(wet / density, 2.2 if density < 1.0 else 0.93))
	body.apply_central_force(-speed * body.mass * DRAG * wet * (1.0 + speed.length() * 0.5))
	if density < 1.0:
		body.sleeping = false
		var tilt := body.global_basis.y.cross(Vector3.UP)
		var spin := tilt * 3.0 + Vector3.UP * body.angular_velocity.y * 0.98
		body.angular_velocity = body.angular_velocity.lerp(spin, 1.0 - exp(-4.0 * delta * wet))
		if speed.length() > 0.35 and randf() < delta * 2.5:
			pool.ripple(pool.to_local(body.global_position), 0.08)
