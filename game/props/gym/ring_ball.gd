class_name GymRingBall
extends GymRingProp
## A big ball to roll, sit on and bounce, or a medicine ball to carry and throw.
##
## In the mirror, a ball with `elsewhere` rests a little apart from where it is.

const HELD := "gym_medicine_ball"
const HOME := Rect2(-7.8, -14.7, 15.6, 9.5) # The two rooms, on the plan.

@export var radius := 0.33
@export var color := "#7fb9e0 r0.42"
@export var heavy := false
@export var elsewhere := Vector3.ZERO

var body: RigidBody3D

var _skin: Node3D
var _station: PropStation
var _handle: Interactable
var _twin: Node3D
var _seat_y := 0.0
var _rise := 0.0
var _rise_speed := 0.0
var _hopping := false
var _was_speed := Vector3.ZERO


func _ready() -> void:
	remember()
	body = RigidBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 1
	body.mass = 5.0 if heavy else 1.0
	body.continuous_cd = true
	body.linear_damp = 0.25 if heavy else 0.35
	body.angular_damp = 0.8
	var rubber := PhysicsMaterial.new()
	rubber.bounce = 0.12 if heavy else 0.72
	rubber.friction = 0.8
	body.physics_material_override = rubber
	var shape := CollisionShape3D.new()
	var round_shape := SphereShape3D.new()
	round_shape.radius = radius
	shape.shape = round_shape
	body.add_child(shape)
	body.position = Vector3(0, radius, 0)
	add_child(body)
	body.sleeping = true
	_skin = pivot(Vector3.ZERO, body)
	_paint(_skin)
	if heavy:
		_handle = handle("Pick up the medicine ball", Vector3.ONE * radius * 2.0, Vector3.ZERO, _pick_up, body)
	else:
		_station = station("Sit on the ball", "[Space]  Bounce      [Esc]  Get off", Vector3(radius * 1.9, radius * 1.9, radius * 1.9), Vector3(0, radius, 0),
				Vector3(0, radius * 2.0 + 0.7, 0), Vector3(0, 1.0, 2.0))
		_station.began.connect(_sit)
		_station.finished.connect(_get_up)
	if elsewhere != Vector3.ZERO:
		_twin = pivot(Vector3.ZERO)
		_twin.top_level = true
		_paint(_twin)
		_only_seen(_skin, GymRingMirror.NOT_IN_MIRRORS)
		_only_seen(_twin, HotelBallMirror.ONLY_MIRRORS)
		_twin.visible = false
	wake_within(3.0)
	_follow()


func capture() -> Variant:
	return [body.global_position.x, body.global_position.y, body.global_position.z] if body.visible else null


func restore(state: Variant) -> void:
	if state == null: # It was in somebody's hands.
		return
	var at := Vector3(state[0], state[1], state[2])
	if HOME.has_point(Vector2(at.x, at.z)):
		body.global_position = at
		body.sleeping = true
		_follow()


func is_busy() -> bool:
	return not body.sleeping or (_station != null and _station.in_use()) or _was_speed != Vector3.ZERO


func _process(delta: float) -> void:
	if _station != null and _station.in_use():
		_ride(minf(delta, 0.03))
	else:
		_shove()
	if not body.visible:
		return
	var speed := body.linear_velocity
	if (speed - _was_speed).length() > 1.1:
		sound(S + ("canvas" if heavy else "bounce"), to_local(body.global_position), clampf((speed - _was_speed).length() * 2.0 - 14.0, -14.0, 0.0))
	_was_speed = speed if speed.length() > 0.05 else Vector3.ZERO
	if body.global_position.y < global_position.y - 1.0 or not HOME.grow(5.0).has_point(Vector2(body.global_position.x, body.global_position.z)):
		body.linear_velocity = Vector3.ZERO
		body.global_position = global_position + Vector3.UP * radius
	_follow()


## Walking into it sends it rolling.
func _shove() -> void:
	var who := player()
	if who == null or not body.visible or who.station != null:
		return
	var away := body.global_position - who.global_position
	if away.y > 1.6 or away.y < -0.5:
		return
	away.y = 0.0
	var gap := radius * 0.8 + Player.RADIUS - away.length()
	if gap <= 0.0:
		return
	var push := maxf(who.velocity.dot(away.normalized()), 0.4) * (0.7 if heavy else 1.45)
	var now := body.linear_velocity.dot(away.normalized())
	if now < push:
		body.sleeping = false
		body.linear_velocity += away.normalized() * (push - now)


