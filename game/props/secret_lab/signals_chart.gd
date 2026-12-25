extends Prop
## Something flat from this room's pictures, such as the star chart or the blackboard.

@export var picture := "chart"
@export var size := [2.9, 1.45]
@export var glow := 0.35
@export var words_for_it := ""


func _ready() -> void:
	part(LabSignalsKit.quad(Vector2(size[0], size[1]), LabSignalsKit.picture(picture, glow)), Vector3(0, 0, 0.036))
	if not words_for_it.is_empty():
		var look := station("Read the blackboard", "[Esc]  Step away", Vector3(size[0], size[1], 0.05), Vector3(0, 0, 0.03), Vector3(0, 0, 1.18), Vector3(0, 0, 0))
		look.field_of_view = 48.0
