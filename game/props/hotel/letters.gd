class_name HotelLetters
extends Prop
## Raised metal lettering. The origin is the middle of the words, facing +Z.

@export var text := ""
@export var height := 0.2
@export var depth := 0.03
@export var font := "deco"
@export var material := "hotel_gold"
## Shows the words on the far side too.
@export var both_sides := false


func _ready() -> void:
	for turn: float in ([0.0, PI] if both_sides else [0.0]):
		var mesh := TextMesh.new()
		mesh.text = text
		mesh.font = Lettering.font(font)
		mesh.font_size = 48
		mesh.pixel_size = height / 34.0
		mesh.depth = depth
		mesh.material = Blocks.material(material)
		var node := part(mesh, Vector3(0, 0, depth / 2.0 * cos(turn)))
		node.rotation.y = turn
