extends Prop
## A flat sign from the sheet, on a backing plate, screwed to a wall. Its origin
## is the middle of its back.

@export var picture := "door_hangar"
@export var scale_by := 1.0
@export var backing := "#8b8672 r0.5"
## Paper is only pinned up.
@export var is_paper := false


func _ready() -> void:
	var size := LabFrontKit.size_of(picture) * scale_by
	var thick := 0.003 if is_paper else 0.014
	if not is_paper:
		box(Vector3(size.x + 0.012, size.y + 0.012, thick), Vector3(0, 0, thick / 2.0), backing)
	part(LabFrontKit.picture(picture, scale_by), Vector3(0, 0, thick + 0.001))
	if is_paper:
		for side: float in [-1.0, 1.0]:
			part(Shapes.sphere(Vector3.ONE * 0.012, Blocks.material("#b9bcbd r0.3 m0.9"), 8), Vector3(side * (size.x / 2.0 - 0.02), size.y / 2.0 - 0.018, 0.006))
