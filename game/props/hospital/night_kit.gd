class_name HospitalNight
## Small things the props of the night room share: printed panels, steam, and the dark
## when the player sleeps.

const PRINTS := "res://art/textures/hospital_night/"
## Places on panels.webp in dots, which is 1024 across. See tools/hospital/night.py.
const PANELS: Dictionary[String, Rect2] = {
	"keys": Rect2(0, 0, 1024, 205), "calls": Rect2(0, 210, 1024, 533), "dial": Rect2(0, 750, 512, 141),
}
const PLATES := Rect2(512, 750, 256, 64) # The first of eight, in two columns, 66 apart.
const INK := Color("2a2622")

static var _prints: Dictionary[String, StandardMaterial3D] = {}


## A flat picture, facing +Z, cut from a sheet in art/textures/hospital_night.
static func picture(prop: Prop, sheet: String, from: Rect2, across: Vector2, at: Vector3, parent: Node3D = prop, glow := 0.0) -> MeshInstance3D:
	return prop.part(quad(sheet, from, across, glow), at, parent)


static func quad(sheet: String, from: Rect2, across: Vector2, glow := 0.0) -> ArrayMesh:
	var material := _print(sheet, glow)
	var whole := material.albedo_texture.get_size()
	var a := from.position / whole
	var b := from.end / whole
	var half := across / 2.0
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0), Vector3(half.x, -half.y, 0), Vector3(-half.x, -half.y, 0)])
	surface[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	surface[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1])
	surface[Mesh.ARRAY_TEX_UV] = PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
	surface[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, material)
	return mesh


static func _print(sheet: String, glow: float) -> StandardMaterial3D:
	var key := "%s %.2f" % [sheet, glow]
	if not _prints.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(PRINTS + sheet + ".webp") as Texture2D
		material.roughness = 0.5
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if glow > 0.0:
			material.emission_enabled = true
			material.emission_texture = material.albedo_texture
			material.emission_energy_multiplier = glow
		_prints[key] = material
	return _prints[key]


## Words that are only drawn when near enough to read.
static func small_words(prop: Prop, text: String, height: float, at: Vector3, color: Color, font: String, parent: Node3D = prop, lies := false) -> Label3D:
	var label := prop.words(text, height, at, color, font, parent)
	label.visibility_range_end = 7.0
	if lies:
		label.rotation.x = -PI / 2.0
	return label


static func steam(prop: Prop, at: Vector3, wide := 0.014, parent: Node3D = prop) -> CPUParticles3D:
	var puffs := CPUParticles3D.new()
	puffs.amount = 8
	puffs.lifetime = 2.4
	puffs.position = at
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puffs.emission_sphere_radius = wide
	puffs.direction = Vector3.UP
	puffs.spread = 12.0
	puffs.gravity = Vector3.ZERO
	puffs.initial_velocity_min = 0.04
	puffs.initial_velocity_max = 0.08
	puffs.visibility_range_end = 8.0
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.width = 32
	soft.height = 32
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color(1, 0.96, 0.9, 0.1))
	soft.gradient.set_color(1, Color(1, 0.96, 0.9, 0.0))
	var material := StandardMaterial3D.new()
	material.albedo_texture = soft
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var puff := QuadMesh.new()
	puff.size = Vector2(0.06, 0.08)
	puff.material = material
	puffs.mesh = puff
	puffs.emitting = false
	parent.add_child(puffs)
	return puffs


## Tells the other areas, if there are any.
static func tell(from: Node, what: StringName, about: Dictionary = {}) -> void:
	var hospital := Hospital.of(from)
	if hospital != null:
		hospital.tell(what, about)


## Lets something be pointed at, or lets the player point past it.
static func allow(thing: Interactable, now: bool) -> void:
	thing.enabled = now
	thing.collision_layer = Interactable.LAYER if now else 0


## Calls `action` when nobody could see `at`, a point from the prop.
static func unseen(prop: Prop, at: Vector3, action: Callable) -> void:
	var hospital := Hospital.of(prop)
	if hospital != null:
		hospital.when_unseen(prop, at, action)
	else:
		action.call()
