extends Prop
## Raised letters: the name over the desk, and words on counters. The origin is the
## bottom middle of the first line's letters, or of the last if there are two.

@export var text := ""
@export var height := 0.1 ## Of the capitals, about, in meters.
@export var second := 0.0 ## Height of a second line, if it is smaller.
@export var drop := 0.0 ## How far the second line is below the first.
@export var material := "#17307f r0.22"
@export var depth := 0.022


func _ready() -> void:
	var lines := text.split("\n")
	for i: int in lines.size():
		var mesh := TextMesh.new()
		mesh.text = lines[i]
		mesh.font = Lettering.font("sign")
		mesh.font_size = 64
		mesh.pixel_size = (second if i > 0 and second > 0.0 else height) / 46.0
		mesh.depth = depth
		mesh.curve_step = 3.0
		mesh.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		mesh.material = Blocks.material(material)
		var base := Lettering.font("sign").get_descent(64) * mesh.pixel_size
		part(mesh, Vector3(0, 0.02 - base - i * drop, 0.02 + depth / 2.0 if lines.size() > 1 else depth / 2.0))
