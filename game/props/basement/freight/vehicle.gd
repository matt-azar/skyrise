class_name FreightVehicle
extends Prop
## Something the player drives or pushes. It moves itself, asks the physics space
## where it fits, and keeps the player's body on a free spot beside it, so that
## getting off, saving and loading always leave them on open floor.
##
## It points to -Z and turns around its origin.

const EYE_LAG := 14.0
const LOOK := 0.0022
## Places no vehicle or pallet may stand: in front of the elevator and the stairs,
## and in the narrow space before aisle 12.
const KEEP_CLEAR: Array[Rect2] = [
	Rect2(-8, 1.3, 16, 2.6), Rect2(35.4, -30, 5.2, 4.2), Rect2(-41, -30, 6, 2.2), Rect2(-60, -30, 4, 16),
]

var speed := 0.0

var _station: PropStation
var _spots: Array[Vector3] = [] # Where to get off, best first.
var _turn := Vector2.ZERO # Where the driver looks.
var _good := Vector3.INF
var _shape := BoxShape3D.new()
var _person := CapsuleShape3D.new()


func _init() -> void:
	_person.radius = Player.RADIUS + 0.02
	_person.height = 1.7


## Sets up the place to use it from. `eye` is where the driver's eyes are.
func _seat_driver(prompt: String, hint: String, size: Vector3, at: Vector3, facing: float, eye: Vector3) -> void:
	_station = station(prompt, hint, size, at, eye, eye + Vector3(0, -0.12, -1))
	_station.rotation.y = facing
	_station.view.transform = _station.transform.affine_inverse() * Transform3D(Basis.IDENTITY, eye)
	_station.set_meta(&"eye", eye)
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_station.finished.connect(_on_finished)


func capture() -> Variant:
	return [position.x, position.z, rotation.y]


func restore(state: Variant) -> void:
	position = Vector3(state[0], position.y, state[1])
	rotation.y = state[2]


func is_driven() -> bool:
	return _station != null and _station.in_use()


## True if a box, given in this vehicle's space, touches nothing when the vehicle stands at `where`.
func _is_free(where: Transform3D, size: Vector3, middle: Vector3, ignored: Array[RID] = []) -> bool:
	return _touching(where, size, middle, ignored, 1).is_empty()


func _touching(where: Transform3D, size: Vector3, middle: Vector3, ignored: Array[RID] = [], most := 8) -> Array[Dictionary]:
	_shape.size = size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _shape
	query.collision_mask = 1
	query.transform = where * Transform3D(Basis.IDENTITY, middle)
	var skip := ignored.duplicate()
	skip.append(get_rid())
	if _station != null and _station.player != null:
		skip.append(_station.player.get_rid())
	query.exclude = skip
	return get_world_3d().direct_space_state.intersect_shape(query, most)


## False where a corner of the box would stand in the way of a stair or the elevator.
static func may_stand(where: Transform3D, size: Vector3, middle: Vector3) -> bool:
	for x: float in [-0.5, 0.0, 0.5]:
		for z: float in [-0.5, 0.0, 0.5]:
			var corner := where * (middle + Vector3(x * size.x, 0, z * size.z))
			for area: Rect2 in KEEP_CLEAR:
				if area.has_point(Vector2(corner.x, corner.z)):
					return false
	return true


func _on_began() -> void:
	_turn = Vector2.ZERO
	_good = _station.player.global_position
	_mounted()


func _on_finished() -> void:
	speed = 0.0
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and is_inside_tree() and not is_queued_for_deletion():
		player.place(_free_spot(player), global_rotation.y + _turn.x, 0.0)
	_dismounted.call_deferred() # Not while the floor is being taken apart.


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := (event as InputEventMouseMotion).screen_relative * LOOK * Settings.mouse_sensitivity
		_turn = Vector2(clampf(_turn.x - motion.x, -2.6, 2.6), clampf(_turn.y - motion.y, -1.2, 1.2))
	else:
		_key(event)


func _process(delta: float) -> void:
	if not is_driven():
		return
	delta = minf(delta, 0.1)
	var look := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
	_turn = Vector2(clampf(_turn.x + look.x * 2.0 * delta, -2.6, 2.6), clampf(_turn.y + look.y * 2.0 * delta, -1.2, 1.2))
	_drive(delta, _station.stick())
	var eye := Transform3D(Basis.from_euler(Vector3(_turn.y, _turn.x, 0)), _station.get_meta(&"eye"))
	_station.aim(global_transform * _lean() * eye)
	var player := _station.player
	if player != null:
		var spot := _free_spot(player)
		player.velocity = Vector3.ZERO
		player.carry(spot - player.global_position)


## The first open spot to stand on, or the last one that was.
func _free_spot(player: Player) -> Vector3:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _person
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	var space := get_world_3d().direct_space_state
	for spot: Vector3 in _spots:
		var at := global_transform * spot
		query.transform.origin = at + Vector3.UP * 0.95
		if not space.intersect_shape(query, 1).is_empty():
			continue
		var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 0.2, 1)
		var between := PhysicsRayQueryParameters3D.create(global_transform * Vector3(0, 1.0, spot.z * 0.5), at + Vector3.UP, 1, [get_rid(), player.get_rid()])
		if not space.intersect_ray(down).is_empty() and space.intersect_ray(between).is_empty():
			_good = at + Vector3.UP * 0.01
			return _good
	return _good


func _mounted() -> void:
	pass


func _dismounted() -> void:
	pass


func _key(_event: InputEvent) -> void:
	pass


func _drive(_delta: float, _stick: Vector2) -> void:
	pass


## How far the whole thing tips, for the eyes and the body.
func _lean() -> Transform3D:
	return Transform3D.IDENTITY
