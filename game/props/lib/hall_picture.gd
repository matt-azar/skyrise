extends Prop
## A real painting of a reader, in a gilt frame over a mantel. The origin is its middle.

const FOLDER := "res://art/grand_library/hall/%s.jpg"
const WORKS: Dictionary[String, String] = {
	"reader": "Jean-Honoré Fragonard, Young Girl Reading, about 1769. She has not looked up.",
	"librarian": "Giuseppe Arcimboldo, The Librarian, about 1566. Mr. Pym says any likeness is the painter’s fault.",
}

@export var work := "reader"
## Height of the picture, in meters.
@export var tall := 1.0


func _ready() -> void:
	var picture := load(FOLDER % work) as Texture2D
	var size := Vector2(tall * picture.get_width() / picture.get_height(), tall)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = picture
	paint.roughness = 0.55
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var canvas := QuadMesh.new()
	canvas.size = size
	canvas.material = paint
	part(canvas, Vector3(0, 0, 0.02))
	var pieces: Array[Array] = []
	for ring: Array in [[0.03, 0.045, 0.0], [0.05, 0.06, 0.025], [0.03, 0.04, 0.07]]: # Width, depth, distance out from the picture.
		var gilt := "#b98f42 r0.35 m0.85" if float(ring[2]) != 0.025 else "#8a6a30 r0.45 m0.8"
		for side: float in [-1.0, 1.0]:
			pieces.append([Ironwork.box(Vector3(size.x + 2.0 * (ring[2] + ring[0]), ring[0], ring[1]), 0.0, gilt), Vector3(0, side * (size.y / 2.0 + ring[2] + ring[0] / 2.0), ring[1] / 2.0)])
			pieces.append([Ironwork.box(Vector3(ring[0], size.y + 2.0 * ring[2], ring[1]), 0.0, gilt), Vector3(side * (size.x / 2.0 + ring[2] + ring[0] / 2.0), 0, ring[1] / 2.0)])
	pieces.append([Ironwork.box(Vector3(0.2, 0.035, 0.01), 0.0, "#c39a4a r0.35 m0.85"), Vector3(0, -size.y / 2.0 - 0.06, 0.063)])
	part(Ironwork.join(pieces), Vector3.ZERO)
	var close := station("Look at the painting", WORKS[work], Vector3(size.x + 0.2, size.y + 0.2, 0.05), Vector3(0, 0, 0.05), Vector3(0, 0, size.y * 0.86), Vector3.ZERO)
	close.field_of_view = 62.0
