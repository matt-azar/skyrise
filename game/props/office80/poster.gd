class_name Office80Poster
extends Prop
## A picture from art/textures/office80_posters on the wall. The origin is the
## middle of its back.

const FOLDER := "res://art/textures/office80_posters/"

static var _papers := {}

@export var art := "patience"
@export var width := 0.6
## In a thin black frame. Otherwise held by four bits of tape.
@export var framed := true


func _ready() -> void:
	var paper := print_of(art)
	var picture := paper.albedo_texture.get_size()
	var size := Vector2(width, width * picture.y / picture.x)
	if framed:
		var edge := 0.018
		for side: float in [-1.0, 1.0]:
			box(Vector3(edge, size.y + edge * 2.0, 0.022), Vector3(side * (size.x + edge) / 2.0, 0, 0.011), "#1c1613 r0.4")
			box(Vector3(size.x, edge, 0.022), Vector3(0, side * (size.y + edge) / 2.0, 0.011), "#1c1613 r0.4")
	else:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var tape := box(Vector3(0.05, 0.02, 0.001), Vector3(corner.x * size.x / 2.0, corner.y * size.y / 2.0, 0.008), "#d9cfa6 r0.4")
			tape.rotation.z = corner.x * corner.y * -0.7
	Office80Brandt.fuse(self)
	part(sheet(size, paper), Vector3(0, 0, 0.006))


static func print_of(id: String) -> StandardMaterial3D:
	if not _papers.has(id):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(FOLDER + id + ".webp")
		made.roughness = 0.75
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_papers[id] = made
	return _papers[id]


static func sheet(size: Vector2, material: Material) -> QuadMesh:
	var made := QuadMesh.new()
	made.size = size
	made.material = material
	return made
