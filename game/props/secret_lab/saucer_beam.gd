class_name LabSaucerBeam
extends Node3D
## The light under the craft: a lamp that really lights the streets, a column of it to
## see, and the small things it finds and lifts: papers, hats, umbrellas, leaves, water.

const REACH := 150.0 ## How far down it still finds anything.
const SPREAD := 0.13 ## How much wider it gets with each meter.
const COUNT := 34
const MOST: Dictionary[StringName, Array] = { ## How many of each kind, by the ground.
	&"street": [20, 7, 5, 0],
	&"roof": [18, 3, 2, 0],
	&"park": [30, 2, 1, 0],
	&"water": [0, 0, 0, 30],
}

var on := false
var strength := 0.0
var foot := Vector3.ZERO ## Where it meets the ground.
var held := 0 ## How many things are off the ground, for tests.

var _lamp := SpotLight3D.new()
var _column: MeshInstance3D
var _look := ShaderMaterial.new()
var _kinds: Array[MultiMesh] = []
var _at := PackedVector3Array()
var _spin := PackedVector3Array()
var _kind := PackedInt32Array()
var _ground := &"street"
var _since := 0.0


func _ready() -> void:
	name = "Beam"
	_lamp.light_color = Color(0.80, 0.74, 1.0)
	_lamp.spot_range = REACH * 1.25
	_lamp.spot_angle = 13.0
	_lamp.spot_attenuation = 0.35
	_lamp.spot_angle_attenuation = 0.5
	_lamp.light_cull_mask = City.OUTDOORS
	_lamp.light_specular = 0.3
	_lamp.light_bake_mode = Light3D.BAKE_DISABLED
	_lamp.rotation.x = -PI / 2.0
	_lamp.visible = false
	add_child(_lamp)
	_look.shader = load("res://game/props/secret_lab/saucer_beam.gdshader")
	var cone := CylinderMesh.new()
	cone.top_radius = 0.5
	cone.bottom_radius = 0.5
	cone.height = 1.0
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 40
	cone.rings = 1
	cone.material = _look
	_column = MeshInstance3D.new()
	_column.mesh = cone
	_column.layers = City.OUTDOORS
	_column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_column.custom_aabb = AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
	_column.visible = false
	add_child(_column)
	var paper := QuadMesh.new()
	paper.size = Vector2(0.42, 0.58)
	var hat := Shapes.lathe(PackedVector2Array([Vector2(0.30, 0.0), Vector2(0.31, 0.012), Vector2(0.17, 0.03), Vector2(0.155, 0.15), Vector2(0.11, 0.18), Vector2(0.0, 0.165)]), null, 14)
	var umbrella := Shapes.lathe(PackedVector2Array([Vector2(0.012, -0.75), Vector2(0.012, 0.18), Vector2(0.62, 0.0), Vector2(0.50, 0.17), Vector2(0.28, 0.30), Vector2(0.0, 0.36)]), null, 8)
	var drop := SphereMesh.new()
	drop.radius = 0.22
	drop.height = 0.44
	drop.radial_segments = 10
	drop.rings = 5
	var looks: Array[Color] = [Color(0.85, 0.83, 0.76), Color(0.30, 0.24, 0.19), Color(0.10, 0.10, 0.13), Color(0.45, 0.55, 0.70)]
	var meshes: Array[Mesh] = [paper, hat, umbrella, drop]
	for i: int in 4:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = looks[i]
		paint.roughness = 0.12 if i == 3 else 0.8
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.vertex_color_use_as_albedo = true
		paint.emission_enabled = true
		paint.emission = looks[i] * 0.35
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.mesh = meshes[i]
		many.instance_count = COUNT
		many.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = paint
		node.layers = City.OUTDOORS
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-3000, -10, -4000), Vector3(6500, 700, 7000))
		add_child(node)
		_kinds.append(many)
	for i: int in COUNT:
		_at.append(Vector3(0, -100, 0))
		_spin.append(Vector3(randf() * TAU, randf() * TAU, randf_range(0.4, 1.0)))
		_kind.append(-1)


func quiet() -> void:
	on = false
	strength = 0.0
	held = 0
	_lamp.visible = false
	_column.visible = false
	for i: int in COUNT:
		_kind[i] = -1
	for many: MultiMesh in _kinds:
		many.visible_instance_count = 0


