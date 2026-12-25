extends HospitalChildrenProp
## A tin lamb with a lamp inside. Lit, it throws stars and animals on the ceiling, and
## they go slowly round. It lights nothing by itself: the ceiling is a picture.

@export var ceiling := 2.85 ## Above the lamb's feet.
@export var middle := Vector2(-1.9, 2.0) ## Of the picture, from the lamb.
@export var wide := 4.2

var is_on := false

var _sky: MeshInstance3D
var _paint: StandardMaterial3D
var _glow: MeshInstance3D
var _holes: StandardMaterial3D
var _switch: Interactable
var _light := 0.0


func _ready() -> void:
	remember()
	rounded(Vector3(0.24, 0.018, 0.3), 0.008, Vector3(0, 0.009, 0), "hospital_birch")
	var stand := pivot(Vector3(0, 0.018, 0))
	var lamb := model("night_light", stand)
	_glow = lamb["glow"]
	_holes = StandardMaterial3D.new()
	_holes.albedo_color = Color("5a4a2c")
	_holes.emission_enabled = true
	_holes.emission = Color("ffcf70")
	_holes.emission_energy_multiplier = 0.0
	_glow.material_override = _holes
	_paint = StandardMaterial3D.new()
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.albedo_texture = load(ART + "night_sky.png") as Texture2D
	_paint.albedo_color = Color.BLACK
	_paint.disable_receive_shadows = true
	_sky = part(quad(Vector2(wide, wide), Rect2(0, 0, 1, 1), _paint), Vector3(middle.x, ceiling, middle.y))
	_sky.rotation.x = PI / 2.0
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_switch = handle("", Vector3(0.26, 0.32, 0.34), Vector3(0, 0.15, 0), func(_by: Player) -> void:
		set_on(not is_on)
		sound("click", Vector3(0, 0.1, 0), -8.0))
	set_on(false)


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	set_on(state is bool and bool(state))


func set_on(now: bool) -> void:
	is_on = now
	_switch.prompt = "Put out the night-light" if now else "Light the night-light"
	set_process(true)


func _process(delta: float) -> void:
	_light = move_toward(_light, 1.0 if is_on else 0.0, delta * 0.8)
	_sky.visible = _light > 0.0
	_paint.albedo_color = Color(1.0, 0.76, 0.42) * _light * 0.95
	_holes.emission_energy_multiplier = _light * 2.6
	_sky.rotate_y(delta * 0.05)
	if not is_on and _light <= 0.0:
		set_process(false)