func _ride(delta: float) -> void:
	if _station.is_held() and _rise <= 0.01:
		_rise_speed = 2.1
		_hopping = true
		sound(S + "bounce", to_local(body.global_position), -8.0, 0.85)
	# On the ball it is a spring; above it, free fall.
	var pull := -9.0 if _rise > 0.0 else -_rise * 160.0 - _rise_speed * (1.5 if _hopping else 5.0) - 9.0 * 0.4
	_rise_speed += pull * delta
	_rise += _rise_speed * delta
	if _rise < -0.12:
		_rise = -0.12
		_rise_speed = absf(_rise_speed) * 0.7
	if _rise_speed > 0.0 and _rise > 0.0 and not _station.is_held():
		_rise_speed *= exp(-3.0 * delta)
	var flat := clampf(-minf(_rise, 0.0) / radius, 0.0, 0.3)
	_skin.global_basis = Basis.from_scale(Vector3(1.0 + flat * 0.5, 1.0 - flat, 1.0 + flat * 0.5)) * Basis(body.basis.orthonormalized())
	_skin.global_position = body.global_position - Vector3(0, radius * flat, 0)
	var eye := body.global_position + Vector3(0, _seat_y + maxf(_rise, -0.12), 0)
	_station.aim(Transform3D(Basis.from_euler(Vector3(-0.08, _station.player.yaw, 0)), eye))


func _sit(_unused: Variant = null) -> void:
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	body.freeze = true
	_seat_y = radius + 0.66
	_rise = 0.0
	_rise_speed = -0.7
	_hopping = false
	set_process(true)


func _get_up() -> void:
	body.freeze = false
	_skin.transform = Transform3D.IDENTITY
	fact("gym_ring_ball")


func _follow() -> void:
	if _station != null and not _station.in_use():
		_station.global_position = body.global_position
	if _twin != null:
		_twin.visible = body.sleeping and body.visible
		_twin.global_transform = Transform3D(body.global_basis, body.global_position + elsewhere)
		_only_seen(_skin, GymRingMirror.NOT_IN_MIRRORS if _twin.visible else 1)


func _pick_up(by: Player) -> void:
	var item := Held.new(HELD, "Medicine ball", Vector3.ONE * radius * 2.0)
	var skin := Node3D.new()
	skin.position.y = radius
	item.add_child(skin)
	_paint(skin)
	item.pose = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0, -0.52, -0.55))
	item.mass = 5.0
	item.verb = "Throw"
	item.own_throw = true
	item.on_use = _throw
	Hands.of(by).take(item)
	body.visible = false
	body.freeze = true
	_handle.enabled = false


func _throw(by: Player) -> void:
	Hands.of(by).discard()
	var ahead := -by.camera.global_basis.z
	body.visible = true
	_handle.enabled = true
	body.freeze = false
	body.global_position = by.camera.global_position + ahead * 0.3 - Vector3.UP * 0.25
	body.linear_velocity = ahead * 5.2 + Vector3.UP * 1.4 + by.velocity * 0.6
	body.angular_velocity = by.camera.global_basis.x * -4.0
	body.sleeping = false
	sound(S + "swing", to_local(by.camera.global_position), -10.0, 0.8)
	set_process(true)
	fact("gym_ring_medicine_ball")


func _paint(on: Node3D) -> void:
	if heavy:
		var skin := Blocks.material(color)
		var white := Blocks.material("#f1ece0 r0.7")
		var parts: Array[Array] = [[Shapes.sphere(Vector3.ONE * radius * 2.0, skin, 24), Vector3.ZERO]]
		for i: int in 3:
			var ring_path := PackedVector3Array()
			for k: int in 33:
				ring_path.append(Basis(Vector3.UP, PI * i / 3.0) * Vector3(cos(TAU * k / 32.0), sin(TAU * k / 32.0), 0) * (radius + 0.0005))
			parts.append([Shapes.tube(ring_path, 0.003, white, 5), Vector3.ZERO])
		part(joined(parts), Vector3.ZERO, on)
		return
	var rubber := Blocks.material(color)
	var outline := PackedVector2Array()
	for i: int in 49: # Fine grooves run round it.
		var angle := -PI / 2.0 + PI * i / 48.0
		var out := radius - (0.0035 if i % 4 == 0 and i > 6 and i < 42 else 0.0)
		outline.append(Vector2(maxf(cos(angle) * out, 0.0), sin(angle) * out))
	part(Shapes.lathe(outline, rubber, 32), Vector3.ZERO, on)


func _only_seen(on: Node3D, layers: int) -> void:
	for mesh: Node in on.get_children():
		(mesh as MeshInstance3D).layers = layers
