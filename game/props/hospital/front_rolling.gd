class_name HospitalFrontRolling
extends Prop
## Something on wheels that the player moves about: the wheelchair and the gurney.
## It faces +Z. It asks the physics space where it fits, follows slopes, opens doors
## it bumps into, and never goes into the elevator.
##
## The player's body rides along inside it, always over open floor. Getting off puts
## them beside it. When the floor is loaded again it is back where it belongs.

const BEFORE_ELEVATOR := Rect2(-1.1, -5.0, 2.2, 7.7)
const HIGHEST_STEP := 0.05
const NUDGES: Array[Vector3] = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]

var speed := 0.0
var turning := 0.0

var _bounds := Vector3(0.68, 0.75, 1.0) ## Must be free of everything solid.
var _middle := Vector3(0, 0.52, 0.06)
var _body_at := Vector3.ZERO ## Where the player's body is meanwhile.
var _rider: Player
var _riding: PropStation
var _look := Vector2.ZERO
var _slope := 0.0
var _shake := 0.0
var _aimed: Interactable
var _roll: AudioStreamPlayer3D
var _solid: CollisionShape3D


func _ready() -> void:
	_build()
	_roll = loop("loop_hospital_front_roll", Vector3(0, 0.2, 0), -12.0, 14.0)
	set_physics_process(false)
	set_process(false)


func _build() -> void:
	pass


## Makes something the player can move it with. `eye` is where their eyes are.
func ride(prompt: String, hint: String, size: Vector3, at: Vector3, eye: Vector3) -> PropStation:
	var made := station(prompt, hint, size, at, eye, eye + Vector3(0, -0.2, 1))
	made.process_priority = -5 # Before the player's camera follows.
	made.began.connect(func() -> void:
		_riding = made
		_mount())
	made.finished.connect(_dismount)
	made.pressed.connect(_on_pressed)
	return made


func _mount() -> void:
	_rider = _riding.player
	_rider.add_collision_exception_with(self)
	add_collision_exception_with(_rider)
	_look = Vector2.ZERO
	speed = 0.0
	turning = 0.0
	_loosen()
	set_physics_process(true)
	set_process(true)


func _dismount() -> void:
	set_physics_process(false)
	set_process(false)
	speed = 0.0
	turning = 0.0
	if _roll != null:
		_roll.stop()
	_point_at(null)
	var rider := _rider
	_rider = null
	if not is_inside_tree() or rider == null or not rider.is_inside_tree():
		return
	var spot := _way_off(rider)
	rider.place(spot if spot != Vector3.INF else rider.global_position, wrapf(global_rotation.y + PI + _look.x, -PI, PI), 0.0)
	if spot != Vector3.INF:
		rider.remove_collision_exception_with(self)
		remove_collision_exception_with(rider)
	else:
		_let_out(rider)


## Something may have swung or been pushed against it. Finds the nearest place it fits.
func _loosen() -> bool:
	if _fits(global_transform):
		return true
	for reach: int in 14:
		for way: int in 12:
			var there := _settled(global_transform.translated(Vector3(sin(TAU * way / 12.0), 0, cos(TAU * way / 12.0)) * 0.05 * (reach + 1)))
			if there != Transform3D() and _fits(there):
				global_transform = there
				return true
	return false


## Boxed in on every side: the player walks out through it.
func _let_out(rider: Player) -> void:
	while is_inside_tree() and is_instance_valid(rider) and _rider == null and rider.global_position.distance_to(global_position) < 1.0:
		await get_tree().create_timer(0.2, false).timeout
	if is_inside_tree() and is_instance_valid(rider) and _rider == null:
		rider.remove_collision_exception_with(self)
		remove_collision_exception_with(rider)


## Somewhere beside it with room to stand, or Vector3.INF.
func _way_off(rider: Player) -> Vector3:
	var body := CapsuleShape3D.new()
	body.radius = Player.RADIUS + 0.02
	body.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 1
	query.exclude = [rider.get_rid()]
	var space := get_world_3d().direct_space_state
	for way: Vector3 in [Vector3(-0.72, 0, 0.1), Vector3(0.72, 0, 0.1), Vector3(0, 0, 1.0), Vector3(-0.8, 0, 0.7), Vector3(0.8, 0, 0.7), Vector3(0, 0, -0.95), Vector3(-1.0, 0, 0), Vector3(1.0, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		var at := global_transform * way
		var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 0.6, 1, [get_rid(), rider.get_rid()]))
		if down.is_empty() or _is_forbidden(at):
			continue
		var feet: Vector3 = down.position
		query.transform.origin = feet + Vector3.UP * 0.9
		var between := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.1, feet + Vector3.UP * 1.1, 1, [get_rid(), rider.get_rid()])
		if space.intersect_shape(query, 1).is_empty() and space.intersect_ray(between).is_empty():
			return feet + Vector3.UP * 0.02
	return Vector3.INF


func _physics_process(delta: float) -> void:
	if _riding == null or not _riding.in_use():
		return
	_drive(delta, _riding.stick())
	var turn := turning * delta
	if not is_zero_approx(turn):
		_turn(turn)
	var step := global_basis.z
	step.y = 0.0
	step = step.normalized() * speed * delta
	var before := global_position
	if step.length() > 0.00001:
		_step(step)
	var gone := Vector2(global_position.x - before.x, global_position.z - before.z).length()
	_moved(gone * signf(speed), turn)
	var loudness := clampf(absf(speed) / 2.6 + absf(turning) * 0.12, 0.0, 1.0)
	if loudness > 0.02:
		if not _roll.playing:
			_roll.play()
		_roll.volume_db = lerpf(-34.0, -13.0, sqrt(loudness))
		_roll.pitch_scale = 0.75 + 0.5 * loudness
	elif _roll.playing:
		_roll.stop()
	if _rider != null:
		_rider.place(global_transform * _body_at + Vector3.UP * 0.02)
	_point_at(_find())


