class_name HotelCandle
extends Prop
## A candle to light and to snuff. `tall` is a dinner candle, otherwise a short
## one. `lit` is how it starts.

@export var lit := false
@export var tall := false

var _flame: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var high := 0.2 if tall else 0.075
	var wide := 0.011 if tall else 0.019
	lathe([Vector2(0, 0), Vector2(wide, 0), Vector2(wide * 0.93, high - 0.004), Vector2(wide * 0.7, high), Vector2(0, high - 0.003)], Vector3(0, 0.05, 0), "#f3ead2 r0.55 g0.08")
	cylinder(0.0012, 0.012, Vector3(0, 0.055 + high, 0), "#1c1612 r0.9")
	_flame = pivot(Vector3(0, 0.058 + high, 0))
	var fire := MeshInstance3D.new()
	fire.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0045, 0.006), Vector2(0.005, 0.012), Vector2(0.003, 0.024), Vector2(0, 0.036)]), _burning(), 10)
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.add_child(fire)
	var halo := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * 0.2
	sheet.material = _halo()
	halo.mesh = sheet
	halo.position.y = 0.014
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.add_child(halo)
	_handle = handle("", Vector3(0.1, high + 0.12, 0.1), Vector3(0, (high + 0.12) / 2.0, 0), func(_player: Player) -> void: set_lit(not lit, true))
	set_lit(lit)


func set_lit(now: bool, heard := false) -> void:
	lit = now
	_flame.visible = now
	_handle.prompt = "Snuff the candle" if now else "Light the candle"
	if heard:
		sound("hotel_match" if now else "hotel_snuff", Vector3(0, 0.2, 0), -14.0, randf_range(0.95, 1.1))


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	set_lit(bool(state))


static func _burning() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://game/props/hotel/candle_flame.gdshader")
	return material


static func _halo() -> StandardMaterial3D:
	var glow := GradientTexture2D.new()
	glow.gradient = Gradient.new()
	glow.gradient.set_color(0, Color(1.0, 0.72, 0.36, 0.42))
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
	return material
