class_name MobyDeepBoard
extends Prop
## A board off a ship's stern, with something cut into it.

@export_multiline var text := ""
@export var letters := 0.046


func _ready() -> void:
	MobyDeep.add(self, "board")
	var cut := words(text, letters, Vector3(0, 0.57, 0.034), Color(0.42, 0.52, 0.47), "serif")
	cut.width = 1.02 / cut.pixel_size
	cut.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cut.line_spacing = 0.0
	cut.visibility_range_end = 5.0
	cut.visibility_range_end_margin = 2.0
	cut.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
