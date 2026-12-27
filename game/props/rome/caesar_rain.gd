class_name RomeCaesarPool
extends Prop
## The pool in the atrium under the hole in the roof. It rains in as hard as `Rome.storm` says.

const DROPS := 150
const ROOF := 3.72

var rain := 0.7

var _water: ShaderMaterial
var _drops: ShaderMaterial
var _fall: MultiMeshInstance3D
var _spout: ShaderMaterial
var _spouts: MultiMeshInstance3D
var _light: OmniLight3D
var _noise: AudioStreamPlayer3D
var _tween: Tween
var _clock := 0.0


func _ready() -> void:
	_water = RomeCaesarHouse.painted("pool")
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(2.66, 2.66)
	sheet.material = _water
	part(sheet, Vector3(0, 0.27, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sky := PlaneMesh.new()
	sky.size = Vector2(2.7, 2.7)
	sky.flip_faces = true
	sky.material = Blocks.material("rome_sky")
	part(sky, Vector3(0, ROOF + 0.02, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops = RomeCaesarHouse.painted("rain")
	_drops.set_shader_parameter(&"drop", ROOF - 0.27)
	var streak := QuadMesh.new()
	streak.size = Vector2(1, 1)
	streak.center_offset = Vector3(0, 0.5, 0)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = streak
	many.instance_count = DROPS
	for i: int in DROPS:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	_fall = MultiMeshInstance3D.new()
	_fall.multimesh = many
	_fall.material_override = _drops
	_fall.position.y = 0.27
	_fall.custom_aabb = AABB(Vector3(-1.4, 0, -1.4), Vector3(2.8, 3.6, 2.8))
	add_child(_fall)
	_make_spouts()
	_light = lamp(Vector3(0, 3.0, 0), Color("a9bfe6"), 0.35, 5.0)
	_noise = loop("loop_rome_caesar_rain", Vector3(0, 0.5, 0), -8.0, 16.0)
	_noise.play()
	var rome := Rome.of(self)
	if rome != null:
		rome.weather_changed.connect(_show)
		rome.lightning.connect(_flash)
		_show(rome.storm)
	else:
		_show(rain)


## Water off the roof runs out of a bronze mouth at each corner of the opening.
func _make_spouts() -> void:
	_spout = RomeCaesarHouse.painted("spouts")
	_spout.set_shader_parameter(&"girth", 0.013)
	_spout.set_shader_parameter(&"glow", 0.12)
	var straw := CylinderMesh.new()
	straw.top_radius = 0.5
	straw.bottom_radius = 0.5
	straw.height = 1.0
	straw.radial_segments = 6
	straw.rings = 13
	straw.cap_top = false
	straw.cap_bottom = false
	var tool := SurfaceTool.new()
	tool.append_from(Shapes.loose(straw), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = tool.commit()
	many.instance_count = 4
	for i: int in 4:
		var out := Vector3(1 if i % 2 else -1, 0, 1 if i > 1 else -1)
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, out * 1.12 + Vector3.UP * 3.2))
		many.set_instance_custom_data(i, Color(-out.x * 0.42, 0.0, -out.z * 0.42, 0.775))
	_spouts = MultiMeshInstance3D.new()
	_spouts.multimesh = many
	_spouts.material_override = _spout
	_spouts.custom_aabb = AABB(Vector3(-1.4, 0, -1.4), Vector3(2.8, 3.6, 2.8))
	_spouts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_spouts)


func _show(storm: float) -> void:
	rain = clampf((storm - 0.12) / 0.88, 0.0, 1.0)
	_water.set_shader_parameter(&"rain", rain)
	_drops.set_shader_parameter(&"rain", rain)
	_fall.visible = rain > 0.01
	_spout.set_shader_parameter(&"girth", 0.005 + 0.013 * rain)
	_spouts.visible = rain > 0.08
	_noise.volume_db = lerpf(-24.0, -3.0, sqrt(rain))
	_noise.stream_paused = rain <= 0.01


func _process(delta: float) -> void:
	_clock += delta
	_spout.set_shader_parameter(&"clock", _clock)


func _flash(strength: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_lit, 0.0, strength, 0.12)
	_tween.tween_method(_lit, strength, 0.0, 0.9).set_trans(Tween.TRANS_QUAD)


func _lit(amount: float) -> void:
	_light.light_energy = 0.35 + 2.2 * amount
	_water.set_shader_parameter(&"flash", amount)
	_drops.set_shader_parameter(&"flash", amount * 0.6)
