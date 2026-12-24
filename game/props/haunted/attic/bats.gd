class_name HauntedBats
extends HauntedAtticProp
## Bats asleep along the beams. A bell sends them out by the broken pane, and
## they come back when nobody is looking.

const COUNT := 26
const FLIGHT := 4.5
const AWAY := 45.0

@export var out_at: Array = [8.0, 2.2, 5.8] ## The way out, from here.
@export var beams: Array = [[-4.0, -1.6], [-1.0, 0.4], [2.0, -1.4], [5.0, 0.2]] ## x and z along the beams.

enum State { ASLEEP, FLYING, AWAY_NOW }

var state := State.ASLEEP

var _asleep: MultiMeshInstance3D
var _wings: MultiMesh
var _node: MultiMeshInstance3D
var _homes: Array[Vector3] = []
var _clock := 0.0


func _ready() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 31
	for i: int in COUNT:
		var beam: Array = beams[i % beams.size()]
		_homes.append(Vector3(float(beam[0]) + dice.randf_range(-0.05, 0.05), -0.02, float(beam[1]) + dice.randf_range(-0.9, 0.9)))
	var body := HauntedShapes.lathe(PackedVector2Array([Vector2(0, -0.17), Vector2(0.014, -0.16), Vector2(0.022, -0.13), Vector2(0.034, -0.1), Vector2(0.036, -0.05), Vector2(0.02, -0.01), Vector2(0.006, 0.0)]), Blocks.material("#1a1512 r0.95"), 9)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = body
	many.instance_count = COUNT
	for i: int in COUNT:
		many.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(dice.randf_range(-0.15, 0.15), dice.randf() * TAU, 0)).scaled(Vector3(1.0, dice.randf_range(0.8, 1.15), 0.8)), _homes[i]))
	_asleep = MultiMeshInstance3D.new()
	_asleep.multimesh = many
	add_child(_asleep)
	var material := ShaderMaterial.new()
	material.shader = load("res://game/props/haunted/attic/flutter.gdshader") as Shader
	material.set_shader_parameter(&"has_picture", false)
	material.set_shader_parameter(&"tint", Color("17120f"))
	material.set_shader_parameter(&"beat", 34.0)
	material.set_shader_parameter(&"glow", 0.0)
	_wings = MultiMesh.new()
	_wings.transform_format = MultiMesh.TRANSFORM_3D
	_wings.use_custom_data = true
	_wings.mesh = _bat(material)
	_wings.instance_count = COUNT
	for i: int in COUNT:
		_wings.set_instance_custom_data(i, Color(i / float(COUNT), 1.0, 0))
		_wings.set_instance_transform(i, Transform3D(Basis.IDENTITY, _homes[i]))
	_node = MultiMeshInstance3D.new()
	_node.multimesh = _wings
	_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_node.custom_aabb = AABB(Vector3(-14, -4, -7), Vector3(28, 6, 16))
	_node.hide()
	add_child(_node)
	set_process(false)
	if house() != null:
		house().news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"toll" or what == &"strike" or what == &"lightning":
				wake())


## Flat wings with a scalloped edge, in x and z.
func _bat(material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	tool.set_normal(Vector3.UP)
	for side: float in [-1.0, 1.0]:
		var edge: Array[Vector2] = [Vector2(0, -0.05), Vector2(0.06, -0.06), Vector2(0.12, -0.07), Vector2(0.22, -0.01), Vector2(0.16, 0.0), Vector2(0.15, 0.055), Vector2(0.1, 0.025), Vector2(0.07, 0.075), Vector2(0.035, 0.03), Vector2(0, 0.085)]
		for i: int in range(1, edge.size() - 1):
			for point: Vector2 in [Vector2(0, 0.0), edge[i], edge[i + 1]] as Array[Vector2]:
				tool.add_vertex(Vector3(point.x * side, 0, point.y))
		tool.add_vertex(Vector3.ZERO)
		tool.add_vertex(Vector3(0, 0, -0.05))
		tool.add_vertex(Vector3(0.06 * side, 0, -0.06))
	return tool.commit()


func wake() -> void:
	if state != State.ASLEEP:
		return
	state = State.FLYING
	_clock = 0.0
	_asleep.hide()
	_node.show()
	sound("haunted_attic_bats", Vector3(0, -0.4, 0), -2.0)
	set_process(true)


func _process(delta: float) -> void:
	_clock += delta
	if state == State.AWAY_NOW:
		if _clock > AWAY and (house() == null or not house().is_watched(to_global(_homes[0])) and not house().is_watched(to_global(_homes[2]))):
			state = State.ASLEEP
			_asleep.show()
			set_process(false)
		return
	var door := Vector3(out_at[0], out_at[1], out_at[2])
	for i: int in COUNT:
		var own := i * 1.7
		var t := clampf((_clock - (i % 7) * 0.12) / FLIGHT, 0.0, 1.0)
		var turn := own + _clock * (3.2 + 0.1 * (i % 5))
		var circle := Vector3(cos(turn) * (2.6 + 0.2 * (i % 6)), -0.75 - 0.35 * sin(_clock * 2.0 + own), sin(turn) * 1.5)
		var at := _homes[i].lerp(circle, smoothstep(0.0, 0.25, t)).lerp(door + Vector3(sin(own) * 0.2, cos(own) * 0.3, (t - 0.8) * 3.0), smoothstep(0.55, 0.95, t))
		var before := _wings.get_instance_transform(i).origin
		var way := at - before
		var basis_now := Basis.from_euler(Vector3(0, atan2(-way.x, -way.z), sin(turn) * 0.4)) if way.length() > 0.001 else Basis.IDENTITY
		_wings.set_instance_transform(i, Transform3D(basis_now.scaled(Vector3.ONE * (1.0 if t < 0.999 else 0.001)), at))
	if _clock > FLIGHT + 1.0:
		state = State.AWAY_NOW
		_clock = 0.0
		_node.hide()
