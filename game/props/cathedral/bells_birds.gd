class_name CathedralBellsBirds
extends Prop
## Pigeons in the belfry, a jackdaw and what it has taken. Birds sit low until somebody
## comes near or a bell swings, fly up to the beams, and are back once nobody is looking.
## The origin is on the floor under the nest.

const MODEL := "res://art/models/cathedral_bells/birds.glb"
const NEAR := 2.3
const FLIGHT := 1.5
const NEST := 1.13
const FINDS: Array[String] = [
	"A chip of cobalt glass, from Sorrel's bench.", "Three peppermint wrappers, folded small.", "One lens from a pair of reading glasses. Quill is still looking.",
	"A brass button with an anchor.", "A small gilt letter that fell from a peal board. An O.",
]

@export var low: Array = [] ## [x, y, z, yaw] of each bird by day, the jackdaw first
@export var high: Array = [] ## Where each goes when it is startled

class Bird:
	var body: Node3D
	var wings: Array[Node3D] = []
	var is_up := false
	var time := -1.0
	var from: Vector3
	var to: Vector3


var _birds: Array[Bird] = []
var _wind: AudioStreamPlayer3D
var _found := 0
var _coo := 4.0


func _ready() -> void:
	var scene := (load(MODEL) as PackedScene).instantiate()
	var nest := part((scene.get_node(^"nest") as MeshInstance3D).mesh, Vector3(0, NEST, 0))
	nest.visibility_range_end = 25.0
	for i: int in low.size():
		var kind := "jackdaw" if i == 0 else "pigeon"
		var bird := Bird.new()
		bird.body = pivot(_at(low[i]))
		bird.body.rotation.y = deg_to_rad(float(low[i][3]))
		part((scene.get_node(NodePath(kind)) as MeshInstance3D).mesh, Vector3.ZERO, bird.body).visibility_range_end = 30.0
		for side: float in [-1.0, 1.0]:
			var wing := pivot(Vector3(side * 0.05, 0.135, 0.02), bird.body)
			part((scene.get_node(NodePath(kind + "_wing")) as MeshInstance3D).mesh, Vector3.ZERO, wing).visibility_range_end = 30.0
			bird.wings.append(wing)
		_birds.append(bird)
		_fold(bird)
	scene.free()
	ball(0.012, Vector3(0.03, NEST + 0.06, 0.02), "#a8843f r0.3 m0.9")
	box(Vector3(0.03, 0.006, 0.022), Vector3(-0.04, NEST + 0.055, 0.03), "#2a52c0 r0.1").rotation = Vector3(0.3, 0.7, 0.2)
	box(Vector3(0.028, 0.004, 0.02), Vector3(0.0, NEST + 0.056, -0.045), "#d8dde2 r0.25 m0.7").rotation = Vector3(-0.3, 0.2, 0.1)
	cylinder(0.02, 0.003, Vector3(-0.035, NEST + 0.057, -0.03), "#c9dbe0 r0.05")
	handle("Look in the nest", Vector3(0.44, 0.2, 0.44), Vector3(0, NEST + 0.08, 0), func(_player: Player) -> void:
		Captions.say(self, FINDS[_found % FINDS.size()])
		_found += 1)
	_wind = loop("loop_cathedral_bells_wind", Vector3(1.5, 2.6, 5.0), -13.0, 24.0)
	_wind.unit_size = 9.0
	var timer := Timer.new()
	timer.wait_time = 0.4
	timer.autostart = true
	timer.timeout.connect(_look_round)
	add_child(timer)
	set_process(false)


func _at(place: Array) -> Vector3:
	return Vector3(float(place[0]), float(place[1]), float(place[2]))


func _look_round() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := to_local(camera.global_position)
	var here := eye.y > 0.0 and eye.length() < 19.0 and absf(eye.x) < 9.0
	if here != _wind.playing:
		if here:
			_wind.play()
		else:
			_wind.stop()
	var ring := CathedralBellsRing.of(self)
	var loud := ring != null and ring.is_moving() and not ring.rows.is_empty()
	for i: int in _birds.size():
		var bird := _birds[i]
		if bird.time >= 0.0:
			continue
		if not bird.is_up and here and (loud or eye.distance_to(bird.body.position) < NEAR):
			startle(i)
		elif bird.is_up and not loud and (not here or eye.distance_to(_at(low[i])) > NEAR + 1.5) and not _is_seen(bird.body.position) and not _is_seen(_at(low[i])):
			bird.is_up = false
			bird.body.position = _at(low[i])
	if here and not loud:
		_coo -= 0.4
		if _coo <= 0.0:
			_coo = randf_range(7.0, 18.0)
			var which := randi_range(1, _birds.size() - 1)
			sound("cathedral_bells_coo", _birds[which].body.position, -14.0, randf_range(0.93, 1.07))


func _is_seen(at: Vector3) -> bool:
	var here := Cathedral.of(self)
	return here != null and here.is_watched(to_global(at))


## Sends a bird up to the beams.
func startle(i: int) -> void:
	var bird := _birds[i]
	bird.is_up = true
	bird.time = 0.0
	bird.from = bird.body.position
	bird.to = _at(high[i])
	sound("cathedral_bells_flap", bird.from, -7.0, 1.15 if i == 0 else randf_range(0.92, 1.05))
	if i == 0:
		sound("cathedral_bells_jackdaw", bird.from, -9.0, randf_range(0.95, 1.05))
	set_process(true)


func _process(delta: float) -> void:
	var busy := false
	for bird: Bird in _birds:
		if bird.time < 0.0:
			continue
		busy = true
		bird.time += delta / FLIGHT
		var share := smoothstep(0.0, 1.0, bird.time)
		var before := bird.body.position
		bird.body.position = bird.from.lerp(bird.to, share) + Vector3(0, sin(PI * share) * 0.25, 0)
		var way := bird.body.position - before
		if Vector2(way.x, way.z).length() > 0.002:
			bird.body.rotation.y = lerp_angle(bird.body.rotation.y, atan2(way.x, way.z), 0.25)
		var beat := sin(bird.time * FLIGHT * TAU * 7.5)
		for side: int in 2:
			var out := (side * 2 - 1) as float
			bird.wings[side].rotation = Vector3(0.1, 0, -out * (1.45 + 0.75 * beat))
		if bird.time >= 1.0:
			bird.time = -1.0
			bird.body.position = bird.to
			_fold(bird)
	if not busy:
		set_process(false)


func _fold(bird: Bird) -> void:
	bird.wings[0].rotation = Vector3(-0.02, 0.1, 0.16)
	bird.wings[1].rotation = Vector3(-0.02, -0.1, -0.16)
