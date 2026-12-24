extends Prop
## A jam jar of fireflies. Take the lid off and they spread over the garden. Call
## them, and they come home before it closes.

const COUNT := 44

var is_open := false

var _paint: ShaderMaterial
var _lid: Node3D
var _use: Interactable
var _glow: OmniLight3D


func _ready() -> void:
	remember()
	var jar := BowlingAssembly.new()
	jar.lathe([Vector2(0, 0.002), Vector2(0.04, 0), Vector2(0.046, 0.01), Vector2(0.046, 0.11), Vector2(0.034, 0.128), Vector2(0.034, 0.142)], Vector3.ZERO, "#c8dcd8 r0.08 a0.2", Vector3.ZERO, 20)
	for i: int in 7: # Grass for them
		jar.tube([Vector3(0.02 * sin(i * 2.4), 0.004, 0.02 * cos(i * 2.4)), Vector3(0.03 * sin(i * 1.7), 0.05, 0.03 * cos(i * 1.7)), Vector3(0.036 * sin(i * 3.1), 0.07 + 0.005 * i, 0.034 * cos(i * 3.1))], 0.0014, "#7d8a4a r0.9", 4)
	part(jar.build(), Vector3.ZERO)
	_lid = pivot(Vector3(0, 0.14, 0))
	var lid := BowlingAssembly.new()
	lid.cylinder(0.037, 0.012, Vector3(0, 0.006, 0), "#8a7a55 r0.4 m0.65")
	for i: int in 5: # Holes for air
		lid.cylinder(0.002, 0.0005, Vector3(0.018 * sin(TAU * i / 5.0), 0.0122, 0.018 * cos(TAU * i / 5.0)), "#1d1b19 r0.4 m0.65")
	part(lid.build(), Vector3.ZERO, _lid)
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://game/props/pier/food_fireflies.gdshader")
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	var flies := MultiMeshInstance3D.new()
	flies.multimesh = MultiMesh.new()
	flies.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	flies.multimesh.use_custom_data = true
	flies.multimesh.mesh = quad
	flies.multimesh.instance_count = COUNT
	flies.multimesh.custom_aabb = AABB(Vector3(-4, -0.5, -5), Vector3(11, 4, 9))
	for i: int in COUNT:
		flies.multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		flies.multimesh.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), fposmod(i * 0.7548777, 1.0), fposmod(i * 0.5698403, 1.0), float(i) / COUNT))
	flies.material_override = _paint
	flies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flies)
	_glow = lamp(Vector3(0, 0.16, 0), Color("c8ff70"), 0.25, 1.4)
	_use = handle("Take the lid off", Vector3(0.14, 0.2, 0.14), Vector3(0, 0.09, 0), func(_player: Player) -> void:
		sound("pier_food_jar", Vector3(0, 0.14, 0), -6.0, 1.2)
		_open(not is_open))


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_open(bool(state))


func _open(now: bool) -> void:
	is_open = now
	_use.prompt = "Call them home" if now else "Take the lid off"
	var tween := create_tween()
	tween.tween_property(_lid, "position", Vector3(0.09, 0.002, 0.05) if now else Vector3(0, 0.14, 0), 0.4).set_delay(0.0 if now else 3.2)
	create_tween().tween_property(_glow, "light_energy", 0.0 if now else 0.25, 2.5)
	create_tween().tween_method(func(share: float) -> void: _paint.set_shader_parameter(&"loose", share), float(not now), float(now), 6.0 if now else 3.2)
