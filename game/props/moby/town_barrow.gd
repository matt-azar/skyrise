class_name MobyTownBarrow
extends Prop
## Queequeg's wheelbarrow, with his chest lashed to it. It can be pushed along the wharf and the lane,
## or shouldered, which is how he used the first one he ever saw. The origin is under the load and
## the handles are toward -Z, so it is pushed toward +Z.

const AWAY := 1.12
const NEAR := 0.62
const REACH := 0.62 # From the origin to the front of the wheel.
const SHORE := [Rect2(-19.6, 1.5, 39.2, 2.7), Rect2(8.2, -14.7, 3.6, 16.5)]

## "", "push" or "shoulder".
var mode := ""

var _body: Node3D
var _wheel: Node3D
var _push: Interactable
var _lift: Interactable
var _story: Interactable
var _by: Player
var _squeak: AudioStreamPlayer3D
var _shapes: Array[CollisionShape3D] = []
var _storey := 0.0
var _home := Transform3D.IDENTITY
var _told := 0


func _ready() -> void:
	_storey = position.y
	_home = transform
	_body = pivot(Vector3.ZERO)
	part(_build(), Vector3.ZERO, _body)
	_wheel = pivot(Vector3(0, 0.21, 0.42), _body)
	var wheel := BowlingAssembly.new()
	wheel.add(Shapes.lathe(PackedVector2Array([Vector2(0.175, -0.02), Vector2(0.21, -0.02), Vector2(0.21, 0.02), Vector2(0.175, 0.02), Vector2(0.175, -0.02)]), null, 22), Vector3.ZERO, "#26282a r0.6 m0.5", Vector3(0, 0, 90))
	for i: int in 3:
		wheel.box(Vector3(0.025, 0.37, 0.045), Vector3.ZERO, "#4a3524 r0.8", Vector3(i * 60.0, 0, 0))
	wheel.cylinder(0.032, 0.09, Vector3.ZERO, "#4a3524 r0.8", Vector3(0, 0, 90))
	part(wheel.build(), Vector3.ZERO, _wheel)
	for solid: Array in [[Vector3(0.56, 0.62, 0.75), Vector3(0, 0.45, 0.05)], [Vector3(0.12, 0.42, 0.42), Vector3(0, 0.21, 0.42)]]:
		var shape := CollisionShape3D.new()
		var form := BoxShape3D.new()
		form.size = solid[0]
		shape.shape = form
		shape.position = solid[1]
		add_child(shape)
		_shapes.append(shape)
	_push = handle("Push the barrow", Vector3(0.6, 0.28, 0.5), Vector3(0, 0.5, -0.62), func(player: Player) -> void: _toggle(player, "push"))
	_lift = handle("Shoulder the barrow", Vector3(0.18, 0.44, 0.46), Vector3(0, 0.22, 0.44), func(player: Player) -> void: _toggle(player, "shoulder"))
	_story = handle("Look at the chest", Vector3(0.6, 0.5, 0.62), Vector3(0, 0.66, 0.05), _tell)
	_squeak = loop("loop_moby_town_wheel", Vector3(0, 0.2, 0.4), -16.0, 10.0)
	set_physics_process(false)
	Blocks.light_from_probes(self)


func _build() -> Mesh:
	var made := BowlingAssembly.new()
	var wood := "moby_beam_loose"
	for side: float in [-1.0, 1.0]:
		made.tube([Vector3(side * 0.29, 0.52, -0.82), Vector3(side * 0.27, 0.47, -0.55), Vector3(side * 0.2, 0.36, 0.1), Vector3(side * 0.07, 0.22, 0.44)], 0.024, wood)
		made.box(Vector3(0.04, 0.4, 0.05), Vector3(side * 0.24, 0.2, -0.34), wood, Vector3(-8, 0, -side * 5.0))
		made.box(Vector3(0.02, 0.13, 0.7), Vector3(side * 0.26, 0.47, -0.02), wood, Vector3(7, 0, side * 16.0))
	made.box(Vector3(0.48, 0.025, 0.72), Vector3(0, 0.4, -0.03), wood, Vector3(7, 0, 0))
	made.box(Vector3(0.4, 0.2, 0.025), Vector3(0, 0.46, 0.33), wood, Vector3(20, 0, 0))
	# His heavy chest, his canvas sack and hammock, and the harpoon he won't be parted from.
	made.rounded(Vector3(0.44, 0.3, 0.56), 0.01, Vector3(0, 0.59, -0.04), "#6e2a22 r0.8")
	made.rounded(Vector3(0.47, 0.04, 0.59), 0.01, Vector3(0, 0.755, -0.04), "#5b231c r0.8")
	for z: float in [-0.22, 0.14]:
		made.box(Vector3(0.475, 0.325, 0.02), Vector3(0, 0.6, z), "#8f7a55 r0.95")
	made.lathe([Vector2(0, -0.27), Vector2(0.09, -0.26), Vector2(0.125, -0.1), Vector2(0.12, 0.12), Vector2(0.06, 0.22), Vector2(0.08, 0.27), Vector2(0, 0.27)], Vector3(-0.05, 0.87, -0.05), "moby_canvas_loose", Vector3(90, 18, 0))
	made.tube([Vector3(0.19, 0.83, -0.85), Vector3(0.16, 0.86, 0.75)], 0.016, "#8a7458 r0.8")
	made.tube([Vector3(0.16, 0.86, 0.7), Vector3(0.147, 0.873, 1.02)], 0.007, "#26282a r0.6 m0.6")
	made.lathe([Vector2(0.012, 0), Vector2(0.03, 0.02), Vector2(0.024, 0.13), Vector2(0, 0.15)], Vector3(0.147, 0.873, 1.0), "#4a3524 r0.9", Vector3(90, 0, 0), 8) # Its sheath.
	return made.build()


