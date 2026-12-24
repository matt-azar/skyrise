extends Prop
## Raised letters on a wall. The origin is at the foot of the words, on the wall.

@export var text := "VESPER"
@export var height := 0.4 # Of a capital.
@export var font := "round"
@export var color := "#e2d8c2 r0.3"
@export var depth := 0.035
@export var align := 1 # 0 starts at the origin, 1 is centered, 2 ends there.


func _ready() -> void:
	var letters := TextMesh.new()
	letters.text = text
	letters.font = Lettering.font(font)
	letters.font_size = 48
	letters.pixel_size = height / 34.0
	letters.depth = depth
	letters.curve_step = 1.5
	letters.horizontal_alignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][align]
	letters.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	letters.material = Blocks.material(color)
	part(letters, Vector3(0, 0, depth / 2.0 + 0.004))
