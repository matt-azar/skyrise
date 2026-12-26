class_name B18Shards
extends Prop
## Broken ice, piled up by the way. A piece can be thrown. It skips over the lake and slides on for a long way,
## and the ice sings from shore to shore wherever it is struck.

const MODEL := "res://art/models/finale_rock/b18_shards.glb"
const SPEED := 11.0
const DRAG := 0.75 ## How much slower it slides with each second, in meters a second.
const KEPT := 12 ## Thrown pieces that stay lying about.
const SOON := 0.12 ## Seconds between two notes of one piece.
const TITLE := "Piece of ice"

## A piece on its way.
class Flight:
	var piece: Node3D
	var speed: Vector3
	var spin := Vector3.ZERO
	var slides := false
	var hiss: AudioStreamPlayer3D
	var quiet := 0.0
	var time := 0.0

static var _shapes: Array[Mesh] = []

var struck := 0 ## How often the ice has been hit.

var _flights: Array[Flight] = []
var _lying: Array[Node3D] = []


func _ready() -> void:
	if _shapes.is_empty():
		var land := (load(MODEL) as PackedScene).instantiate()
		for i: int in 3:
			_shapes.append((land.find_child("part_%d" % i) as MeshInstance3D).mesh)
		land.free()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(name)
	for i: int in 13: # A low heap.
		var out := sqrt(i / 13.0) * 0.55
		var one := _piece(i % 3, dice.randf_range(1.3, 2.3))
		one.position = Vector3(cos(i * 2.4) * out, 0.03 + 0.10 * (1.0 - out / 0.55), sin(i * 2.4) * out)
		one.rotation = Vector3(dice.randf_range(-0.5, 0.5), dice.randf_range(0.0, TAU), dice.randf_range(-0.5, 0.5))
		add_child(one)
	handle("Pick up a piece of ice", Vector3(1.2, 0.5, 1.2), Vector3(0, 0.15, 0), _take)
	set_physics_process(false)


func _piece(which: int, size: float) -> MeshInstance3D:
	var one := MeshInstance3D.new()
	one.mesh = _shapes[which]
	one.material_override = B18Lake.freeze(B18Lake.paint("tear"))
	one.scale = Vector3.ONE * size
	return one


func _take(who: Player) -> void:
	if Hands.has(self, "ice_shard"):
		return
	var held := Held.new(&"ice_shard", TITLE, Vector3(0.14, 0.04, 0.14))
	held.verb = "Throw"
	held.own_throw = true
	held.mass = 0.5
	held.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.4, 0.15)), Vector3(0.19, -0.2, -0.45))
	var one := _piece(randi() % 3, 1.0)
	one.position.y = 0.02
	held.add_child(one)
	held.on_use = _throw
	sound("b18_grip_ice", Vector3.ZERO, -8.0, 1.2)
	Hands.of(who).take(held)


func _throw(who: Player) -> void:
	var held := Hands.of(who).give()
	add_child(held)
	var ahead := -who.camera.global_basis.z
	held.global_position = who.camera.global_position + ahead * 0.4 + Vector3.DOWN * 0.15
	var flight := Flight.new()
	flight.piece = held
	flight.speed = ahead * SPEED + Vector3.UP * 1.2 + who.velocity
	flight.spin = Vector3(0, 11, 0)
	_flights.append(flight)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	for flight: Flight in _flights.duplicate():
		_move(flight, delta)
		if flight.time > 25.0 or flight.piece.position.y < -30.0:
			_end(flight, false)
	if _flights.is_empty():
		set_physics_process(false)


func _move(flight: Flight, delta: float) -> void:
	flight.time += delta
	flight.quiet -= delta
	var from := flight.piece.global_position
	if flight.slides:
		var along := Vector3(flight.speed.x, 0, flight.speed.z)
		along = along.move_toward(Vector3.ZERO, DRAG * delta)
		flight.speed = Vector3(along.x, 0, along.z)
		flight.hiss.volume_db = linear_to_db(clampf(along.length() / SPEED, 0.001, 1.0)) - 6.0
		flight.hiss.pitch_scale = 0.75 + along.length() * 0.04
		if along.length() < 0.15:
			_end(flight, true)
			return
	else:
		flight.speed.y -= 9.8 * delta
	var to := from + flight.speed * delta
	var hit := _ray(from + Vector3.UP * 0.02, to)
	if not hit.is_empty():
		var normal := hit.normal as Vector3
		var hard := -flight.speed.dot(normal)
		var place := (hit.position as Vector3) + normal * 0.012
		if normal.y < 0.7: # A wall, or somebody.
			flight.speed = flight.speed.bounce(normal) * 0.35
			flight.piece.global_position = place
			_strike(flight, hard, false)
			if flight.slides:
				flight.speed.y = 0.0
			return
		if hard > 0.8:
			flight.speed = Vector3(flight.speed.x, hard * 0.42, flight.speed.z) * Vector3(0.93, 1, 0.93)
			_strike(flight, hard, true)
		else:
			_slide(flight)
		to = place
	elif flight.slides:
		var under := _ray(to + Vector3.UP * 0.15, to + Vector3.DOWN * 0.12)
		if under.is_empty(): # Over an edge.
			flight.slides = false
			_hush(flight)
		else:
			to.y = (under.position as Vector3).y + 0.012
	flight.piece.global_position = to
	# It comes to lie flat.
	var turned := flight.piece.rotation
	flight.piece.rotation = Vector3(lerp_angle(turned.x, 0.0, minf(1.0, delta * 6.0)), turned.y + flight.spin.y * delta, lerp_angle(turned.z, 0.0, minf(1.0, delta * 6.0)))
	flight.spin *= exp(-delta * (0.35 if flight.slides else 0.05))


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var who := get_tree().get_first_node_in_group(&"player") as Player
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1, [who.get_rid()]))


func _strike(flight: Flight, hard: float, on_ice: bool) -> void:
	if flight.quiet > 0.0:
		return
	flight.quiet = SOON
	var at := to_local(flight.piece.global_position)
	sound("finale_b12_ice", at, clampf(hard * 2.0 - 18.0, -18.0, -6.0), randf_range(1.1, 1.3))
	if not on_ice or absf(flight.piece.global_position.y - B18Lake.of(self).global_position.y) > 0.1:
		return
	struck += 1
	# The farther off, the longer the note takes to come through the ice, and the lower it falls.
	var far := get_viewport().get_camera_3d().global_position.distance_to(flight.piece.global_position)
	var speaker := loop("b18_sing_%d" % (0 if far < 9.0 else 1 if far < 22.0 else 2), at, clampf(hard * 2.5 - 13.0, -13.0, 0.0), 160.0)
	speaker.unit_size = 14.0
	speaker.pitch_scale = randf_range(0.92, 1.08)
	speaker.finished.connect(speaker.queue_free)
	speaker.play()


func _slide(flight: Flight) -> void:
	flight.speed.y = 0.0
	if flight.slides:
		return
	flight.slides = true
	flight.hiss = loop("loop_b18_slide", Vector3.ZERO, -40.0, 60.0, flight.piece)
	flight.hiss.unit_size = 5.0
	flight.hiss.play()


func _hush(flight: Flight) -> void:
	if flight.hiss != null:
		flight.hiss.queue_free()
		flight.hiss = null


func _end(flight: Flight, stays: bool) -> void:
	_flights.erase(flight)
	_hush(flight)
	if not stays:
		flight.piece.queue_free()
		return
	_lying.append(flight.piece)
	if _lying.size() > KEPT:
		(_lying.pop_front() as Node3D).queue_free()