func _tell(_player: Player) -> void:
	Captions.say(self, ["In Sag Harbor the owners of his ship lent him one of these, for his chest.",
		"Queequeg puts his chest upon it; lashes it fast; and then shoulders the barrow and marches up the wharf.",
		"“Why,” said I, “Queequeg, you might have known better than that, one would think. Didn’t the people laugh?”"][_told % 3])
	_told += 1


func _toggle(player: Player, how: String) -> void:
	if not mode.is_empty():
		set_down()
		return
	if how == "shoulder" and Hands.of(player).item != null:
		Captions.say(self, "You need both hands for the barrow.")
		return
	mode = how
	_by = player
	_push.prompt = "Set it down"
	_offer(false)
	for shape: CollisionShape3D in _shapes:
		shape.set_deferred(&"disabled", true)
	if how == "shoulder":
		sound("moby_town_heave", Vector3(0, 0.5, 0), -5.0)
		Captions.say(self, "You carry it on your back. Look up to set it down.")
	set_physics_process(true)


## What there is to use besides the handles. While the barrow moves they would only be in the way.
func _offer(now: bool) -> void:
	for thing: Interactable in [_lift, _story]:
		thing.enabled = now
		thing.collision_layer = Interactable.LAYER if now else 0


func set_down() -> void:
	if mode.is_empty():
		return
	var carried := mode == "shoulder"
	mode = ""
	set_physics_process(false)
	_squeak.stop()
	_push.prompt = "Push the barrow"
	_offer(true)
	_body.rotation = Vector3.ZERO
	if carried and is_instance_valid(_by): # In front, clear of the feet.
		var ahead := Vector3(-sin(_by.yaw), 0, -cos(_by.yaw))
		var from := _by.global_position + Vector3.UP * 0.5
		var room := AWAY + REACH
		var hit := _ray(from, ahead, room + 0.2)
		if hit < room + 0.2: # Behind, then.
			ahead = -ahead
			if _ray(from, ahead, room + 0.2) < room + 0.2:
				ahead = Vector3.ZERO
		if ahead == Vector3.ZERO:
			global_transform = (get_parent() as Node3D).global_transform * _home
		else:
			global_position = _by.global_position + ahead * AWAY
			rotation = Vector3(0, atan2(ahead.x, ahead.z), 0)
	if not _is_ashore(position):
		transform = _home
		Captions.say(self, "The barrow can't leave the wharf.")
	position.y = _storey
	sound("moby_town_thump", Vector3(0, 0.1, 0), -9.0, 1.2)
	_free_shapes()


## Solid again as soon as nobody stands in it.
func _free_shapes() -> void:
	var body := _by
	while mode.is_empty() and is_inside_tree() and is_instance_valid(body) and body.is_inside_tree():
		var near := to_local(body.global_position)
		if absf(near.x) > 0.62 or near.z < -0.66 or near.z > 0.98 or absf(near.y) > 1.5:
			break
		await get_tree().physics_frame
	if mode.is_empty():
		for shape: CollisionShape3D in _shapes:
			shape.set_deferred(&"disabled", false)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_by) or not _by.is_inside_tree():
		set_down()
		return
	var ahead := Vector3(-sin(_by.yaw), 0, -cos(_by.yaw))
	var was := global_position
	if mode == "shoulder":
		global_position = _by.global_position + Vector3.UP * 1.72 - ahead * 0.1
		rotation = Vector3(0, _by.yaw + PI, 0)
		_body.rotation = Vector3(deg_to_rad(8), 0, deg_to_rad(4))
		_push.position = Vector3(0, 0.3, 0.4)
	else:
		var free := _ray(_by.global_position + Vector3.UP * 0.35, ahead, AWAY + REACH) - REACH
		var to := _by.global_position + ahead * clampf(free, NEAR, AWAY)
		global_position = global_position.lerp(Vector3(to.x, _by.global_position.y, to.z), 1.0 - exp(-16.0 * delta))
		rotation = Vector3(0, lerp_angle(rotation.y, _by.yaw + PI, 1.0 - exp(-14.0 * delta)), 0)
		_body.rotation.x = deg_to_rad(5)
		var gone := (global_position - was).dot(ahead)
		_wheel.rotate_x(gone / 0.21)
		var rolling := absf(gone) > 0.004
		if rolling != _squeak.playing:
			if rolling:
				_squeak.play()
			else:
				_squeak.stop()
		_push.position = Vector3(0, 0.5, -0.62)
	if not _is_ashore(position) or absf(position.y - _storey) > 0.4 and mode == "push":
		_push.position = Vector3(0, 0.5, -0.62)
		set_down()
	elif mode == "shoulder" and absf(_by.global_position.y - (get_parent() as Node3D).to_global(Vector3(0, _storey, 0)).y) > 0.5:
		set_down()


func _ray(from: Vector3, way: Vector3, long: float) -> float:
	var query := PhysicsRayQueryParameters3D.create(from, from + way * long, 1, [_by.get_rid(), get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return long if hit.is_empty() else from.distance_to(hit.position as Vector3)


func _is_ashore(at: Vector3) -> bool:
	return SHORE.any(func(part_of: Rect2) -> bool: return part_of.has_point(Vector2(at.x, at.z)))


## A snowball on the chest.
func struck(at: Vector3, _speed: Vector3) -> void:
	sound("moby_town_board", to_local(at), -8.0, 0.8)
