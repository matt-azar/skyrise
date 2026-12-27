extends Prop
## A moving staircase between two storeys. The origin is the middle of its foot,
## and it climbs toward -Z. The red button stops it, and then it is stairs.

const RISE := 4.0
const RUN := 6.93
const LANDING := 1.27 # Level, from the head of the climb to the floor above.
const FOOT := 0.75 # Level, in front of the foot.
const WIDTH := 1.0
const SPEED := 0.75 # Meters a second along the steps.
const DEEP := 0.4
const EASE := 0.55 # Where the steps flatten out, either side of a bend.
const STEP := Vector3(WIDTH, 0.3, DEEP - 0.008)
const SEEN_FROM := 30.0
const SHADE := "#24262c r0.5 m0.6"

## Runs from the storey above to the one below.
@export var down := false

var running := true

var _belt: StaticBody3D
var _landing: StaticBody3D
var _steps: MultiMesh
var _travelled := 0.0
var _speed := 0.0
var _hum: AudioStreamPlayer3D
var _buttons: Array[Interactable] = []


func _ready() -> void:
	remember()
	_belt = StaticBody3D.new()
	_landing = StaticBody3D.new()
	_build_way()
	_build_sides()
	_steps = MultiMesh.new()
	_steps.transform_format = MultiMesh.TRANSFORM_3D
	_steps.mesh = _step_mesh()
	_steps.instance_count = ceili((FOOT + RUN + LANDING) / DEEP) + 1
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = _steps
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	shown.custom_aabb = AABB(Vector3(-0.5, -0.4, -RUN - LANDING), Vector3(1, RISE + 0.5, RUN + LANDING + FOOT + 0.4))
	add_child(shown)
	_hum = loop("loop_escalator", Vector3(0, 1.5, -RUN / 2), -20.0, 12.0)
	for at: Vector3 in [Vector3(0.62, 0.42, FOOT + 0.02), Vector3(0.62, RISE + 0.42, -RUN - LANDING - 0.42)]:
		var front := 1.0 if at.y < 1.0 else -1.0
		var knob := cylinder(0.03, 0.02, at, "#d02020 r0.3")
		knob.rotation.x = PI / 2.0
		_buttons.append(handle("", Vector3(0.16, 0.2, 0.12), at + Vector3(0, 0, front * 0.02), _pressed))
	_speed = 1.0
	_place_steps()
	_show()


func capture() -> Variant:
	return running


func restore(state: Variant) -> void:
	running = bool(state)
	_speed = 1.0 if running else 0.0
	_show()


func _pressed(_player: Player) -> void:
	running = not running
	sound("breaker", Vector3.UP, -6.0)
	_show()


func _show() -> void:
	for button: Interactable in _buttons:
		button.prompt = "Stop the escalator" if running else "Start the escalator"
	if running and not _hum.playing:
		_hum.play.call_deferred()


func _physics_process(delta: float) -> void:
	var wanted := 1.0 if running else 0.0
	if _speed == wanted and wanted == 0.0:
		return
	_speed = move_toward(_speed, wanted, delta / 0.8)
	_hum.volume_db = linear_to_db(maxf(_speed, 0.001)) - 20.0
	if _speed == 0.0:
		_hum.stop()
	var way := (-1.0 if down else 1.0) * SPEED * _speed
	_belt.constant_linear_velocity = global_basis * (Vector3(0, RISE, -RUN).normalized() * way)
	_landing.constant_linear_velocity = global_basis * (Vector3.FORWARD * way)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if _speed == 0.0 or camera == null or camera.global_position.distance_to(global_position) > SEEN_FROM:
		return
	_travelled = fposmod(_travelled + (-1.0 if down else 1.0) * SPEED * 0.87 * _speed * delta, DEEP)
	_place_steps()


func _place_steps() -> void:
	for i: int in _steps.instance_count:
		var along := i * DEEP + _travelled - FOOT # From the foot, positive uphill.
		var at := Vector3(0, _height(along + DEEP / 2.0) - STEP.y / 2.0, -along)
		_steps.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))


## How high the steps are, rounding off where the climb begins and ends.
static func _height(along: float) -> float:
	var slope := RISE / RUN
	if along < EASE:
		return slope * pow(maxf(along + EASE, 0.0), 2.0) / (4.0 * EASE)
	if along > RUN - EASE:
		return RISE - slope * pow(maxf(RUN + EASE - along, 0.0), 2.0) / (4.0 * EASE)
	return slope * along


func _step_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#3c4048 r0.45 m0.7"))
	var body := BoxMesh.new()
	body.size = Vector3(STEP.x, STEP.y - 0.012, STEP.z)
	tool.append_from(Shapes.loose(body), 0, Transform3D(Basis.IDENTITY, Vector3.DOWN * 0.006))
	var rib := BoxMesh.new()
	rib.size = Vector3(0.022, 0.014, STEP.z)
	for i: int in 24:
		tool.append_from(Shapes.loose(rib), 0, Transform3D(Basis.IDENTITY, Vector3((i - 11.5) * 0.0415, STEP.y / 2.0 - 0.007, 0)))
	var mesh := tool.commit()
	var edge := SurfaceTool.new()
	edge.begin(Mesh.PRIMITIVE_TRIANGLES)
	edge.set_material(Blocks.material("#e8b830 r0.5"))
	var line := BoxMesh.new()
	line.size = Vector3(STEP.x, 0.004, 0.022)
	for z: float in [-1.0, 1.0]:
		edge.append_from(Shapes.loose(line), 0, Transform3D(Basis.IDENTITY, Vector3(0, STEP.y / 2.0, z * (STEP.z / 2.0 - 0.012))))
	return edge.commit(mesh)


