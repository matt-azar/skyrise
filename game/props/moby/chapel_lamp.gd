class_name MobyChapelLamp
extends Prop
## A flame to light and put out: a whale-oil lamp or a candle. The holder is the
## prop's own boxes, and `wick` is where it burns. The storm makes them all duck.

const SHADER := "res://game/props/hotel/candle_flame.gdshader"
const GROUP := &"moby_chapel_lamp"

static var _flame_mesh: Mesh
static var _glow: Mesh

@export var lit := true
@export var wick := Vector3(0, 0.1, 0)
@export var thing := "lamp"
## How big the flame is. A candle's is about 1.
@export var size := 1.0
## Gives real light, at this strength. Few may.
@export var light := 0.0
@export var reach := 4.0

var _flame: Node3D
var _light: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_flame = pivot(wick)
	_flame.scale = Vector3.ONE * size
	for mesh: Mesh in [_fire(), _halo()]:
		var node := part(mesh, Vector3(0, 0.014, 0) if mesh is QuadMesh else Vector3.ZERO, _flame)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 40.0
	if light > 0.0:
		_light = lamp(wick + Vector3(0, 0.12, 0.05), Color("ffb870"), light, reach)
	_handle = handle("", Vector3(0.2, 0.34, 0.2), wick - Vector3(0, 0.06, 0), func(_player: Player) -> void: set_lit(not lit, true))
	set_lit(lit)
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var service := MobyChapelService.of(self)
	if service != null:
		service.gusted.connect(_duck)


func set_lit(now: bool, heard := false) -> void:
	lit = now
	_flame.visible = now
	if _light != null:
		_light.visible = now
	_handle.prompt = ("Put out the " if now else "Light the ") + thing
	if heard:
		sound("moby_chapel_match" if now else "moby_chapel_snuff", wick, -9.0, randf_range(0.94, 1.08))


func _duck() -> void:
	if not lit:
		return
	var low := create_tween().set_parallel()
	low.tween_property(_flame, ^"scale", Vector3(1.25, 0.45, 1.25) * size, 0.25).set_delay(randf() * 0.7)
	if _light != null:
		low.tween_property(_light, ^"light_energy", light * 0.45, 0.25)
	low.chain().tween_property(_flame, ^"scale", Vector3.ONE * size, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if _light != null:
		low.tween_property(_light, ^"light_energy", light, 0.8)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	set_lit(bool(state))


static func _fire() -> Mesh:
	if _flame_mesh == null:
		var material := ShaderMaterial.new()
		material.shader = load(SHADER) as Shader
		_flame_mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0045, 0.006), Vector2(0.005, 0.012), Vector2(0.003, 0.024), Vector2(0, 0.036)]), material, 10)
	return _flame_mesh


static func _halo() -> Mesh:
	if _glow == null:
		var glow := GradientTexture2D.new()
		glow.gradient = Gradient.new()
		glow.gradient.set_color(0, Color(1.0, 0.72, 0.36, 0.40))
		glow.gradient.set_color(1, Color(1.0, 0.5, 0.2, 0.0))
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
		var sheet := QuadMesh.new()
		sheet.size = Vector2.ONE * 0.2
		sheet.material = material
		_glow = sheet
	return _glow
