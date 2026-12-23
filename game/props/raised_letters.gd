extends Prop
## Solid letters standing off a wall, facing +Z, with their middle at the origin.

@export var text := "Skyrise"
@export var height := 0.6
@export var depth := 0.05
@export var material := "#a9854a r0.32 m1"
@export var font := "sign"
## Extra space between letters, as a share of their height.
@export var spacing := 0.0


func _ready() -> void:
	var face := FontVariation.new()
	face.base_font = Lettering.font(font)
	face.spacing_glyph = roundi(spacing * 64.0)
	var letters := TextMesh.new()
	letters.text = text
	letters.font = face
	letters.font_size = 64
	letters.pixel_size = height / 64.0
	letters.depth = depth
	letters.curve_step = 2.0
	letters.material = Blocks.material(material)
	part(letters, Vector3(0, 0, depth / 2.0 + 0.02))
