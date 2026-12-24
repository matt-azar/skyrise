extends Prop
## Wet footprints from the showers toward the stairs. They are made one at a time
## at a walking pace, but only where nobody is looking, and they dry in a minute.
## The path is in data/gym/baths.json, in the floor's own meters.

const STRIDE := 0.62
const STEP_SECONDS := 0.55
const DRY := 75.0
const WAIT := Vector2(70.0, 160.0) # Between one walk and the next.
const PATIENCE := 25.0 # Seen for this long, the walk ends where it is.
const MOP := 0.75

@export var first_wait := 12.0

var walking := false
var made := 0 ## Footprints in this walk.

var _spots: Array[Transform3D] = []
var _prints: MultiMesh
var _look: ShaderMaterial
var _clock := 0.0
var _next := 0.0
var _stopped := 0.0
var _watch: Timer


func _ready() -> void:
	add_to_group(GymBaths.WET)
	_plan()
	_look = GymBaths.shader("prints", {"foot": GymBaths.picture("foot"), "dry": DRY})
	var quad := QuadMesh.new()
	quad.size = Vector2(0.115, 0.245)
	quad.orientation = PlaneMesh.FACE_Y
	quad.material = _look
	_prints = MultiMesh.new()
	_prints.transform_format = MultiMesh.TRANSFORM_3D
	_prints.use_custom_data = true
	_prints.mesh = quad
	_prints.instance_count = _spots.size()
	for i: int in _spots.size():
		_prints.set_instance_transform(i, _spots[i])
		_prints.set_instance_custom_data(i, Color(-1000.0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _prints
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	_next = first_wait
	_watch = Timer.new()
	_watch.wait_time = STEP_SECONDS
	_watch.timeout.connect(_tick)
	add_child(_watch)
	_watch.start()


func _plan() -> void:
	var path: Array[Vector2] = []
	for point: Array in GymBaths.data().footprints:
		path.append(Vector2(point[0], point[1]))
	var side := 1.0
	var left := 0.0
	for i: int in path.size() - 1:
		var along := path[i + 1] - path[i]
		var way := along.normalized()
		var at := left
		while at < along.length():
			var spot := path[i] + way * at + Vector2(-way.y, way.x) * side * 0.09
			var turn := atan2(-way.x, -way.y) + side * -0.08
			_spots.append(Transform3D(Basis(Vector3.UP, turn), Vector3(spot.x, 0.004, spot.y)))
			side = -side
			at += STRIDE
		left = at - along.length()


func _tick() -> void:
	_clock += STEP_SECONDS
	_look.set_shader_parameter("now", _clock)
	if not walking:
		if _clock < _next:
			return
		walking = true
		made = 0
		_stopped = 0.0
	if GymBaths.is_seen(self, to_global(_spots[made].origin)) or _is_near(_spots[made].origin):
		_stopped += STEP_SECONDS
		if _stopped > PATIENCE:
			_end()
		return
	_stopped = 0.0
	_prints.set_instance_custom_data(made, Color(_clock, 1.0 if made % 2 == 0 else 0.0, 0))
	made += 1
	if made >= _spots.size():
		_end()


func _end() -> void:
	walking = false
	_next = _clock + randf_range(WAIT.x, WAIT.y)


func _is_near(at: Vector3) -> bool:
	return to_local(GymBaths.player_of(self).global_position).distance_to(at) < 1.6


## Somebody mopped here.
func mopped(at: Vector3) -> void:
	var here := to_local(at)
	for i: int in _spots.size():
		if _spots[i].origin.distance_to(here) < MOP:
			_prints.set_instance_custom_data(i, Color(-1000.0, 0, 0))
