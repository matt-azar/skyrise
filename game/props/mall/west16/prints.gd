extends Prop
## Posters, cards and signs cut from one sheet and drawn as one mesh.
##
## Each entry of `prints` is [x, y, w, h, wide, at x, at y, at z, yaw, tilt]:
## a piece of the sheet in pixels, its width in metres, its middle and its turn.

const ART := "res://art/textures/mall_west16/"

@export var sheet := "records_posters"
@export var prints: Array = []
@export var glow := 0.0

static var _looks: Dictionary[String, StandardMaterial3D] = {}


static func picture(id: String) -> Texture2D:
	return load(ART + id + ".webp") as Texture2D


static func look(id: String, shine := 0.0) -> StandardMaterial3D:
	var key := "%s %.2f" % [id, shine]
	if not _looks.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_texture = picture(id)
		made.roughness = 0.55
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if shine > 0.0:
			made.emission_enabled = true
			made.emission_texture = made.albedo_texture
			made.emission_energy_multiplier = shine
		_looks[key] = made
	return _looks[key]


static func build(id: String, list: Array, shine := 0.0) -> ArrayMesh:
	var material := look(id, shine)
	var whole := Vector2(material.albedo_texture.get_size())
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	for item: Array in list:
		var cut := Rect2(Vector2(item[0], item[1]) / whole, Vector2(item[2], item[3]) / whole)
		var half := Vector2(item[4], float(item[4]) * float(item[3]) / float(item[2])) / 2.0
		var turn := Basis.from_euler(Vector3(deg_to_rad(float(item[9]) if item.size() > 9 else 0.0), deg_to_rad(float(item[8]) if item.size() > 8 else 0.0), 0))
		var at := Vector3(item[5], item[6], item[7])
		for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			tool.set_normal(turn.z)
			tool.set_uv(cut.position + cut.size * Vector2(corner.x * 0.5 + 0.5, 0.5 - corner.y * 0.5))
			tool.add_vertex(at + turn * Vector3(corner.x * half.x, corner.y * half.y, 0))
	return tool.commit()


func _ready() -> void:
	part(build(sheet, prints, glow), Vector3.ZERO)