func _process(delta: float) -> void:
	if _riding == null or not _riding.in_use():
		return
	var pad := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
	_glance(pad * pad.length() * Player.STICK_RADIANS * delta)
	_shake = move_toward(_shake, 0.0, delta * 1.6)
	_aim(delta)


## Speeds and turning for this moment. `stick` is as for walking.
func _drive(_delta: float, _stick: Vector2) -> void:
	pass


## It went this far, forward or back, and turned.
func _moved(_far: float, _turned: float) -> void:
	pass


func _aim(_delta: float) -> void:
	pass


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_glance(-(event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity)
	elif event.is_action_pressed(&"interact") and _aimed != null and is_instance_valid(_aimed) and _rider != null:
		_aimed.use(_rider)


func _glance(by: Vector2) -> void:
	_look.x = clampf(_look.x + by.x, -2.5, 2.5)
	_look.y = clampf(_look.y + by.y, -1.2, 1.2)


func _head(eye: Vector3) -> Transform3D:
	var time := Time.get_ticks_msec() / 1000.0
	var jolt := Vector3(sin(time * 71.0), sin(time * 83.0 + 1.0), 0) * _shake * _shake * 0.05
	return Transform3D(Basis.from_euler(Vector3(_look.y, PI + _look.x, 0)), eye + jolt)


func _is_braking() -> bool:
	return _riding != null and _riding.is_held() and not Input.is_action_pressed(&"interact")


# --- Where it fits


func _turn(by: float) -> void:
	var turned := global_transform
	turned.basis = Basis(Vector3.UP, by) * turned.basis
	if _fits(turned):
		global_transform = turned
		return
	for nudge: Vector3 in NUDGES: # Off the wall a little, as anybody would.
		var beside := turned
		beside.origin += nudge * 0.035
		if _fits(beside):
			global_transform = beside
			return
	turning = 0.0


func _step(by: Vector3) -> void:
	for way: Vector3 in [by, Vector3(by.x, 0, 0), Vector3(0, 0, by.z)]:
		if way.length() < by.length() * 0.2:
			continue
		var there := _settled(global_transform.translated(way))
		if there != Transform3D() and _fits(there):
			_slope = (there.basis.z).normalized().y
			global_transform = there
			if way != by:
				speed *= 0.985
			return
	if absf(speed) > 0.45:
		sound("hospital_front_bump", Vector3(0, 0.3, 0.5 * signf(speed)), lerpf(-20.0, -7.0, clampf(absf(speed) / 3.0, 0.0, 1.0)), randf_range(0.9, 1.1))
		_shake = clampf(absf(speed) * 0.4, 0.2, 1.0)
	speed *= -0.18


## The same place with its wheels on the ground, or Transform3D() if there is none
## there or it is too much of a step.
func _settled(there: Transform3D) -> Transform3D:
	var space := get_world_3d().direct_space_state
	var flat := there.basis.z
	flat.y = 0.0
	flat = flat.normalized()
	var ends: Array[Vector3] = []
	for end: float in [0.36, -0.3]:
		var at := there.origin + flat * end
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.45, at + Vector3.DOWN * 0.5, 1, _not_us()))
		if hit.is_empty():
			return Transform3D()
		ends.append(hit.position)
	var along := (ends[0] - ends[1]).normalized()
	if absf(along.y) > 0.42:
		return Transform3D()
	var height := lerpf(ends[1].y, ends[0].y, 0.3 / 0.66)
	if absf(height - global_position.y) > HIGHEST_STEP:
		return Transform3D()
	var side := Vector3.UP.cross(along).normalized()
	return Transform3D(Basis(side, along.cross(side), along), Vector3(there.origin.x, height, there.origin.z))


func _fits(there: Transform3D) -> bool:
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.0, 0.5]:
			if _is_forbidden(there * (_middle + Vector3(x * _bounds.x, 0, z * _bounds.z))):
				return false
	var box_shape := BoxShape3D.new()
	box_shape.size = _bounds
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box_shape
	query.collision_mask = 1
	query.exclude = _not_us()
	query.transform = there * Transform3D(Basis.IDENTITY, _middle)
	var hits := get_world_3d().direct_space_state.intersect_shape(query, 4)
	for hit: Dictionary in hits:
		var door := (hit.collider as Node).get_parent() as Door
		if door != null and not door.is_open:
			door.open(global_position)
	return hits.is_empty()


func _is_forbidden(point: Vector3) -> bool:
	var floors := FloorManager.containing(self)
	if floors == null:
		return false
	var at := floors.floor_root.to_local(point)
	return BEFORE_ELEVATOR.has_point(Vector2(at.x, at.z))


func _not_us() -> Array[RID]:
	var us: Array[RID] = [get_rid()]
	if _rider != null:
		us.append(_rider.get_rid())
	return us


# --- What the rider can reach


func _find() -> Interactable:
	if _riding == null or _riding.view == null or _rider == null:
		return null
	var from := _riding.view.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - _riding.view.global_basis.z * Player.REACH, 1 | Interactable.LAYER, _not_us())
	query.collide_with_areas = true
	var found := get_world_3d().direct_space_state.intersect_ray(query).get("collider") as Interactable
	if found == null or not found.enabled or found is ActivityStation or found is Seat: # One thing at a time.
		return null
	return found if not is_ancestor_of(found) else null


func _point_at(thing: Interactable) -> void:
	if thing == _aimed:
		return
	_aimed = thing
	if _rider != null:
		_rider.prompt_changed.emit(thing.prompt if thing != null else "")
