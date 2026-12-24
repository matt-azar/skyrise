class_name LiminalBalloon
extends Prop
## One red balloon that is on whichever liminal floor the player is on. It moves
## between resting places only while nobody looks, and can be taken along.

const ID := &"liminal_balloon"
const TIMES := "liminal_balloon:floors" # A fact: how many floors it has been met on.
const SKIN := 0.15 # Metres from its middle to the top.
const TETHER := 1.35 # From its middle to the end of the string.
const HIGHEST := 3.6 # Never out of reach under a tall ceiling.
const MOVE_SECONDS := 9.0
const FAR := 5.0 # It only leaves when the player is not close by.
const TIRED_AFTER := 24.0 # Floors until it is as small as it gets.

## Where it can rest, each as [x, z, storey]. It floats up to the ceiling there.
@export var spots: Array = []

var place := -1
var _balloon: Node3D
var _grip: Interactable


func _ready() -> void:
	var floors := FloorManager.containing(self)
	if floors != null and not floors.is_complete:
		await floors.changed
	# Physics has to know the ceiling before the balloon can rest against it.
	for i: int in 3:
		await get_tree().physics_frame
	if not is_inside_tree() or Hands.has(self, ID):
		return
	Facts.put(TIMES, int(Facts.value(TIMES, 0)) + 1)
	_balloon = pivot(Vector3.ZERO)
	draw(_balloon, 0.0)
	_grip = handle("Take the balloon", Vector3(0.3, TETHER + SKIN, 0.3), Vector3(0, (SKIN - TETHER) / 2.0, 0), _on_taken, _balloon)
	if not _move_to(int(Facts.value(TIMES, 1)) % maxi(spots.size(), 1)):
		drift()
	var timer := Timer.new()
	timer.wait_time = MOVE_SECONDS
	timer.autostart = true
	timer.timeout.connect(_on_timeout)
	add_child(timer)


func _process(_delta: float) -> void:
	if _balloon != null:
		var now := Time.get_ticks_msec() / 1000.0
		_balloon.rotation = Vector3(sin(now * 0.5) * 0.04, now * 0.05, cos(now * 0.37) * 0.04)


## Goes to another of its places. Returns false if none is free.
func drift() -> bool:
	for step: int in range(1, spots.size() + 1):
		var next := (place + step) % spots.size()
		if next != place and _move_to(next):
			return true
	return false


## Where it would float at one of its places, or infinity if something is in the way.
func rest(index: int) -> Vector3:
	var spot: Array = spots[index]
	var floors := FloorManager.containing(self)
	var level_floor := String(Building.stop_at(floors.base).floor)
	var foot := global_position + Vector3(spot[0], Building.lift(level_floor, int(spot[2])), spot[1])
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 1.5, foot + Vector3.UP * (HIGHEST + SKIN), 1))
	var top: Vector3 = hit.position if not hit.is_empty() else foot + Vector3.UP * (HIGHEST + SKIN)
	var at := top + Vector3.DOWN * (SKIN + 0.02)
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.13
	query.shape = ball
	query.collision_mask = 1
	query.transform.origin = at
	return at if at.y > foot.y + 1.9 and space.intersect_shape(query, 1).is_empty() else Vector3.INF


func is_seen(at: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	for point: Vector3 in [at, at + Vector3.DOWN * TETHER]:
		if camera.is_position_in_frustum(point):
			var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(camera.global_position, point, 1))
			if hit.is_empty():
				return true
	return false


## Adds the skin, knot, string and tag to a node. `lift` raises its middle.
static func draw(parent: Node3D, lift: float) -> void:
	var tired := clampf(float(Facts.value(TIMES, 0)) / TIRED_AFTER, 0.0, 1.0)
	var middle := Vector3.UP * lift
	var outline := PackedVector2Array([Vector2(0, -0.17), Vector2(0.014, -0.165), Vector2(0.007, -0.15), Vector2(0.035, -0.12),
			Vector2(0.078, -0.06), Vector2(0.108, 0.01), Vector2(0.112, 0.05), Vector2(0.095, 0.1), Vector2(0.06, 0.135), Vector2(0.025, 0.148), Vector2(0, 0.15)])
	var skin := Blocks.add_mesh(parent, "Skin", Shapes.lathe(outline, Blocks.material("#b3231f r0.18")), middle)
	skin.scale = Vector3.ONE * lerpf(1.0, 0.74, tired)
	var path := PackedVector3Array()
	for i: int in 9:
		var down := i / 8.0
		path.append(middle + Vector3(sin(down * 7.0) * 0.018 * down, lerpf(-0.13, -TETHER, down), cos(down * 5.0) * 0.012 * down))
	Blocks.add_mesh(parent, "String", Shapes.tube(path, 0.0018, Blocks.material("#e8e4dc r0.8")), Vector3.ZERO)
	Blocks.add_mesh(parent, "Tag", Blocks.box_mesh(Vector3(0.035, 0.055, 0.001), "#e6dcc0 r0.9"), path[8])
	Blocks.light_from_probes(parent)


static func make() -> Held:
	var held := Balloon.new(ID, "Balloon", Vector3(0.22, TETHER + SKIN, 0.22))
	held.verb = "Let go"
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.34, -1.25, -0.75))
	held.mass = 0.05
	draw(held, TETHER)
	held.on_use = func(player: Player) -> void: Hands.of(player).put_down()
	return held


func _move_to(index: int) -> bool:
	if spots.is_empty():
		return false
	var at := rest(index)
	if at == Vector3.INF:
		return false
	place = index
	_balloon.global_position = at
	return true


func _on_timeout() -> void:
	if _balloon == null:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var next := rest((place + 1) % spots.size())
	if player.global_position.distance_to(_balloon.global_position) > FAR and not is_seen(_balloon.global_position) \
			and next != Vector3.INF and not is_seen(next) and randf() < 0.4:
		drift()


func _on_taken(player: Player) -> void:
	_balloon.queue_free()
	_balloon = null
	Hands.of(player).take(make())
	Captions.say(self, "There is a tag on the string: If found, please hold.")
	fact("liminal_balloon")


## Let go of, it rises to the ceiling instead of falling.
class Balloon extends Held:
	func _enter_tree() -> void:
		var body := get_parent() as RigidBody3D
		if body != null:
			body.gravity_scale = -0.12
			body.linear_damp = 1.5
			body.linear_velocity = Vector3.ZERO
			body.axis_lock_angular_x = true
			body.axis_lock_angular_z = true
			_lower.call_deferred(body)

	## Starts with the string near the ground, so there is room above it.
	func _lower(body: RigidBody3D) -> void:
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		body.global_position.y = player.global_position.y + 0.3
