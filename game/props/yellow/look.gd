class_name YellowLook
## Turns ordinary paint into paint that this floor's light falls on.

const THING := preload("res://game/props/yellow/thing.gdshader")
const STAINS := preload("res://art/textures/yellow/stains.webp")
const SURFACES: Array[String] = ["wall", "carpet", "ceiling", "base", "trim", "steel", "putty", "black", "laminate", "oak", "paper", "cloth", "rug", "troffer"]

static var _made: Dictionary[String, ShaderMaterial] = {} # By what each looks like.


## Every material that needs to be told about the light.
static func materials() -> Array[ShaderMaterial]:
	var found: Array[ShaderMaterial] = []
	for id: String in SURFACES:
		found.append(Blocks.material("yellow_" + id) as ShaderMaterial)
	found.append_array(_made.values())
	return found


## A paint of this floor's own. A picture may go on it.
static func paint(color: Color, gloss := 0.1, glow := 0.0, face: Texture2D = null) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = THING
	made.set_shader_parameter(&"stains", STAINS)
	made.set_shader_parameter(&"color", color)
	made.set_shader_parameter(&"gloss", gloss)
	made.set_shader_parameter(&"glow", glow)
	if face != null:
		made.set_shader_parameter(&"face", face)
	_made[str(made.get_instance_id())] = made
	return made


static func convert_all(root: Node) -> void:
	if root is MeshInstance3D:
		_convert(root as MeshInstance3D)
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		_convert(node as MeshInstance3D)
	var yellow := Yellow.of(root) if root.is_inside_tree() else null
	if yellow != null:
		yellow.light.tell_materials()


static func _convert(part: MeshInstance3D) -> void:
	if part.mesh == null or part.has_meta(&"yellow_own"):
		return
	if part.material_override != null:
		var other := _match(part.material_override)
		if other != null:
			part.material_override = other
		return
	for i: int in part.mesh.get_surface_count():
		var other := _match(part.get_active_material(i))
		if other != null:
			part.set_surface_override_material(i, other)


static func _match(old: Material) -> ShaderMaterial:
	var plain := old as StandardMaterial3D
	if plain == null or plain.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or plain.albedo_texture != null:
		return null
	var gloss := clampf((1.0 - plain.roughness) * 0.35 + plain.metallic * 0.45, 0.0, 0.8)
	var glow := 0.0
	if plain.emission_enabled: # Models keep a weak glow as a dark color.
		glow = plain.emission_energy_multiplier * plain.emission.get_luminance() / maxf(plain.albedo_color.get_luminance(), 0.01)
	var key := "%s %.2f %.2f" % [plain.albedo_color.to_html(), gloss, glow]
	if not _made.has(key):
		var made := paint(plain.albedo_color, gloss, glow)
		_made.erase(str(made.get_instance_id()))
		_made[key] = made
	return _made[key]