## `from` is the underside of the craft.
func tick(delta: float, from: Vector3, map: LabSaucerMap) -> void:
	_since += delta
	strength = move_toward(strength, 1.0 if on else 0.0, delta * 2.2)
	var shown := strength > 0.0
	foot = Vector3(from.x, map.height_at(from.x, from.z), from.z)
	var long := maxf(from.y - foot.y, 1.0)
	_lamp.visible = shown
	_column.visible = shown
	if shown:
		_lamp.global_position = from
		_lamp.light_energy = 26.0 * strength * (1.0 + 0.04 * sin(_since * 31.0))
		_column.global_position = from - Vector3(0, long / 2.0, 0)
		_column.scale = Vector3(1, long, 1)
		_look.set_shader_parameter(&"long", long)
		_look.set_shader_parameter(&"spread", SPREAD)
		_look.set_shader_parameter(&"strength", strength * clampf(1.4 - long / 400.0, 0.25, 1.0))
		_ground = map.ground_at(from.x, from.z)
	var lifting := on and long < REACH
	if lifting or held > 0:
		_move_things(delta, from, long, lifting)


func _move_things(delta: float, from: Vector3, long: float, lifting: bool) -> void:
	var wide := 0.8 + long * SPREAD
	var counts: Array[int] = [0, 0, 0, 0]
	held = 0
	for i: int in COUNT:
		var at := _at[i]
		var beside := Vector2(at.x - from.x, at.z - from.z)
		if _kind[i] < 0 or (at.y <= foot.y + 0.05 and beside.length() > wide):
			_kind[i] = _new_kind(i) if lifting else -1
			if _kind[i] < 0:
				continue
			var out := Vector2.from_angle(randf() * TAU) * wide * sqrt(randf()) * 0.95
			at = Vector3(from.x + out.x, foot.y + 0.02, from.z + out.y)
			beside = out
		if lifting and beside.length() < wide * 1.15:
			# Up and round, slower near the craft, where it all hangs about.
			var gap := from.y - 2.6 - _spin[i].z * 2.0 - at.y
			at.y += clampf(gap * 0.8, -2.0, 2.0 + 4.5 * _spin[i].z) * delta
			var turned := beside.rotated(delta * 0.9 * _spin[i].z)
			var goal := lerpf(wide * 0.8, 1.6, clampf((at.y - foot.y) / long, 0.0, 1.0)) * (0.4 + 0.6 * _spin[i].z)
			turned = turned.normalized() * lerpf(turned.length(), goal, 1.0 - exp(-0.8 * delta))
			at.x = from.x + turned.x
			at.z = from.z + turned.y
		else: # Down again, no harm done.
			var ground := foot.y
			at.y = maxf(at.y - (2.2 if _kind[i] == 0 else 5.5) * delta, ground)
			at.x += sin(_since * 2.1 + i) * 0.9 * delta
			at.z += cos(_since * 1.7 + i) * 0.9 * delta
			if at.y <= ground and not on:
				_kind[i] = -1
				continue
		_at[i] = at
		var kind := _kind[i]
		if at.y > foot.y + 0.1:
			held += 1
		var tilt := Basis.from_euler(Vector3(_spin[i].x + _since * _spin[i].z, _spin[i].y + _since * 0.7, 0) if kind == 0 else Vector3(0.35 * sin(_since + i), _spin[i].y + _since * 0.8 * _spin[i].z, 0.3 * cos(_since * 0.9 + i)))
		_kinds[kind].set_instance_transform(counts[kind], Transform3D(tilt, at))
		_kinds[kind].set_instance_color(counts[kind], _color(i, kind))
		counts[kind] += 1
	for kind: int in 4:
		_kinds[kind].visible_instance_count = counts[kind]


func _new_kind(i: int) -> int:
	var most: Array = MOST[_ground]
	var place := i
	for kind: int in 4:
		if place < int(most[kind]):
			return kind
		place -= int(most[kind])
	return -1


func _color(i: int, kind: int) -> Color:
	if _ground == &"park" and kind == 0:
		return Color(0.42, 0.38, 0.14).lerp(Color(0.30, 0.40, 0.14), fmod(i * 0.37, 1.0))
	if kind == 2 and i % 3 == 0:
		return Color(6.0, 1.2, 1.0)
	return Color.WHITE
