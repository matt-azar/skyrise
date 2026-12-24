class_name HauntedMagicLantern
extends HauntedProp
## A magic lantern with six slides, each with a lever that moves the picture. The
## lens points along +Z, at a screen `throw` meters away.

const LENS := Vector3(0, 0.99, 0.2)
const SLIDE := Vector3(0, 0.99, 0.09)
const COUNT := 6

@export var throw := 2.6
@export var high := 1.75 ## The picture's middle above the floor.
@export var wide := 1.35

var lit := false
var slide := 0
var moved := false

var _light: Interactable
var _paint: StandardMaterial3D
var _picture: MeshInstance3D
var _beam: MeshInstance3D
var _glow: OmniLight3D
var _wick: MeshInstance3D
var _glass: Node3D
var _hiss: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_paint = StandardMaterial3D.new()
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_paint.albedo_texture = load(HauntedParlorArt.TEXTURES + "slides.jpg") as Texture2D
	_paint.uv1_scale = Vector3(0.25, 1.0 / 3.0, 1)
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * wide
	sheet.material = _paint
	_picture = part(sheet, Vector3(0, high, throw - 0.012))
	_picture.rotation.y = PI
	var haze := StandardMaterial3D.new()
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	haze.cull_mode = BaseMaterial3D.CULL_DISABLED
	haze.albedo_color = Color(1.0, 0.86, 0.6, 0.022)
	haze.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	haze.distance_fade_min_distance = 0.2
	haze.distance_fade_max_distance = 1.2
	var long := Vector2(throw - LENS.z, high - LENS.y).length()
	_beam = part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.02, 0), Vector2(wide * 0.47, long)]), haze, 28), LENS)
	_beam.rotation.x = PI / 2.0 - atan2(high - LENS.y, throw - LENS.z)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow = lamp(Vector3(0, high, throw - 0.7), Color(0.95, 0.82, 0.66), 0.45, 3.2)
	_wick = ball(0.012, Vector3(0.102, 0.98, -0.06), "#ffcf80 g3")
	_glass = pivot(SLIDE)
	box(Vector3(0.36, 0.1, 0.012), Vector3(0.0, 0, 0), "haunted_wood", _glass)
	for i: int in 3:
		cylinder(0.036, 0.014, Vector3((i - 1) * 0.11, 0, 0), "#8fa6b8 r0.1 a0.6", _glass).rotation.x = PI / 2.0
	tube([Vector3(0.18, 0, 0), Vector3(0.21, 0, 0), Vector3(0.215, 0.025, 0)], 0.003, "haunted_brass", _glass)
	_hiss = loop("loop_haunted_parlor_lantern", LENS, -24.0, 6.0)
	_light = handle("", Vector3(0.24, 0.3, 0.2), Vector3(0, 1.0, -0.06), func(_by: Player) -> void: set_lit(not lit, true))
	handle("Next slide", Vector3(0.2, 0.14, 0.09), SLIDE + Vector3(-0.17, 0, 0), func(_by: Player) -> void: show_slide(slide + 1))
	handle("Work the slide's lever", Vector3(0.12, 0.14, 0.09), SLIDE + Vector3(0.19, 0, 0), func(_by: Player) -> void: work())
	HauntedHouse.behind_back(self, 23.0, Vector3(0, high, throw - 0.1), func() -> void:
		if lit: # Somebody else wants a turn.
			work())
	set_lit(lit)


func capture() -> Variant:
	return {"lit": lit, "slide": slide}


func restore(state: Variant) -> void:
	slide = int(state.slide)
	set_lit(bool(state.lit))


func set_lit(now: bool, heard := false) -> void:
	lit = now
	_light.prompt = "Put out the lantern" if now else "Light the magic lantern"
	for thing: Node3D in [_picture, _beam, _glow, _wick]:
		thing.visible = now
	if now:
		_hiss.play()
	else:
		_hiss.stop()
	if heard:
		sound("hotel_match" if now else "hotel_snuff", LENS, -10.0)
		if now:
			_name()
	_draw()


func show_slide(which: int) -> void:
	slide = posmod(which, COUNT)
	moved = false
	sound("haunted_parlor_slide", SLIDE, -7.0, randf_range(0.95, 1.05))
	var tween := create_tween()
	tween.tween_property(_glass, ^"position:x", -0.12, 0.13)
	tween.tween_callback(_draw)
	tween.tween_property(_glass, ^"position:x", 0.0, 0.13)
	if lit:
		_name()


## Moves the picture: each slide is two, one behind the other.
func work() -> void:
	moved = not moved
	sound("haunted_parlor_slide", SLIDE, -13.0, 1.5)
	_draw()


func _name() -> void:
	Captions.say(self, "“%s.”" % HauntedParlorArt.words().slides[slide], 3.0)


func _draw() -> void:
	var cell := slide * 2 + (1 if moved else 0)
	_paint.uv1_offset = Vector3((cell % 4) * 0.25, (cell / 4) / 3.0, 0)
