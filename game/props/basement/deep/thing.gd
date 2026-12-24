class_name DeepThing
extends Prop
## Something large and pale at the bottom of the cistern. It goes round once in a
## while when someone is near, and when the bell under the water rings. It never
## comes up, and nothing here says what it is. The origin is the island's middle.

const LAPS := 46.0
const EVERY := 95.0

var passing := 0.0 # Seconds left of a pass, or 0.

var _body: Node3D
var _paint: ShaderMaterial
var _next := 24.0
var _shown := 0.0


func _ready() -> void:
	_body = pivot(Vector3.ZERO)
	_paint = pale()
	build(self, _body, _paint)
	_body.visible = false


static func pale() -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/basement/deep/pale.gdshader") as Shader
	return made


## A long body that swims toward -Z, 7 m from end to end.
static func build(prop: Prop, parent: Node3D, paint: ShaderMaterial) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	var rings := 40
	var around := 16
	for i: int in rings:
		for j: int in around:
			var corners: Array[Vector3] = [_skin(i, j, rings, around), _skin(i + 1, j, rings, around), _skin(i + 1, j + 1, rings, around), _skin(i, j + 1, rings, around)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				tool.set_uv(Vector2(float(i + (1 if k in [1, 2] else 0)) / rings, float(j + (1 if k in [2, 3] else 0)) / around))
				tool.add_vertex(corners[k])
	tool.generate_normals()
	var node := prop.part(tool.commit(), Vector3.ZERO, parent)
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 2.0


static func _skin(i: int, j: int, rings: int, around: int) -> Vector3:
	var along := float(i) / rings
	var turn := TAU * j / around
	var thick := 0.72 * pow(sin(PI * pow(along, 0.55)), 0.8) * (1.0 - 0.35 * along)
	var wide := thick * (1.25 + 0.9 * exp(-pow((along - 0.42) * 9.0, 2.0)) * absf(cos(turn))) # Something like limbs.
	return Vector3(cos(turn) * wide, sin(turn) * thick * 0.62, -3.5 + 7.0 * along)


## Sends it round now.
func pass_by() -> void:
	if passing <= 0.0:
		passing = LAPS


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var near := player.global_position.distance_squared_to(global_position) < 900.0
	if passing <= 0.0:
		if near:
			_next -= delta
			if _next < 0.0:
				_next = EVERY + randf() * 40.0
				pass_by()
		return
	passing = maxf(passing - delta, 0.0)
	var part := 1.0 - passing / LAPS
	_shown = smoothstep(0.0, 0.1, part) * smoothstep(1.0, 0.9, part)
	_body.visible = passing > 0.0
	_paint.set_shader_parameter(&"shown", _shown)
	var turn := part * TAU * 0.92 + 2.2
	_body.position = Vector3(cos(turn) * 10.4, -5.0 + sin(part * PI) * 1.7 + sin(turn * 3.0) * 0.2, sin(turn) * 9.4)
	var ahead := Vector3(-sin(turn) * 10.4, 0, cos(turn) * 9.4)
	_body.rotation = Vector3(0, atan2(-ahead.x, -ahead.z), sin(turn * 2.0) * 0.15)
