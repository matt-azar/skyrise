extends Prop
## Something printed on a wall or a stand: a sign, a board or a card. `words_on` is its
## name on the sheet that tools/assets/lab_talks.py draws. It faces +Z.

@export var words_on := "window"
@export var tall := 0.2
@export var frame := "" ## The frame's paint, or nothing for a bare card.
@export var lean := 0.0 ## Degrees back from upright.


func _ready() -> void:
	var face := LabTalksKit.printed(words_on, tall)
	var wide := face.get_aabb().size.x
	var parts: Array = [[face, Vector3(0, 0, 0.0035)], [LabTalksKit.box(Vector3(wide, tall, 0.004), "#d8d0b8 r0.9"), Vector3(0, 0, 0.001)]]
	if not frame.is_empty():
		var bar := minf(0.035, tall * 0.07)
		for side: float in [-1.0, 1.0]:
			parts.append([LabTalksKit.box(Vector3(wide + bar * 2.0, bar, 0.024), frame), Vector3(0, side * (tall + bar) / 2.0, 0.01)])
			parts.append([LabTalksKit.box(Vector3(bar, tall, 0.024), frame), Vector3(side * (wide + bar) / 2.0, 0, 0.01)])
	var made := part(LabTalksKit.join(parts), Vector3.ZERO)
	made.rotation_degrees.x = -lean
	made.visibility_range_end = 0.0
