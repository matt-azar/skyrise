extends "res://game/props/mall/video/shop.gd"
## Hair on the salon floor, in a neat pile. Walk through it and it scatters.
## Look away for a moment and it has been swept up again. There is a broom, but
## it is where it always was.

const TUFTS := 150
const NEAT := 0.2

var scattered := false

var _hair: MultiMesh
var _neat: Array[Vector3] = []
var _now: Array[Vector3] = []
var _to: Array[Vector3] = []
var _turns: PackedFloat32Array = []
var _moving := 0.0
var _unseen := 0.0
var _times := 0


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	_hair = MultiMesh.new()
	_hair.transform_format = MultiMesh.TRANSFORM_3D
	_hair.use_colors = true
	var curl := PackedVector3Array()
	for i: int in 8:
		curl.append(Vector3(cos(i * 0.62) * 0.024, sin(i * 1.1) * 0.003, sin(i * 0.62) * 0.018))
	var strand := StandardMaterial3D.new()
	strand.vertex_color_use_as_albedo = true
	strand.vertex_color_is_srgb = true
	strand.roughness = 0.6
	_hair.mesh = Shapes.tube(curl, 0.0045, strand, 5)
	_hair.instance_count = TUFTS
	for i: int in TUFTS:
		var far := sqrt(random.randf()) * NEAT
		var way := random.randf() * TAU
		var tall := (1.0 - far / NEAT) * 0.085
		_neat.append(Vector3(cos(way) * far, 0.006 + tall * random.randf(), sin(way) * far))
		_turns.append(random.randf() * TAU)
		_hair.set_instance_color(i, Color(["5a3420", "2a1a18", "b87838", "e8c888", "a83820"][random.randi() % 5]))
	_now = _neat.duplicate()
	_to = _neat.duplicate()
	var node := MultiMeshInstance3D.new()
	node.multimesh = _hair
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	_place()


func _process(delta: float) -> void:
	var player := visitor()
	if player == null or not is_near(12.0):
		return
	var way := global_position - player.global_position
	var flat := Vector2(way.x, way.z)
	if not scattered and absf(way.y) < 0.5 and flat.length() < 0.42:
		_scatter(Vector2(player.velocity.x, player.velocity.z))
	if _moving > 0.0:
		_moving -= delta
		for i: int in TUFTS:
			_now[i] = _now[i].lerp(_to[i], 1.0 - exp(-7.0 * delta))
		_place()
	if not scattered:
		return
	var to_pile := (global_position - player.camera.global_position).normalized()
	var seen := (-player.camera.global_basis.z).dot(to_pile) > 0.35
	_unseen = 0.0 if seen else _unseen + delta
	if _unseen > 1.6:
		_sweep()


func _scatter(push: Vector2) -> void:
	scattered = true
	_unseen = 0.0
	_moving = 1.2
	sound("mall_v_hair", Vector3.ZERO, -12.0)
	for i: int in TUFTS:
		var way := randf() * TAU
		var far := randf_range(0.1, 0.75)
		_to[i] = Vector3(cos(way) * far + push.x * 0.12, 0.005, sin(way) * far + push.y * 0.12)


## Done at once, because nobody is looking.
func _sweep() -> void:
	scattered = false
	_moving = 0.0
	_times += 1
	_now = _neat.duplicate()
	_to = _neat.duplicate()
	_place()
	sound("mall_v_broom", Vector3.ZERO, -14.0)


func _place() -> void:
	for i: int in TUFTS:
		_hair.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _turns[i]) * Basis(Vector3.RIGHT, sin(_turns[i] * 3.0) * 0.5), _now[i]))
