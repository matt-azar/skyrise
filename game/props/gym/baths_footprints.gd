extends Prop
## A line of wet footprints from the showers toward the stairs. They dry in some
## minutes, and stay dry. The path is in data/gym/baths.json, in the floor's own meters.

const STRIDE := 0.62
const DRY := 600.0
const TICK := 2.0
const MOP := 0.75

var clock := 0.0 ## Seconds since they were made.

var _spots: Array[Transform3D] = []
var _wiped: Dictionary[int, bool] = {}
var _prints: MultiMesh
var _look: ShaderMaterial
var _timer: Timer


func _ready() -> void:
	add_to_group(GymBaths.WET)
	remember()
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
		_prints.set_instance_custom_data(i, Color(0.0, 1.0 if i % 2 == 0 else 0.0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _prints
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	_timer = Timer.new()
	_timer.wait_time = TICK
	_timer.autostart = true
	_timer.timeout.connect(_tick)
	add_child(_timer)


func capture() -> Variant:
	return clock


func restore(state: Variant) -> void:
	clock = float(state)
	_look.set_shader_parameter("now", clock)


## True while there is a print at this step of the path.
func is_wet(i: int) -> bool:
	return clock < DRY and not _wiped.has(i)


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
			_spots.append(Transform3D(Basis(Vector3.UP, turn), Vector3(spot.x, 0.006, spot.y)))
			side = -side
			at += STRIDE
		left = at - along.length()


func _tick() -> void:
	clock += TICK
	_look.set_shader_parameter("now", clock)
	if clock >= DRY:
		_timer.stop()


## Somebody mopped here.
func mopped(at: Vector3) -> void:
	var here := to_local(at)
	for i: int in _spots.size():
		if _spots[i].origin.distance_to(here) < MOP:
			_wiped[i] = true
			_prints.set_instance_custom_data(i, Color(-DRY * 2.0, 0, 0))
