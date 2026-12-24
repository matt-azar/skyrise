class_name HauntedFlame
extends Node3D
## A flame with a halo, and a light if it has one. HauntedHouse.gutter makes
## those near a point dip. The origin is where the flame meets the wick.

const WARM := Color(1.0, 0.62, 0.3)
const COLD := Color(0.45, 0.75, 1.0)
const SHADER := "res://game/props/haunted/flame.gdshader"

static var _materials: Dictionary[bool, ShaderMaterial] = {}
static var _halos: Dictionary[bool, StandardMaterial3D] = {}

## Blue, as flames burn when somebody unseen is near.
var cold := false:
	set(value):
		cold = value
		if _fire != null:
			_dress()
var lit := true:
	set(value):
		lit = value
		visible = value

var _fire: MeshInstance3D
var _own_look: ShaderMaterial
var _halo: MeshInstance3D
var _lamp: OmniLight3D
var _energy := 0.0
var _strength := 1.0:
	set(value):
		_strength = value
		if _fire != null:
			_burn()
			_halo.transparency = clampf(1.0 - value, 0.0, 1.0)
			_halo.scale = Vector3.ONE * maxf(value, 0.3)
var _own := randf() * 100.0
var _tween: Tween


## `size` 1 is a candle's flame, 0.036 m tall. `energy` above 0 adds a real
## light, which costs: keep to three or four in a room.
static func add_to(parent: Node3D, at: Vector3, size := 1.0, energy := 0.0, reach := 4.0) -> HauntedFlame:
	var flame := HauntedFlame.new()
	flame.position = at
	parent.add_child(flame)
	flame._build(size, energy, reach)
	return flame


## Dips, and recovers after some seconds.
func gutter(seconds := 1.4) -> void:
	if not lit or not is_inside_tree():
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"_strength", 0.12, 0.15)
	_tween.tween_interval(seconds * 0.5)
	_tween.tween_property(self, ^"_strength", 1.0, seconds * 0.5).set_trans(Tween.TRANS_BOUNCE)


## Stands tall and bright for some seconds, then settles.
func flare(seconds := 4.0, height := 1.7) -> void:
	if not lit or not is_inside_tree():
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(self, ^"_strength", height, 0.7).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(maxf(seconds - 2.2, 0.1))
	_tween.tween_property(self, ^"_strength", 1.0, 1.5)


func _enter_tree() -> void:
	add_to_group(HauntedHouse.FLAMES)


func _ready() -> void:
	set_process(_lamp != null)


## Only flames with a real light need this.
func _process(_delta: float) -> void:
	if lit:
		var t := Time.get_ticks_msec() / 1000.0 + _own
		_lamp.light_energy = _energy * _strength * (0.9 + 0.06 * sin(t * 9.1) + 0.05 * sin(t * 3.7 + 1.0))


func _build(size: float, energy: float, reach: float) -> void:
	_fire = MeshInstance3D.new()
	_fire.mesh = HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0045, 0.006), Vector2(0.005, 0.012), Vector2(0.003, 0.024), Vector2(0, 0.036)]), null, 10)
	_fire.scale = Vector3.ONE * size
	_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fire)
	_halo = MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * 0.2 * size
	_halo.mesh = sheet
	_halo.position.y = 0.014 * size
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halo)
	if energy > 0.0:
		_energy = energy
		_lamp = OmniLight3D.new()
		_lamp.position.y = 0.05
		_lamp.omni_range = reach
		_lamp.light_energy = energy
		_lamp.light_specular = 0.2
		_lamp.light_bake_mode = Light3D.BAKE_DISABLED
		_lamp.distance_fade_enabled = true
		_lamp.distance_fade_begin = 14.0
		_lamp.distance_fade_length = 4.0
		add_child(_lamp)
	for piece: GeometryInstance3D in [_fire, _halo]:
		piece.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		piece.visibility_range_end = 30.0
	set_process(_lamp != null)
	_dress()


func _dress() -> void:
	_own_look = null
	_burn()
	_halo.material_override = _glow(cold)
	if _lamp != null:
		_lamp.light_color = COLD if cold else WARM


## Flames that burn well share a material. One that dips or flares has its own
## until it settles. An instance uniform would do, but the Compatibility
## renderer has room for only 256 things with those, and the house has more.
func _burn() -> void:
	if is_equal_approx(_strength, 1.0):
		_own_look = null
		_fire.material_override = _material(cold)
		return
	if _own_look == null:
		_own_look = _material(cold).duplicate() as ShaderMaterial
		_fire.material_override = _own_look
	_own_look.set_shader_parameter(&"strength", _strength)


static func _material(blue: bool) -> ShaderMaterial:
	if not _materials.has(blue):
		var made := ShaderMaterial.new()
		made.shader = load(SHADER) as Shader
		if blue:
			made.set_shader_parameter(&"low", Color(0.1, 0.3, 1.0))
			made.set_shader_parameter(&"high_color", Color(0.6, 0.9, 1.0))
		_materials[blue] = made
	return _materials[blue]


static func _glow(blue: bool) -> StandardMaterial3D:
	if not _halos.has(blue):
		var color := COLD if blue else WARM
		var glow := GradientTexture2D.new()
		glow.gradient = Gradient.new()
		glow.gradient.offsets = PackedFloat32Array([0.0, 0.12, 0.4, 1.0]) # Bright at the heart, and a long soft edge.
		glow.gradient.colors = PackedColorArray([Color(color, 0.55), Color(color, 0.26), Color(color, 0.07), Color(color, 0.0)])
		glow.fill = GradientTexture2D.FILL_RADIAL
		glow.fill_from = Vector2(0.5, 0.5)
		glow.fill_to = Vector2(0.98, 0.5)
		glow.width = 64
		glow.height = 64
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.albedo_texture = glow
		_halos[blue] = material
	return _halos[blue]
