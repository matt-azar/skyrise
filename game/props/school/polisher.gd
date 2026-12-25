extends Prop
## The floor polisher the night crew left running out of floor. Walk behind it.
##
## It faces +Z, and whoever holds it stands behind, at -Z.

const SPEED := 1.35
const TURN := 1.7
const BRUSH := 0.27
const EYE := Vector3(0, 1.58, -0.95)
const STAND := Vector3(0, 0, -0.9)
## Never across the elevator's door.
const KEEP_OUT := Rect2(-1.4, -2.0, 2.8, 5.0)

var speed := 0.0

var _station: PropStation
var _brush: Node3D
var _hum: AudioStreamPlayer3D
var _sheen: FloorSheen
var _holder: Player
var _look := Vector2.ZERO
var _marked := Vector3.INF
var _clock := 0.0


func _ready() -> void:
	remember()
	_build()
	_station = station("Take the polisher", "[W] [S]  Push and pull      [A] [D]  Steer      [Esc]  Let go", Vector3(0.6, 1.1, 0.9), Vector3(0, 0.55, -0.2), EYE, EYE + Vector3(0, -0.55, 1))
	_station.began.connect(_grab)
	_station.finished.connect(_let_go)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_look -= (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
			_look = _look.clamp(Vector2(-1.4, -0.7), Vector2(1.4, 0.7)))
	set_physics_process(false)


func capture() -> Variant:
	return [position.x, position.z, rotation.y]


func restore(state: Variant) -> void:
	position = Vector3(state[0], position.y, state[1])
	rotation.y = state[2]


func _grab() -> void:
	_holder = _station.player
	_holder.add_collision_exception_with(self)
	add_collision_exception_with(_holder)
	_look = Vector2.ZERO
	_marked = Vector3.INF
	if _sheen == null:
		_sheen = FloorSheen.on_floor(self, Color(0.5, 0.48, 0.42), 40.0, 0.3)
		_hum = loop("loop_school_buffer", Vector3(0, 0.2, 0.2), -9.0, 26.0)
	_hum.play()
	fact("school_polisher")
	set_physics_process(true)


func _let_go() -> void:
	set_physics_process(false)
	speed = 0.0
	if _hum != null:
		_hum.stop()
	if is_inside_tree() and _holder != null:
		var at := _free_spot()
		_holder.place(at, wrapf(global_rotation.y + PI, -PI, PI), -0.2)
		_holder.remove_collision_exception_with(self)
		remove_collision_exception_with(_holder)
	_holder = null


## The handles come right up to walls, so there may be no room behind.
func _free_spot() -> Vector3:
	var body := CylinderShape3D.new()
	body.radius = 0.31
	body.height = 1.6
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.exclude = [_holder.get_rid()]
	var space := get_world_3d().direct_space_state
	for way: Vector3 in [STAND, Vector3(0, 0, -1.15), Vector3(-0.8, 0, -0.4), Vector3(0.8, 0, -0.4), Vector3(-0.8, 0, 0.3), Vector3(0.8, 0, 0.3), Vector3(0, 0, 1.1)]:
		var at := global_transform * way
		query.transform.origin = at + Vector3.UP * 0.95
		var wall := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, at + Vector3.UP, 1, [get_rid(), _holder.get_rid()])
		if space.intersect_shape(query, 1).is_empty() and space.intersect_ray(wall).is_empty():
			return at + Vector3.UP * 0.02
	return global_position + Vector3.UP * 0.6


func _physics_process(delta: float) -> void:
	var stick := _station.stick()
	speed = move_toward(speed, -stick.y * SPEED, delta * 2.5)
	var turn := -stick.x * TURN * delta
	if not is_zero_approx(turn):
		var turned := global_transform
		turned.basis = turned.basis.rotated(Vector3.UP, turn)
		if not test_move(turned, Vector3.ZERO):
			global_transform = turned
	var sway := global_basis.x * sin(_clock * 1.9) * 0.05 * delta * absf(speed)
	var step := global_basis.z * speed * delta + sway
	if _keeps_out(step):
		speed = 0.0
		step = Vector3.ZERO
	var high := global_position.y
	var hit := move_and_collide(step)
	if hit != null:
		var door := (hit.get_collider() as Node).get_parent() as Door
		if door != null and not door.is_open:
			door.open(global_position)
		var slide := hit.get_remainder().slide(hit.get_normal())
		slide.y = 0.0
		move_and_collide(slide)
		speed *= 0.6
	global_position.y = high
	_clock += delta
	_brush.rotation.y += delta * 16.0
	_mark_floor()
	_hum.pitch_scale = lerpf(_hum.pitch_scale, 0.92 + 0.1 * absf(speed), 1.0 - exp(-4.0 * delta))
	if _holder != null:
		_holder.place(global_position + Vector3.UP * 0.02)
		var seen := Basis(Vector3.UP, PI + _look.x) * Basis(Vector3.RIGHT, -0.5 + _look.y)
		_station.aim(global_transform * Transform3D(seen, EYE + Vector3(0, sin(_clock * 71.0) * 0.0008, 0)))


func _keeps_out(step: Vector3) -> bool:
	var floors := FloorManager.containing(self)
	if floors == null:
		return false
	var nose := floors.floor_root.to_local(global_position + global_basis.z * 0.35 * signf(speed))
	var way := floors.floor_root.global_basis.inverse() * step
	var before := Vector2(nose.x, nose.z)
	var after := before + Vector2(way.x, way.z)
	var middle := KEEP_OUT.get_center()
	return KEEP_OUT.has_point(after) and after.distance_to(middle) < before.distance_to(middle)


func _mark_floor() -> void:
	var here := global_transform * Vector3(0, 0.004, 0.12)
	if _marked != Vector3.INF and here.distance_to(_marked) < 0.14:
		return
	var side := global_basis.x * BRUSH
	_sheen.add(here + side, here - side, _marked != Vector3.INF)
	_marked = here


func _build() -> void:
	part(SchoolKit.shape("machines/machines", "Polisher"), Vector3.ZERO)
	_brush = pivot(Vector3(0, 0, 0.12))
	part(SchoolKit.shape("machines/machines", "Brush"), Vector3.ZERO, _brush)