## What the player stands on: a ramp that carries them, and the level head.
func _build_way() -> void:
	for body: StaticBody3D in [_belt, _landing]:
		add_child(body)
	var slope := Vector3(0, RISE, -RUN)
	var turn := Basis(Vector3.RIGHT, atan2(RISE, RUN))
	_shape(_belt, Vector3(1.3, 0.2, slope.length()), slope / 2.0 - turn.y * 0.1, turn)
	_shape(_landing, Vector3(1.3, 0.2, LANDING), Vector3(0, RISE - 0.1, -RUN - LANDING / 2.0), Basis.IDENTITY)


func _build_sides() -> void:
	# One mesh for each material, since there are six of these in view at once.
	var tools: Dictionary[String, SurfaceTool] = {}
	var add := func(material: String, mesh: Mesh, at: Transform3D) -> void:
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(Blocks.material(material))
		tools[material].append_from(Shapes.loose(mesh), 0, at)
	var ends := PackedVector2Array([Vector2(FOOT, 0), Vector2(0, 0), Vector2(-RUN, RISE), Vector2(-RUN - LANDING - 0.4, RISE)])
	for side: float in [-1.0, 1.0]:
		var x := side * 0.62
		for i: int in 3:
			var from := ends[i]
			var to := ends[i + 1]
			var long := from.distance_to(to)
			var turn := Basis(Vector3.RIGHT, atan2(to.y - from.y, from.x - to.x))
			var middle := Vector3(x, (from.y + to.y) / 2.0, (from.x + to.x) / 2.0)
			for bar: Array in [["#ccd6de r0.3 m0.5", Vector3(0.2, 0.34, long + 0.06), 0.13], ["glass", Vector3(0.014, 0.6, long + 0.02), 0.6], ["#1a1a1e r0.6", Vector3(0.075, 0.05, long + 0.03), 0.93], ["#48d0f0 g1.8", Vector3(0.03, 0.02, long + 0.01), 0.885]]:
				var mesh := BoxMesh.new()
				mesh.size = bar[1]
				add.call(bar[0], mesh, Transform3D(turn, middle + Vector3.UP * float(bar[2])))
			_shape(self, Vector3(0.1, 1.0, long), middle + Vector3.UP * 0.47, turn)
		for end: Array in [[ends[0], 1.0], [ends[3], -1.0]]: # The handrail turns under.
			var foot := end[0] as Vector2
			var path := PackedVector3Array()
			for i: int in 9:
				var angle := PI / 2.0 - PI * i / 8.0
				path.append(Vector3(x, foot.y + 0.62 + sin(angle) * 0.31, foot.x + end[1] * cos(angle) * 0.31))
			add.call("#1a1a1e r0.6", Shapes.tube(path, 0.036, Blocks.material("#1a1a1e r0.6")), Transform3D.IDENTITY)
			var post := BoxMesh.new()
			post.size = Vector3(0.2, 0.55, 0.2)
			add.call("#ccd6de r0.3 m0.5", post, Transform3D(Basis.IDENTITY, Vector3(x, foot.y + 0.275, foot.x)))
	# The belly, down which the lower storey looks.
	var belly := PackedVector2Array([Vector2(0.25, 0), Vector2(-RUN, RISE), Vector2(-RUN - LANDING, RISE), Vector2(-RUN - LANDING, RISE - 0.55), Vector2(-RUN + 0.25, RISE - 0.7), Vector2(-0.75, 0)])
	var under := PackedVector2Array()
	for point: Vector2 in belly:
		under.append(Vector2(-point.x, point.y - 0.32 if point.y > 0.5 else point.y))
	under[0].y = -0.1
	add.call(SHADE, Shapes.prism(under, 1.3, Blocks.material(SHADE)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO))
	for z: float in [FOOT / 2.0 + 0.1, -RUN - LANDING - 0.2]: # The plates people step off onto.
		var plate := BoxMesh.new()
		plate.size = Vector3(1.04, 0.012, 0.55)
		add.call("steel", plate, Transform3D(Basis.IDENTITY, Vector3(0, 0.0 if z > 0.0 else RISE, z)))
	var whole := ArrayMesh.new()
	for material: String in tools:
		tools[material].commit(whole)
	var node := part(whole, Vector3.ZERO)
	node.visibility_range_end = 0.0


func _shape(body: StaticBody3D, size: Vector3, at: Vector3, turn: Basis) -> void:
	var node := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = size
	node.shape = form
	node.transform = Transform3D(turn, at)
	body.add_child(node)
