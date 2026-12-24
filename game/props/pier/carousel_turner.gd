class_name PierCarouselTurner
extends Prop
## A ride that turns around its middle: it gathers speed, runs, and comes to rest
## where somebody can get on. Nothing is worked out while it stands still.

const SECONDS := 76.0

var angle := 0.0
var speed := 0.0 # Radians a second.
var top := 0.5
var gain := 0.07
var brake := 0.05
## It stops at one of these places: every `step` from `first`, in radians.
var step := TAU / 10.0
var first := 0.0
var left := 0.0 # Seconds until it slows down.
var parked := true

var _end := NAN
var _slowing := 0.0


static func model(path: String) -> Dictionary[String, Mesh]:
	var found: Dictionary[String, Mesh] = {}
	var scene := (load("res://art/models/pier_carousel/%s.glb" % path) as PackedScene).instantiate()
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		found[String(node.name)] = (node as MeshInstance3D).mesh
	scene.free()
	return found


static func dress(node: GeometryInstance3D, pictures := false) -> void:
	node.material_override = load("res://art/materials/pier_carousel_%s.tres" % ("pictures" if pictures else "paint")) as Material
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # Lamps here cast none, so it would only cost time.
	node.lod_bias = 0.7


func painted(mesh: Mesh, parent: Node3D, pictures := false) -> MeshInstance3D:
	var made := part(mesh, Vector3.ZERO, parent)
	dress(made, pictures)
	return made


## The same thing many times, drawn at once.
func many(mesh: Mesh, count: int, parent: Node3D) -> MultiMesh:
	var made := MultiMeshInstance3D.new()
	made.multimesh = MultiMesh.new()
	made.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	made.multimesh.mesh = mesh
	made.multimesh.instance_count = count
	made.custom_aabb = AABB(Vector3(-6, -6, -6), Vector3(12, 16, 12))
	dress(made)
	parent.add_child(made)
	return made.multimesh


## Starts it, or keeps it running for another full ride.
func set_off() -> void:
	left = SECONDS
	_end = NAN
	if parked:
		parked = false
		set_process(true)
		_departed()


func wind_down() -> void:
	left = 0.0


## 0 at rest and 1 at full speed.
func power() -> float:
	return speed / top


func _departed() -> void:
	pass


func _arrived() -> void:
	pass


func _pose(_delta: float) -> void:
	pass


func _process(delta: float) -> void:
	if parked:
		set_process(false)
		return
	delta = minf(delta, 0.1)
	left = maxf(left - delta, 0.0)
	if left > 0.0:
		speed = move_toward(speed, top, gain * delta)
	else:
		if is_nan(_end):
			var least := angle + speed * speed / (2.0 * brake)
			_end = first + ceilf((least - first) / step) * step
			_slowing = speed * speed / (2.0 * maxf(_end - angle, 0.001))
		speed = clampf(sqrt(2.0 * _slowing * maxf(_end - angle, 0.0)), 0.03, top)
	angle += speed * delta
	if not is_nan(_end) and angle >= _end:
		angle = wrapf(_end, 0.0, TAU)
		_end = NAN
		speed = 0.0
		parked = true
	_pose(delta)
	if parked:
		_arrived()
