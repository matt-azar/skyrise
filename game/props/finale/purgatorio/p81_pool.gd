class_name P81Pool
extends Prop
## The pools on 81. In the largest, the people beside it are mirrored, and there their eyes are open.

const WATER := preload("res://game/props/finale/purgatorio/p81_water.gdshader")
const MIRROR := preload("res://game/props/finale/purgatorio/p81_mirror.gdshader")
const ROCK := preload("res://art/textures/deep_rock/color.jpg")
const NEARER := 0.9 # So that whole faces show in the water, and not only the tops of hoods.
const REACH := 4.6 # Along the wall, on both sides of the middle.

var _water := ShaderMaterial.new()
var _mirror := ShaderMaterial.new()


func _ready() -> void:
	add_to_group(&"p81_sunlit")
	var plan := Building.read_json(P81Trust.PLAN)
	var heavens := PurgatorioHeavens.of(self)
	_water.shader = WATER
	_water.set_shader_parameter(&"clouds", PurgatorioHeavens.CLOUDS)
	_water.set_shader_parameter(&"moon_face", PurgatorioHeavens.MOON)
	_water.set_shader_parameter(&"waves", PurgatorioHeavens.WAVES)
	_water.set_shader_parameter(&"rock_color", ROCK)
	_mirror.shader = MIRROR
	_mirror.set_shader_parameter(&"rock_color", ROCK)
	_mirror.set_shader_parameter(&"bright", FinaleGround.of(self).look.models[0].bright)
	for value: String in heavens.values:
		_water.set_shader_parameter(value, heavens.values[value])
	var first := true
	for pool: Array in plan.pools:
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * float(pool[2]) * 2.7
		var shown := part(plane, Vector3(pool[0], pool[5], pool[1]))
		shown.material_override = _water
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if first:
			_reflect(pool, plan.people)
		first = false


func _reflect(pool: Array, people: Array) -> void:
	var middle := to_global(Vector3(pool[0], pool[5], pool[1]))
	_mirror.set_shader_parameter(&"level_at", middle.y)
	_mirror.set_shader_parameter(&"pool", Vector4(middle.x, middle.z, pool[2], pool[3]))
	_mirror.set_shader_parameter(&"turned", pool[4])
	_mirror.set_shader_parameter(&"plan", Vector2(pool[0], pool[1]))
	for entry: Array in people:
		if absf(float(entry[3]) - float(pool[1])) > REACH:
			continue
		var shown := FinaleFigures.one("p81_%s_seeing" % entry[0], _mirror)
		shown.position = Vector3(float(entry[1]) + NEARER, entry[2], entry[3])
		shown.rotation.y = deg_to_rad(float(entry[4]))
		shown.scale = Vector3(1.0, 1.2, 1.0) * float(entry[5])
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.visibility_range_end = 16.0
		shown.custom_aabb = AABB(Vector3(-1.5, -2.5, -1.5), Vector3(3, 5, 3))
		add_child(shown)


func shine(amount: float) -> void:
	var heavens := PurgatorioHeavens.of(self)
	for value: String in heavens.values:
		_water.set_shader_parameter(value, heavens.values[value])
	_water.set_shader_parameter(&"sunlit", amount)
	_mirror.set_shader_parameter(&"sunlit", amount)
