class_name RestStopCans
extends Prop
## Five empty cans on the wall at the edge of the motel's roof, and a bucket of stones
## to throw at them. What goes over the wall drops into the dark.
##
## The origin is on the roof under the middle of the row, and the wall runs along X.

const KINDS: Array[String] = ["dusk", "marker", "aqua", "plain", "dusk"]
const PLACES: Array[float] = [-0.86, -0.4, 0.02, 0.47, 0.83]
const WALL := 0.462
const EDGE := -0.02 ## Beyond this, above the wall, a thing is over it.
const DOWN := 0.3
const NEAR := 16.0

@export var bucket := Vector3(-0.6, 0, 6.3)

## Which cans still stand.
var standing: Array[bool] = [true, true, true, true, true]

var _cans: Array[Hands.Dropped] = [null, null, null, null, null]
var _again: Interactable
var _is_set_up := false # The floor was complete, and the cans are out.


func _ready() -> void:
	remember()
	part(RestStopParts.mesh("bucket", "bucket"), bucket)
	var luck := RandomNumberGenerator.new()
	luck.seed = 73
	for i: int in 34:
		var turn := luck.randf() * TAU
		var stone := part(_stone(i % 5), bucket + Vector3(sin(turn), 0, cos(turn)) * 0.062 * sqrt(luck.randf()) + Vector3.UP * (0.125 + 0.014 * (i % 3)))
		stone.rotation = Vector3(luck.randf(), luck.randf(), luck.randf()) * TAU
	handle("Take a stone", Vector3(0.26, 0.26, 0.26), bucket + Vector3.UP * 0.13, _take)
	_again = handle("Set the cans up again", Vector3(2.1, 0.34, 0.3), Vector3(0, WALL + 0.1, 0.06), func(_player: Player) -> void:
		_clear()
		standing.fill(true)
		_set_up()
		sound("land_metal", Vector3(0, WALL, 0), -20.0, 1.3))
	set_physics_process(false)
	FloorManager.when_complete(_set_up)
	var guard := Timer.new()
	guard.wait_time = 0.5
	guard.timeout.connect(func() -> void:
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		set_physics_process(player != null and player.global_position.distance_to(global_position) < NEAR))
	add_child(guard)
	guard.start()


func capture() -> Dictionary:
	return {"standing": standing}


func restore(state: Dictionary) -> void:
	var kept: Array = state.get("standing", standing)
	for i: int in mini(kept.size(), standing.size()):
		standing[i] = bool(kept[i])
	if _is_set_up:
		_clear()
		_set_up()


func left() -> int:
	return standing.count(true)


func _clear() -> void:
	for i: int in _cans.size():
		if is_instance_valid(_cans[i]):
			_cans[i].queue_free()
		_cans[i] = null


## Puts every can that stands on the wall, as a loose thing that a stone can hit.
func _set_up() -> void:
	_is_set_up = true
	for i: int in KINDS.size():
		if not standing[i] or is_instance_valid(_cans[i]):
			continue
		var held := Held.new(&"reststop_empty_can", "Empty can", Vector3(0.066, 0.12, 0.066))
		Blocks.add_mesh(held, "Can", RestStopThings.whole(KINDS[i]), Vector3.ZERO)
		held.mass = 0.05
		held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.35, 0)), Vector3(0.19, -0.26, -0.42))
		var can := Hands.Dropped.new(held)
		get_parent().add_child(can)
		can.global_transform = global_transform * Transform3D(Basis(Vector3.UP, i * 1.9), Vector3(PLACES[i], WALL, 0.03))
		can.sleeping = true
		_cans[i] = can
	_again.enabled = left() < KINDS.size()
	_again.collision_layer = Interactable.LAYER if left() == 0 else 0


func _take(player: Player) -> void:
	var held := Held.new(&"reststop_stone", "Stone", Vector3(0.036, 0.03, 0.036))
	Blocks.add_mesh(held, "Stone", _stone(randi() % 5), Vector3.UP * 0.014)
	held.mass = 0.12
	held.pose = Transform3D(Basis.from_euler(Vector3(0.3, 0.5, 0)), Vector3(0.16, -0.17, -0.38))
	Hands.of(player).take(held)
	sound("land_stone", bucket + Vector3.UP * 0.14, -20.0, 1.4)


func _physics_process(delta: float) -> void:
	for i: int in _cans.size():
		if standing[i] and (not is_instance_valid(_cans[i]) or _cans[i].is_queued_for_deletion() or _is_down(_cans[i])):
			standing[i] = false
			_again.enabled = true
			_again.collision_layer = Interactable.LAYER if left() == 0 else 0
			fact("reststop_can")
	for node: Node in get_tree().get_nodes_in_group(Hands.Dropped.GROUP):
		var loose := node as Hands.Dropped
		if loose.sleeping:
			continue
		var next := to_local(loose.global_position + loose.linear_velocity * delta * 1.6)
		if next.z < EDGE - 0.02 and next.z > -1.0 and next.y > WALL + 0.05 and absf(next.x) < 6.0 and loose.linear_velocity.length() > 1.5:
			_over(loose)


func _is_down(can: Hands.Dropped) -> bool:
	return to_local(can.global_position).y < DOWN or can.global_basis.y.y < 0.4


## Over the wall. It lands on the ground behind the motel, out of sight.
func _over(loose: Hands.Dropped) -> void:
	var at := to_local(loose.global_position)
	loose.queue_free()
	get_tree().create_timer(0.95, false).timeout.connect(func() -> void:
		if is_inside_tree():
			sound("land_stone", Vector3(at.x, -3.4, -3.0), -17.0, 0.75))


## A stone of the roof's own gravel, about 3 cm across.
static func _stone(kind: int) -> Mesh:
	var color: String = ["#8d877c", "#6f6a63", "#a29a8a", "#7d7468", "#94908a"][kind]
	return Shapes.sphere(Vector3(0.036, 0.024 + 0.002 * kind, 0.031), Blocks.material(color + " r0.95"), 7)
