extends Prop
## Midtown in brass, drawn from the same map as the city outside. West is up,
## because that is the way you face when you stand at it.

const SIZE := Vector2(2.8, 1.4)
const HERE := Vector2(0.0, -0.0574) # The tower, from the middle of the map.

var lit := false

var _star: MeshInstance3D
var _glow: OmniLight3D


func _ready() -> void:
	remember()
	var brass := StandardMaterial3D.new()
	brass.albedo_texture = load("res://art/artwork/city_color.jpg")
	brass.normal_enabled = true
	brass.normal_texture = load("res://art/artwork/city_normal.jpg")
	brass.normal_scale = 1.4
	brass.metallic = 0.55
	brass.roughness = 0.4
	brass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	brass.emission_enabled = true # The wing is dim, and this is for reading.
	brass.emission_texture = brass.albedo_texture
	brass.emission_energy_multiplier = 0.3
	var sheet := QuadMesh.new()
	sheet.size = SIZE
	sheet.material = brass
	part(sheet, Vector3(0, 0, 0.014))
	var made := ArtMesh.new()
	made.frame("walnut", SIZE, 1.5)
	part(made.finish(ArtMesh.material("pins")), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ArtMesh.label(self, "The City, Looking West", "Tobias Renn, 1971", Vector3(0, -SIZE.y / 2.0 - 0.14, 0))
	_star = ball(0.02, Vector3(HERE.x, HERE.y, 0.02), "#e8b34a r0.25 m0.5")
	_glow = lamp(Vector3(HERE.x, HERE.y, 0.2), Color("#ffb648"), 0.7, 1.1)
	handle("Press the brass star", Vector3(0.14, 0.14, 0.07), Vector3(HERE.x, HERE.y, 0.06), func(_player: Player) -> void:
		sound("button", Vector3(HERE.x, HERE.y, 0), -10.0)
		light(not lit)
		if lit:
			Captions.say(self, "You are here."))
	var look := station("Look at the map", "[Esc]  Step away", Vector3(SIZE.x + 0.1, SIZE.y + 0.1, 0.05), Vector3(0, 0, 0.025), Vector3(0, 0, 1.75), Vector3.ZERO)
	look.field_of_view = 52.0
	look.event_name = &"item_read"
	light(false)


func light(on: bool) -> void:
	lit = on
	_glow.visible = on
	_star.mesh = Shapes.sphere(Vector3.ONE * 0.04, Blocks.material("#ffc861 r0.3 g3" if on else "#e8b34a r0.25 m0.5"))


func capture() -> Dictionary:
	return {"lit": lit}


func restore(state: Dictionary) -> void:
	light(bool(state.get("lit", false)))
