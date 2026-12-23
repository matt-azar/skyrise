class_name Office80Throw
extends Node3D
## A paper ball in the air. It bounces off the room, and off or into the bin.

const BINS := &"office80_bins"
const STEP := 1.0 / 240.0

var speed := Vector3.ZERO
var from := Vector3.ZERO

var _ignored: Array[RID] = []
var _shape: MeshInstance3D
var _spin := Vector3.ZERO
var _age := 0.0
var _left_over := 0.0
var _bin: Office80Bin
var _in := false


func _init(start: Vector3, new_speed: Vector3, by: Player) -> void:
	position = start
	from = start
	speed = new_speed
	_ignored = [by.get_rid()]
	_spin = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))


func _ready() -> void:
	global_position = from
	_shape = MeshInstance3D.new()
	_shape.mesh = Office80PaperBall.mesh()
	_shape.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_shape)
	for node: Node in get_tree().get_nodes_in_group(BINS):
		var bin := node as Office80Bin
		_ignored.append(bin.get_rid())
		if _bin == null or bin.global_position.distance_to(from) < _bin.global_position.distance_to(from):
			_bin = bin


func _physics_process(delta: float) -> void:
	_age += delta
	_left_over += delta
	while _left_over >= STEP:
		_left_over -= STEP
		advance()
		if _in:
			_bin.score(self)
			set_physics_process(false)
			return
	_shape.rotation += _spin * delta
	if speed.length() < 0.12 and _age > 0.3 or _age > 8.0:
		_rest()


## One small step.
func advance() -> void:
	speed = Office80PaperBall.fall(speed, STEP)
	var next := global_position + speed * STEP
	var reach := speed.normalized() * Office80PaperBall.RADIUS
	var query := PhysicsRayQueryParameters3D.create(global_position, next + reach, 1, _ignored)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		_bounce(hit.normal, 0.32)
		next = (hit.position as Vector3) + (hit.normal as Vector3) * (Office80PaperBall.RADIUS + 0.001)
	global_position = next
	if _bin != null and _bin.is_inside_tree():
		_in = _bin.meet(self)


func _bounce(way: Vector3, spring: float) -> void:
	var into := speed.dot(way)
	if into >= 0.0:
		return
	if into < -0.5:
		Sounds.play(self, "office80_paper_hit", Vector3.ZERO, clampf(into * -3.0 - 22.0, -22.0, -6.0), randf_range(0.9, 1.1))
	speed -= way * into * (1.0 + spring)
	speed -= (speed - way * speed.dot(way)) * (0.35 if into < -0.4 else 0.05)
	_spin *= 0.6


## It missed. Leave it where it lies, to be picked up.
func _rest() -> void:
	set_physics_process(false)
	speed = Vector3.ZERO
	if _bin != null:
		_bin.miss(self)
	var handle := Interactable.new()
	handle.prompt = "Pick up the paper ball"
	add_child(handle)
	Blocks.add_shape(handle, "Shape", Vector3.ONE * 0.13, Vector3.ZERO)
	handle.used.connect(func(player: Player) -> void:
		Sounds.play(player.camera, "office80_paper_hit", Vector3(0, -0.2, -0.3), -14.0)
		Hands.of(player).take(Office80PaperBall.make())
		queue_free())
